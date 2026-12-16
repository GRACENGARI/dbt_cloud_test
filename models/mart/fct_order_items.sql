{{
    config(
        tags=['order_item']
    )
}}

select
   {{ dbt_utils.generate_surrogate_key(['i.order_id', 'i.order_item_number']) }} as order_item_key,
    i.*,
    cast(o.purchased_at as timestamp) as purchased_at,
    c.customer_unique_id
from {{ ref('int_order_items_enriched') }} as i
left join {{ ref('fct_orders') }} as o
    on i.order_id = o.order_id
left join {{ ref('stg_olist__customers') }} as c
    on o.customer_id = c.customer_id