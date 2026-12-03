-- price and qunatity see of a session id 
select * 
from (select 
  concat(e.user_pseudo_id,".",p.value.int_value) as session_key,
event_name, items.price, items.quantity,
items.price * items.quantity as ffe
from `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` e,
  unnest(e.event_params) as p, unnest(e.items) as items
where event_name = "add_to_cart" and p.key = 'ga_session_id')

where session_key = '86879682.9826661874.8914278103'

# Events checker of 1 session 

select  * 

from (select
concat(user_pseudo_id,'.',cast(parameters.value.int_value as string)) as session_key,
event_name,
TIME(TIMESTAMP_MICROS(MIN(p.event_timestamp))) AS first_interac_time
from
  `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` p,
  unnest(p.event_params) as parameters
  where  parameters.key = 'ga_session_id' 
group by session_key, event_name
order by first_interac_time
)
where session_key = '48517782.6581183636.6144091071'

# % of purchases without add to cart 

select 
  purchase_session,
  purchase_without_add_to_cart,
  round (purchase_without_add_to_cart / purchase_session * 100, 2 ) as purchase_percent_without_A2C
from 
(select 
  sum(has_purchase) as purchase_session,
  sum(case 
    when has_purchase = 1 and has_add_to_cart = 0 then 1 
    else 0 end) as purchase_without_add_to_cart
from session_table)


# sum of all main events
select 
  sum(has_view_item) as view_item,
  sum(has_add_to_cart) as add_to_cart,
  sum(has_begin_checkout) as begin_checkout,
  sum(has_add_shipping_info) as add_shipping_info,
  sum(has_add_payment_info) as add_payment_info,
  sum(has_purchase) as has_purchased
from session_table 


#sessions without any main event
select 
  countif(has_view_item = 0 and
  has_add_to_cart = 0 and 
  has_begin_checkout = 0 and
  has_add_shipping_info = 0 and
  has_add_payment_info = 0 and
  has_purchase = 0) as sessions_without_any_event

from session_table

