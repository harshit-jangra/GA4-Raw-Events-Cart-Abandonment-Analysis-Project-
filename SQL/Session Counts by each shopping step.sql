with sessions as (select 
  "view_item" as Steps,
  sum(has_view_item) as independent_sessions ,
  countif(has_view_item = 1) as session_with_all_previous_steps
from
`secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table`

UNION ALL 

select
  "Add_to_cart",
  sum(has_add_to_cart),
  countif(has_view_item = 1 and has_add_to_cart = 1)
from
`secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table`

UNION ALL 

select
  "begin_checkout",
  sum(has_begin_checkout),
  countif((has_view_item = 1 and has_add_to_cart = 1) and has_begin_checkout = 1)
from
`secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table`

UNION ALL 

select
  "add_shipping_info",
  sum(has_add_shipping_info),
  countif(((has_view_item = 1 and has_add_to_cart = 1) and has_begin_checkout = 1) and has_add_shipping_info = 1)

from
`secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table`

UNION ALL 

select
  "add_payment_info",
  sum(has_add_payment_info),
  countif((((has_view_item = 1 and has_add_to_cart = 1) and has_begin_checkout = 1) and has_add_shipping_info = 1) and has_add_payment_info = 1 )

from
`secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table`

UNION ALL 

select
  "purchase",
  sum(has_purchase),
  countif(((((has_view_item = 1 and has_add_to_cart = 1) and has_begin_checkout = 1) and has_add_shipping_info = 1) and has_add_payment_info = 1) and has_purchase = 1 )

from
`secret-sphinx-436410-t3.Funnel_For_shopper_Analysis.Session_table`)


select *,
round(gap_in_sessions / independent_sessions * 100, 2 ) as percent_of_gap
from 
    (select 
     steps,
     independent_sessions,
    session_with_all_previous_steps,
     independent_sessions - session_with_all_previous_steps as gap_in_sessions,
    from sessions
    )

