
{{
    config(
        materialized='incremental',
        unique_key='order_id',
        tags=['orders']
    )
}}

select
    *,
    date_diff(date(delivered_at), date(purchased_at), day) as days_to_deliver,
    date_diff(date(delivered_at), date(estimated_delivery_at), day) as days_vs_estimate,
    coalesce(delivered_at > estimated_delivery_at, false) as is_late
from {{ ref('int_orders_enriched') }}
{% if is_incremental() %}
where purchased_at >= (
    select timestamp_sub(max(purchased_at), interval 60 day)
    from {{ this }}
)
{% endif %}