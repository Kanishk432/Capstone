{{ config(materialized='view') }}

SELECT

    p.category,
    p.subcategory,

    SUM(fs.total_sales_amount) AS total_sales,
    SUM(fs.quantity_sold) AS total_units_sold,
    SUM(fs.profit_amount) AS total_profit

FROM {{ ref('fact_sales') }} fs

JOIN {{ ref('dim_product') }} p
ON fs.product_key = p.product_key

GROUP BY 
    p.category, 
    p.subcategory

ORDER BY 
    total_sales DESC