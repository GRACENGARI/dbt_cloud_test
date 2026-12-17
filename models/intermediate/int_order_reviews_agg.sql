select
    order_id,
    count(*) as review_count,
    avg(review_score) as avg_review_score
from {{ ref('stg_olist__order_reviews') }}
group by order_id