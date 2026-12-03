WITH events AS (
  -- Extract the session key and retain event times and products.
  SELECT
    user_pseudo_id,
    CONCAT(
      user_pseudo_id, '.',
      CAST((
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS STRING)
    ) AS session_key,
    event_name,
    TIMESTAMP_MICROS(event_timestamp) AS event_time,
    items

  FROM
    `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
),

sessions AS (
  -- One row per session, with its boundaries and event flags.
  SELECT
    user_pseudo_id,
    session_key,
    MIN(event_time) AS session_start,
    MAX(event_time) AS session_end,
    MAX(IF(event_name = 'add_to_cart', 1, 0)) AS has_a2c,
    MAX(IF(event_name = 'begin_checkout', 1, 0)) AS has_checkout,
    MAX(IF(event_name = 'purchase', 1, 0)) AS has_purchase

  FROM events
  WHERE session_key IS NOT NULL
  GROUP BY user_pseudo_id, session_key
),

abandoned AS (
  -- ALL sessions with A2C, no checkout, and no purchase.
  -- No exclusion based on proximity to the dataset's end.
  SELECT
    user_pseudo_id,
    session_key,
    session_end

  FROM sessions
  WHERE has_a2c = 1
    AND has_checkout = 0
    AND has_purchase = 0
),

products AS (
  -- Cart and purchase product records, including their session start.
  SELECT DISTINCT
    e.user_pseudo_id,
    e.session_key,
    s.session_start,
    e.event_name,
    e.event_time,
    i.item_id

  FROM events AS e

  INNER JOIN sessions AS s
    ON e.session_key = s.session_key

  CROSS JOIN UNNEST(e.items) AS i

  WHERE e.event_name IN ('add_to_cart', 'purchase')
    AND i.item_id IS NOT NULL
    AND LOWER(TRIM(i.item_id)) NOT IN ('', '(not set)')
),

follow_up AS (
  -- Keep every abandoned session.
  -- Find its first matching-product purchase in a later session,
  -- up to seven days after its last recorded activity.
  SELECT
    a.session_key,
    a.session_end,
    MIN(p.event_time) AS first_later_purchase

  FROM abandoned AS a

  LEFT JOIN products AS c
    ON a.session_key = c.session_key
    AND c.event_name = 'add_to_cart'

  LEFT JOIN products AS p
    ON a.user_pseudo_id = p.user_pseudo_id
    AND c.item_id = p.item_id
    AND p.event_name = 'purchase'
    AND p.session_key != a.session_key
    AND p.session_start > a.session_end
    AND p.event_time > a.session_end
    AND p.event_time <= TIMESTAMP_ADD(a.session_end, INTERVAL 7 DAY)

  GROUP BY a.session_key, a.session_end
)

SELECT
  COUNT(*) AS total_abandoned_sessions,

  COUNTIF(
    DATE(first_later_purchase) = DATE(session_end)
  ) AS purchased_same_day,

  COUNTIF(
    first_later_purchase <= TIMESTAMP_ADD(session_end, INTERVAL 3 DAY)
  ) AS purchased_within_3_days,

  COUNTIF(
    first_later_purchase IS NOT NULL
  ) AS purchased_within_7_days

FROM follow_up;