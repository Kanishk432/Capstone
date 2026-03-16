{{ config(materialized='view') }}

SELECT

    c.customer_id,
    c.full_name,

    SUM(fs.total_sales_amount) AS lifetime_value,
    COUNT(fs.order_id) AS total_orders

FROM {{ ref('fact_sales') }} fs

JOIN {{ ref('dim_customers') }} c
ON fs.customer_key = c.customer_key

GROUP BY
    c.customer_id,
    c.full_name

ORDER BY
    lifetime_value DESC