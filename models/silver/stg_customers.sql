{{ config(
    materialized='incremental',
    unique_key='customer_id'
) }}

WITH source AS (

    {{ flatten_json(source('bronze','customer_ext'), 'customers_data') }}

    {% if is_incremental() %}

    WHERE load_timestamp >
        (SELECT COALESCE(MAX(load_timestamp),'1900-01-01') FROM {{ this }})

    {% endif %}

),

parsed AS (

SELECT
    record:customer_id::STRING     AS customer_id,

    record:first_name::STRING       AS first_name,
    record:last_name::STRING        AS last_name,
    record:email::STRING            AS email,
    record:phone::STRING            AS phone,
    record:address.street::STRING   AS street,
    record:address.city::STRING     AS city,
    record:address.state::STRING    AS state,
    record:address.zip_code::STRING AS zip_code,
    record:address.country::STRING  AS country,
    record:preferred_communication::STRING AS preferred_communication,
    record:occupation::STRING       AS occupation,
    record:income_bracket::STRING   AS income_bracket,
    record:loyalty_tier::STRING     AS loyalty_tier,
    record:preferred_payment_method::STRING AS preferred_payment_method,

    record:total_purchases::INTEGER AS total_purchases,
    record:total_spend::NUMBER      AS total_spend,
    
    record:marketing_opt_in::BOOLEAN AS marketing_opt_in,

    COALESCE(
        TRY_TO_DATE(record:birth_date::STRING,'YYYY-MM-DD'),
        TRY_TO_DATE(record:birth_date::STRING,'DD-MM-YYYY')
    ) AS birth_date,

    COALESCE(
        TRY_TO_DATE(record:registration_date::STRING,'YYYY-MM-DD'),
        TRY_TO_DATE(record:registration_date::STRING,'DD-MM-YYYY')
    ) AS registration_date,

    COALESCE(
        TRY_TO_DATE(record:last_purchase_date::STRING,'YYYY-MM-DD'),
        TRY_TO_DATE(record:last_purchase_date::STRING,'DD-MM-YYYY')
    ) AS last_purchase_date,

    COALESCE(
        TRY_TO_DATE(record:last_modified_date::STRING,'YYYY-MM-DD'),
        TRY_TO_DATE(record:last_modified_date::STRING,'DD-MM-YYYY')
    ) AS last_modified_date,

    file_name,
    load_timestamp

FROM source

),

deduplicated AS (

SELECT *
FROM parsed
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY customer_id
    ORDER BY load_timestamp DESC
) = 1

)

SELECT * FROM deduplicated