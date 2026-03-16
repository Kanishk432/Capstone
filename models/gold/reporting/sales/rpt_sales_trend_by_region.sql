{{ config(materialized='view') }}

SELECT

    d.year,
    d.month,
    s.region,

    SUM(fs.total_sales_amount) AS monthly_sales,
    SUM(fs.profit_amount) AS monthly_profit

FROM {{ ref('fact_sales') }} fs

JOIN {{ ref('dim_date') }} d
ON fs.date_key = d.date_key

JOIN {{ ref('dim_store') }} s
ON fs.store_key = s.store_key

GROUP BY 
    d.year, 
    d.month, 
    s.region

ORDER BY 
    s.region, 
    d.year, 
    d.month