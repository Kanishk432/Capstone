{{ config(materialized='table') }}

WITH employee_src AS (

    SELECT *
    FROM {{ ref('silver_employees_snapshot') }}
    WHERE dbt_valid_to IS NULL

),

transformed AS (

SELECT

    -- Surrogate Key
    {{ dbt_utils.generate_surrogate_key(['employee_id','dbt_valid_from']) }} AS employee_key,

    employee_id,

    -- Full Name
    CONCAT(first_name,' ',last_name) AS full_name,

    -- Standardized Role
    CASE
        WHEN role ILIKE '%sales associate%' THEN 'Associate'
        WHEN role ILIKE '%store manager%' THEN 'Manager'
        WHEN role ILIKE '%senior manager%' THEN 'Senior Manager'
        ELSE role
    END AS role,

    department,

    work_location,

    manager_id,

    -- Tenure Calculation
    DATEDIFF(year, hire_date, CURRENT_DATE) AS tenure_years,

    hire_date,

    email,

    phone,

    employment_status,

    education,

    city,
    state,

    salary,

    performance_rating,

    sales_target,
    current_sales,

    -- Performance Metrics
    CASE
        WHEN sales_target > 0
        THEN (current_sales / sales_target) * 100
        ELSE NULL
    END AS target_achievement_percentage,

    -- Placeholder (Will be derived from FACT_SALES later)
    NULL AS orders_processed,

    -- Total Sales Amount
    current_sales AS total_sales_amount,

    certifications,

    dbt_valid_from,
    dbt_valid_to

FROM employee_src

)

SELECT *
FROM transformed