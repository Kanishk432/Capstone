{{ config(materialized='view') }}

SELECT

    c.segment,

    fs.sales_channel,

    COUNT(DISTINCT fs.order_id) AS total_orders,

    COUNT(DISTINCT fs.customer_key) AS unique_customers,

    SUM(fs.quantity_sold) AS total_units_purchased,

    SUM(fs.total_sales_amount) AS total_revenue,

    AVG(fs.total_sales_amount) AS avg_order_value

FROM {{ ref('fact_sales') }} fs

JOIN {{ ref('dim_customers') }} c
ON fs.customer_key = c.customer_key

GROUP BY
    c.segment,
    fs.sales_channel

ORDER BY 
    total_orders DESC