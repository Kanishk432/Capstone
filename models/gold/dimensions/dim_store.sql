{{ config(materialized='table') }}

WITH src_store AS (

    SELECT *
    FROM {{ ref('silver_store_snapshot') }}
    WHERE dbt_valid_to IS NULL

),

transformed AS (

SELECT

    -- Surrogate Key
    {{ dbt_utils.generate_surrogate_key(['store_id','dbt_valid_from']) }} AS store_key,

    store_id,

    -- Standardized Store Name
    INITCAP(store_name) AS store_name,

    manager_id,

    -- Standardized Address
    CONCAT(
        street, ', ',
        city, ', ',
        state, ' ',
        zip_code, ', ',
        country
    ) AS address,

    city,
    state,
    zip_code,
    country,

    region,

    INITCAP(store_type) AS store_type,

    opening_date,

    -- Store Age
    DATEDIFF(year, opening_date, CURRENT_DATE()) AS store_age_years,

    -- Size Category
    CASE
        WHEN size_sq_ft < 5000 THEN 'Small'
        WHEN size_sq_ft BETWEEN 5000 AND 10000 THEN 'Medium'
        WHEN size_sq_ft > 10000 THEN 'Large'
        ELSE 'Unknown'
    END AS size_category,

    size_sq_ft,

    employee_count,

    sales_target,
    current_sales,

    -- Performance Metrics
    ROUND(
        (current_sales / NULLIF(sales_target,0)) * 100,
        2
    ) AS sales_target_achievement_percentage,

    ROUND(
        current_sales / NULLIF(size_sq_ft,0),
        2
    ) AS revenue_per_sq_ft,

    ROUND(
        current_sales / NULLIF(employee_count,0),
        2
    ) AS employee_efficiency,

    -- Performance Issue Flag
    CASE
        WHEN (current_sales / NULLIF(sales_target,0)) * 100 < 90
        THEN TRUE
        ELSE FALSE
    END AS performance_issue_flag,

    phone_number,
    email,

    is_active,

    -- SCD Tracking
    dbt_valid_from,
    dbt_valid_to

FROM src_store

)

SELECT *
FROM transformed