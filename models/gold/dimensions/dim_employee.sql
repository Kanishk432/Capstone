{{ config(materialized='table') }}

WITH employee_src AS (

    SELECT *
    FROM {{ ref('silver_employees_snapshot') }}
    WHERE dbt_valid_to IS NULL

),

orders_agg AS (

SELECT
    employee_id,
    COUNT(DISTINCT order_id) AS orders_processed,
    SUM(total_amount) AS total_sales_amount
FROM {{ ref('silver_orders_snapshot') }}
GROUP BY employee_id

),

transformed AS (

SELECT

    -- Surrogate Key
    {{ dbt_utils.generate_surrogate_key(['e.employee_id','e.dbt_valid_from']) }} AS employee_key,

    e.employee_id,

    -- Full Name
    CONCAT(e.first_name,' ',e.last_name) AS full_name,

    -- Standardized Role
    CASE
        WHEN e.role ILIKE '%sales associate%' THEN 'Associate'
        WHEN e.role ILIKE '%store manager%' THEN 'Manager'
        WHEN e.role ILIKE '%senior manager%' THEN 'Senior Manager'
        ELSE e.role
    END AS role,

    e.department,
    e.work_location,
    e.manager_id,

    -- Tenure Calculation
    DATEDIFF(year, e.hire_date, CURRENT_DATE) AS tenure_years,

    e.hire_date,
    e.email,
    e.phone,
    e.employment_status,
    e.education,

    e.city,
    e.state,

    e.salary,
    e.performance_rating,

    e.sales_target,
    e.current_sales,

    -- Performance Metrics
    CASE
        WHEN e.sales_target > 0
        THEN (e.current_sales / e.sales_target) * 100
        ELSE NULL
    END AS target_achievement_percentage,

    -- Orders Processed (from orders table)
    o.orders_processed,

    -- Total Sales Amount from orders
    o.total_sales_amount,

    e.certifications,

    e.dbt_valid_from,
    e.dbt_valid_to

FROM employee_src e
LEFT JOIN orders_agg o
    ON e.employee_id = o.employee_id

)

SELECT *
FROM transformed