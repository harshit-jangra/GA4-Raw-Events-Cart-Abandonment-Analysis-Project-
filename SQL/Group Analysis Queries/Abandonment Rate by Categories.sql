-- Category abandonment at SESSION level.
-- A cart session counts as "bought" if the same session had any purchase event.
-- (Item-level matching failed: only 2,510 of 14,072 purchased items matched a cart item in the same session.)
WITH base AS (
  SELECT
    CONCAT(
      user_pseudo_id, '.',
      CAST(
        (SELECT value.int_value
         FROM UNNEST(event_params)
         WHERE key = 'ga_session_id') AS STRING
      )
    ) AS session_key,
    event_name,
    items
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE event_name IN ('add_to_cart', 'purchase')
    AND user_pseudo_id IS NOT NULL
),

-- Sessions with at least one purchase
session_purchase AS (
  SELECT DISTINCT session_key
  FROM base
  WHERE event_name = 'purchase'
    AND session_key IS NOT NULL
),

-- One row per item added to cart, with its category label and price
cart_items AS (
  SELECT
    b.session_key,
    i.item_category AS category,
    i.price
  FROM base AS b, UNNEST(b.items) AS i
  WHERE b.event_name = 'add_to_cart'
    AND b.session_key IS NOT NULL
    AND i.item_category IS NOT NULL
    AND TRIM(i.item_category) != ''
    AND LOWER(TRIM(i.item_category)) != '(not set)'
),

-- One row per category. DISTINCT counts each session once per category.
category_counts AS (
  SELECT
    c.category,
    ROUND(AVG(c.price), 2) AS avg_category_price,
    COUNT(DISTINCT c.session_key) AS A2C,
    COUNT(DISTINCT IF(p.session_key IS NOT NULL, c.session_key, NULL))
      AS purchases_with_a2c
  FROM cart_items AS c
  LEFT JOIN session_purchase AS p
    ON c.session_key = p.session_key
  GROUP BY c.category
)

SELECT
  category,
  avg_category_price,
  A2C,
  purchases_with_a2c,
  ROUND(100 - SAFE_DIVIDE(purchases_with_a2c, A2C) * 100, 2)
    AS cart_abandonment_percent
FROM category_counts
ORDER BY A2C DESC