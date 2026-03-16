{{ config(materialized='view') }}

WITH product_sales AS (

SELECT

    p.product_name,
    p.category,

    SUM(fs.quantity_sold) AS total_quantity_sold,
    SUM(fs.total_sales_amount) AS total_sales

FROM {{ ref('fact_sales') }} fs

JOIN {{ ref('dim_product') }} p
ON fs.product_key = p.product_key

GROUP BY
    p.product_name,
    p.category

)

SELECT *
FROM product_sales
QUALIFY ROW_NUMBER() OVER (ORDER BY total_quantity_sold DESC) <= 5