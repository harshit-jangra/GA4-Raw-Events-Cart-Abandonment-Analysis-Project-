# session keys where price and quantity are null 
select session_key from (select 
distinct(session_key),
item_price,
quantity
from
(select 
concat(user_pseudo_id,'.',cast(parameters.value.int_value as string)) as session_key,
items.price as item_price,
items.quantity as quantity
from
    `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` p,
  unnest(p.event_params) as parameters, unnest(p.items) as items
  where  parameters.key = 'ga_session_id' and p.event_name = "add_to_cart"))

where quantity is null  and item_price is null 

#checking journey of the session keys to know why price or quantity is null 
# decided if price nad quantity is missing let it be null only and if quantity is missing but price is there quantity assumption is 1 

select * from (select
concat(user_pseudo_id,'.',cast(parameters.value.int_value as string)) as session_key,
event_name,
items.price as item_price,
items.quantity as quantity,
items.item_revenue as revenue,
items.item_name,
items.item_category,
TIME(TIMESTAMP_MICROS(MIN(p.event_timestamp))) AS first_interac_time
from
  `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` p,
  unnest(p.event_params) as parameters, unnest(p.items) as items
  where  parameters.key = 'ga_session_id' 
group by session_key, event_name, item_price, quantity,items.item_name,revenue,
items.item_category
order by first_interac_time)

where 