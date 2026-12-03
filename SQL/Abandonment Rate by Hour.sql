select*,
 round(100 - (safe_divide(purchases_with_a2c,A2C) * 100 ), 2) as cart_abandonment_percent
from 
(select 
extract(hour from first_interac_time) as hour,
  count(session_key) as sessions,
  countif(has_view_item = 1 and has_add_to_cart = 1) as A2C,
  countif(((((has_view_item = 1 and has_add_to_cart = 1) and has_begin_checkout = 1) and has_add_shipping_info = 1) and    has_add_payment_info = 1) and has_purchase = 1 ) as purchases_with_a2c,
  
from 
  `secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table`

group by 
  hour
   )
order by cart_abandonment_percent desc
