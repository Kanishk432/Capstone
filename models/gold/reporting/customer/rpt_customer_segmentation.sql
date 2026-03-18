{{ config(materialized='view') }}

SELECT

    c.segment,

    COUNT(DISTINCT c.customer_key) AS customers,

    COUNT(fs.order_id) AS total_orders,

    SUM(fs.total_sales_amount) AS revenue

FROM {{ ref('fact_sales') }} fs

JOIN {{ ref('dim_customers') }} c
ON fs.customer_key = c.customer_key

GROUP BY
    c.segment

ORDER BY
    revenue DESC