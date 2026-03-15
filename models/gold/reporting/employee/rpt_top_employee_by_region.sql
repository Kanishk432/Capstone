WITH ranked_sales AS (

SELECT
    s.region,
    e.full_name,
    SUM(fs.total_sales_amount) AS total_sales,
    ROW_NUMBER() OVER (PARTITION BY s.region ORDER BY SUM(fs.total_sales_amount) DESC) AS rn

FROM {{ ref('fact_sales') }} fs

JOIN {{ ref('dim_employee') }} e
ON fs.employee_key = e.employee_key

JOIN {{ ref('dim_store') }} s
ON fs.store_key = s.store_key

GROUP BY
    s.region,
    e.full_name

)

SELECT *
FROM ranked_sales
WHERE rn <= 3