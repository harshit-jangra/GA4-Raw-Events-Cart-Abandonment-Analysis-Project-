WITH abandoned_sessions AS (
    SELECT DISTINCT session_key
    FROM `secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table`
    WHERE has_add_to_cart = 1
      AND has_begin_checkout = 0
),

session_events AS (
    SELECT
        CONCAT(
            p.user_pseudo_id, '.',
            CAST((
                SELECT value.int_value
                FROM UNNEST(p.event_params)
                WHERE key = 'ga_session_id'
            ) AS STRING)
        ) AS session_key,

        p.event_name,
        p.event_timestamp,

        (
            SELECT value.string_value
            FROM UNNEST(p.event_params)
            WHERE key = 'page_title'
        ) AS page_title,

        (
            SELECT value.string_value
            FROM UNNEST(p.event_params)
            WHERE key = 'page_location'
        ) AS page_location

    FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` AS p
),

last_a2c AS (
    SELECT
        e.session_key,
        MAX(e.event_timestamp) AS last_a2c_time
    FROM session_events AS e
    INNER JOIN abandoned_sessions AS a
        ON e.session_key = a.session_key
    WHERE e.event_name = 'add_to_cart'
    GROUP BY e.session_key
),

events_after_a2c AS (
    SELECT e.*
    FROM session_events AS e
    INNER JOIN last_a2c AS a
        ON e.session_key = a.session_key
       AND e.event_timestamp > a.last_a2c_time
),

session_summary AS (
    SELECT
        a.session_key,
        COUNT(e.event_timestamp) AS later_events,
        COUNTIF(e.event_name = 'view_item') AS product_views,
        COUNTIF(e.event_name = 'user_engagement') AS engagement_events
    FROM last_a2c AS a
    LEFT JOIN events_after_a2c AS e
        ON a.session_key = e.session_key
    GROUP BY a.session_key
),

activities AS (
    SELECT
        session_key,
        CASE
            WHEN later_events = 0
                THEN 'Left website'
            WHEN product_views > 0
                THEN 'Browsed products'
            WHEN engagement_events > 0 AND product_views = 0
                THEN 'Engaged on website'
        END AS activity
    FROM session_summary

    UNION ALL

    SELECT
        session_key,
        CASE LOWER(TRIM(page_title))
            WHEN 'frequently asked questions' THEN 'Visited FAQs'
            WHEN 'shipping information'       THEN 'Visited shipping'
            WHEN 'return policy'              THEN 'Visited return policy'
            WHEN 'privacy policy'             THEN 'Visited privacy policy'
        END AS activity
    FROM events_after_a2c
    WHERE event_name = 'page_view'
      AND LOWER(page_location) LIKE '%store-policies%'
),

activity_labels AS (
    SELECT activity, display_order
    FROM UNNEST([
        'Left website',
        'Browsed products',
        'Engaged on website',
        'Visited FAQs',
        'Visited shipping',
        'Visited return policy',
        'Visited privacy policy'
    ]) AS activity WITH OFFSET AS display_order
)

SELECT
    l.activity,
    COUNT(DISTINCT a.session_key) AS sessions
FROM activity_labels AS l
LEFT JOIN activities AS a
    ON l.activity = a.activity
GROUP BY l.activity, l.display_order
ORDER BY l.display_order