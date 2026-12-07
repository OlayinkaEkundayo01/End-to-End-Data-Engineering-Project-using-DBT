{{ config(materialized='table') }}

with cleaned as (
    select
        transaction_id,
        cast(order_date as date) as order_date,
        customer_id,
        customer_name,
        case
            when country in ('US', 'UK', 'IN', 'DE', 'FR', 'CA', 'AU') then country
            else 'Unknown'
        end as country,
        product_id,
        product_category,
        case when quantity > 0 then quantity else 1 end as quantity,
        case when price > 0 then price else 0 end as price,
        order_status
    from {{ ref('br_ecommerce_sales') }}
    where customer_id is not null
      and cast(order_date as date) <= current_date
),

dedup_transactions as (
    select *,
        row_number() over (
            partition by transaction_id
            order by order_date desc
        ) as rn_txn
    from cleaned
),

dedup_customers as (
    select *,
        row_number() over (
            partition by customer_id
            order by order_date desc, transaction_id desc  -- tie-breaker for same-day orders
        ) as rn_customer
    from dedup_transactions
    where rn_txn = 1
)

select
    transaction_id,
    order_date,
    customer_id,
    customer_name,
    country,
    product_id,
    product_category,
    quantity,
    price,
    order_status
from dedup_customers
where rn_customer = 1