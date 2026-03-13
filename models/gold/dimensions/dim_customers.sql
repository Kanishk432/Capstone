{{ config(materialized='table') }}

WITH src_customer AS (

    SELECT *
    FROM {{ ref('silver_customer_snapshot') }}
    WHERE dbt_valid_to IS NULL

),

transformed AS (

SELECT

    -- Surrogate Key
    {{ dbt_utils.generate_surrogate_key(['customer_id','dbt_valid_from']) }} AS customer_key,

    customer_id,

    -- Full Name
    first_name || ' ' || last_name AS full_name,

    email,

    phone,

    -- Address Standardization
    CONCAT(
        street, ', ',
        city, ', ',
        state, ' ',
        zip_code, ', ',
        country
    ) AS address_details,

    -- Demographic Info
    occupation,
    income_bracket,
    loyalty_tier,

    -- Age Calculation
    DATEDIFF(year, birth_date, CURRENT_DATE()) AS age,

    -- Customer Segmentation
    CASE
        WHEN age BETWEEN 18 AND 35 THEN 'Young'
        WHEN age BETWEEN 36 AND 55 THEN 'Middle-aged'
        WHEN age > 55 THEN 'Senior'
        ELSE 'Unknown'
    END AS segment,

    marketing_opt_in,
    registration_date,
    last_purchase_date,

    -- SCD Tracking
    dbt_valid_from,
    dbt_valid_to

FROM src_customer

)

SELECT *
FROM transformed