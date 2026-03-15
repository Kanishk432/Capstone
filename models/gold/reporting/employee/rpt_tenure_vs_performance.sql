{{ config(materialized='view') }}

SELECT

    e.tenure_years,

    COUNT(DISTINCT e.employee_id) AS employee_count,

    AVG(e.performance_rating) AS avg_performance_rating,

    SUM(fs.total_sales_amount) AS total_sales,

    AVG(fs.total_sales_amount) AS avg_sales_per_employee

FROM {{ ref('fact_sales') }} fs

JOIN {{ ref('dim_employee') }} e
ON fs.employee_key = e.employee_key

GROUP BY
    e.tenure_years

ORDER BY
    e.tenure_years