{{ config(materialized='view') }}

SELECT

    e.role,

    SUM(fs.total_sales_amount) AS total_sales

FROM {{ ref('fact_sales') }} fs

JOIN {{ ref('dim_employee') }} e
ON fs.employee_key = e.employee_key

GROUP BY
    e.role

ORDER BY
    total_sales DESC