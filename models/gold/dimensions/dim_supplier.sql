{{ config(materialized='table') }}

WITH src_supplier AS (

    SELECT *
    FROM {{ ref('silver_suppliers_snapshot') }}
    WHERE dbt_valid_to IS NULL

),

transformed AS (

SELECT

    -- Surrogate Key
    {{ dbt_utils.generate_surrogate_key(['supplier_id','dbt_valid_from']) }} AS supplier_key,

    supplier_id,

    -- Supplier Name Standardization
    INITCAP(supplier_name) AS supplier_name,

    -- Contact Information
    contact_person,
    email,
    phone,

    CONCAT(
        contact_person, ' | ',
        email, ' | ',
        phone
    ) AS contact_information,

    address,

    payment_terms,

    INITCAP(supplier_type) AS supplier_type,

    credit_rating,

    preferred_carrier,

    tax_id,

    website,

    lead_time_days,

    minimum_order_quantity,

    year_established,

    -- Supplier Age
    YEAR(CURRENT_DATE()) - year_established AS supplier_age_years,

    -- Contract Details
    contract_id,
    contract_start_date,
    contract_end_date,

    CASE
        WHEN contract_end_date < CURRENT_DATE()
        THEN 'Expired'
        ELSE 'Active'
    END AS contract_status,

    -- Supplier Performance Metrics
    performance_on_time_delivery_rate,
    performance_defect_rate,
    performance_returns_percentage,

    performance_response_time_hours,

    -- Performance Category
    CASE
        WHEN performance_on_time_delivery_rate >= 95 THEN 'Excellent'
        WHEN performance_on_time_delivery_rate >= 85 THEN 'Good'
        ELSE 'Needs Improvement'
    END AS supplier_performance_category,

    is_active,

    -- SCD Tracking
    dbt_valid_from,
    dbt_valid_to

FROM src_supplier

)

SELECT *
FROM transformed