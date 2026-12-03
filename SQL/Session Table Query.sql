create table `secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table` as

With a2c as (
  select
    concat(p1.user_pseudo_id, '.', cast(parameters.value.int_value as string)) as session_key,
    sum(product.price * coalesce(product.quantity, 1)) as total_A2C_value
  from
    `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` p1,
    unnest(p1.items) as product,
    unnest(p1.event_params) as parameters
  where
    p1.event_name = "add_to_cart"
    and parameters.key = 'ga_session_id'
  group by
    session_key
),

purchase_summary as (
  select
    concat(p1.user_pseudo_id, '.', cast(parameters.value.int_value as string)) as session_key,
    sum(product.item_revenue) as item_revenue
  from
    `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` p1,
    unnest(p1.items) as product,
    unnest(p1.event_params) as parameters
  where
    parameters.key = 'ga_session_id'
    and p1.event_name = 'purchase'
  group by
    session_key
)

select
  concat(user_pseudo_id, '.', cast(parameters.value.int_value as string)) as session_key,
  p.user_pseudo_id,
  min(parse_date('%Y%m%d', p.event_date)) as session_date,
  TIME(TIMESTAMP_MICROS(MIN(p.event_timestamp))) AS first_interac_time,
  a2c.total_A2C_value as total_a2c_value,
  purchase.item_revenue as purchase_revenue,
  p.device.category,
  p.geo.country,
  p.traffic_source.medium,

  case
    when (
      select p.value.int_value
      from unnest(p.event_params) p
      where p.key = 'ga_session_number'
    ) = 1 Then 'New'
    when (
      select p.value.int_value
      from unnest(p.event_params) p
      where p.key = 'ga_session_number'
    ) > 1 Then 'Returning'
    Else 'Unknown'
  END as user_type,

  max(case when event_name = 'view_item'         then 1 else 0 end) as has_view_item,
  max(case when event_name = 'add_to_cart'       then 1 else 0 end) as has_add_to_cart,
  max(case when event_name = 'begin_checkout'    then 1 else 0 end) as has_begin_checkout,
  max(case when event_name = 'add_shipping_info' then 1 else 0 end) as has_add_shipping_info,
  max(case when event_name = 'add_payment_info'  then 1 else 0 end) as has_add_payment_info,
  max(case when event_name = 'purchase'          then 1 else 0 end) as has_purchase

from
  `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` p,
  unnest(p.event_params) as parameters
Left Join a2c
  on concat(user_pseudo_id, '.', cast(parameters.value.int_value as string)) = a2c.session_key
Left Join purchase_summary as purchase
  on concat(user_pseudo_id, '.', cast(parameters.value.int_value as string)) = purchase.session_key

where
  parameters.key = 'ga_session_id'

group by
  session_key,
  p.user_pseudo_id,
  p.device.category,
  p.geo.country,
  p.traffic_source.medium,
  user_type,
  total_a2c_value,
  purchase_revenue