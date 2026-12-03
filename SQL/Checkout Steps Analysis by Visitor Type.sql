WITH user_counts AS (
  -- One row per user type, with session counts for the four steps.
  SELECT
    user_type,

    COUNTIF(
      has_view_item = 1
      AND has_add_to_cart = 1
    ) AS a2c_sessions,

    COUNTIF(
      has_view_item = 1
      AND has_add_to_cart = 1
      AND has_begin_checkout = 1
    ) AS begin_checkout_sessions,

    COUNTIF(
      has_view_item = 1
      AND has_add_to_cart = 1
      AND has_begin_checkout = 1
      AND has_add_shipping_info = 1
    ) AS shipping_info_sessions,

    COUNTIF(
      has_view_item = 1
      AND has_add_to_cart = 1
      AND has_begin_checkout = 1
      AND has_add_shipping_info = 1
      AND has_add_payment_info = 1
    ) AS payment_info_sessions

  FROM
    `secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table`

  WHERE user_type IN ('New', 'Returning')

  GROUP BY user_type
),

sessions AS (
  -- Keeps the two user groups and adds a third row combining them.
  SELECT
    CASE
      WHEN user_type = 'New' THEN 'New user'
      WHEN user_type = 'Returning' THEN 'Returning user'
    END AS user_type,
    a2c_sessions,
    begin_checkout_sessions,
    shipping_info_sessions,
    payment_info_sessions

  FROM user_counts

  UNION ALL

  SELECT
    'Both users',
    SUM(a2c_sessions),
    SUM(begin_checkout_sessions),
    SUM(shipping_info_sessions),
    SUM(payment_info_sessions)

  FROM user_counts
)

SELECT
  user_type,
  a2c_sessions,
  begin_checkout_sessions,
  shipping_info_sessions,
  payment_info_sessions,

  ROUND(
    100 - (
      SAFE_DIVIDE(begin_checkout_sessions, a2c_sessions) * 100
    ),
    2
  ) AS a2c_to_checkout_drop_percent,

  ROUND(
    100 - (
      SAFE_DIVIDE(payment_info_sessions, shipping_info_sessions) * 100
    ),
    2
  ) AS shipping_to_payment_drop_percent

FROM sessions

ORDER BY
  CASE user_type
    WHEN 'New user' THEN 1
    WHEN 'Returning user' THEN 2
    WHEN 'Both users' THEN 3
  END;
 
  