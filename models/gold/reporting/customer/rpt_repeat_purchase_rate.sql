{{ config(materialized='view') }}

WITH customer_orders AS (

    SELECT
        customer_key,
        COUNT(order_id) AS total_orders
    FROM {{ ref('fact_sales') }}
    GROUP BY customer_key

)

SELECT
    COUNT(CASE 
            WHEN total_orders > 1 THEN 1 
    END) * 100.0
    / 
    COUNT(*) AS repeat_purchase_rate
FROM customer_orders