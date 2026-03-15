{{ config(materialized='view') }}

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

ORDER BY total_sales DESC