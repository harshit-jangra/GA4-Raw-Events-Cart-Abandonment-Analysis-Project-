WITH user_counts AS (
  SELECT
    1 AS step_order,
    'view_item' AS step,
    COUNT(DISTINCT IF(
      has_view_item = 1, user_pseudo_id, NULL
    )) AS independent_count,
    COUNT(DISTINCT IF(
      has_view_item = 1, user_pseudo_id, NULL
    )) AS cumulative_count
  FROM `secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table`

  UNION ALL

  SELECT
    2,
    'add_to_cart',
    COUNT(DISTINCT IF(
      has_add_to_cart = 1, user_pseudo_id, NULL
    )),
    COUNT(DISTINCT IF(
      has_view_item = 1
      AND has_add_to_cart = 1,
      user_pseudo_id, NULL
    ))
  FROM `secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table`

  UNION ALL

  SELECT
    3,
    'begin_checkout',
    COUNT(DISTINCT IF(
      has_begin_checkout = 1, user_pseudo_id, NULL
    )),
    COUNT(DISTINCT IF(
      has_view_item = 1
      AND has_add_to_cart = 1
      AND has_begin_checkout = 1,
      user_pseudo_id, NULL
    ))
  FROM `secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table`

  UNION ALL

  SELECT
    4,
    'add_shipping_info',
    COUNT(DISTINCT IF(
      has_add_shipping_info = 1, user_pseudo_id, NULL
    )),
    COUNT(DISTINCT IF(
      has_view_item = 1
      AND has_add_to_cart = 1
      AND has_begin_checkout = 1
      AND has_add_shipping_info = 1,
      user_pseudo_id, NULL
    ))
  FROM `secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table`

  UNION ALL

  SELECT
    5,
    'add_payment_info',
    COUNT(DISTINCT IF(
      has_add_payment_info = 1, user_pseudo_id, NULL
    )),
    COUNT(DISTINCT IF(
      has_view_item = 1
      AND has_add_to_cart = 1
      AND has_begin_checkout = 1
      AND has_add_shipping_info = 1
      AND has_add_payment_info = 1,
      user_pseudo_id, NULL
    ))
  FROM `secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table`

  UNION ALL

  SELECT
    6,
    'purchase',
    COUNT(DISTINCT IF(
      has_purchase = 1, user_pseudo_id, NULL
    )),
    COUNT(DISTINCT IF(
      has_view_item = 1
      AND has_add_to_cart = 1
      AND has_begin_checkout = 1
      AND has_add_shipping_info = 1
      AND has_add_payment_info = 1
      AND has_purchase = 1,
      user_pseudo_id, NULL
    ))
  FROM `secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table`
)

SELECT
  step,
  independent_count,
  cumulative_count,
  independent_count - cumulative_count AS gap_in_sessions,
  ROUND(
    SAFE_DIVIDE(
      independent_count - cumulative_count,
      independent_count
    ) * 100,
    2
  ) AS percent_of_gap
FROM user_counts
ORDER BY step_order;