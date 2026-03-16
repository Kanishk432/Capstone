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
    
    {{ standardize_text('record:first_name::STRING') }} AS first_name,
    {{ standardize_text('record:last_name::STRING') }} AS last_name,
    {{ clean_email('record:email::STRING') }} AS email,
    {{ normalize_phone('record:phone::STRING') }} AS phone,
    TRIM(record:address.street::STRING)   AS street,
    {{ standardize_text('record:address.city::STRING') }} AS city,
    TRIM(record:address.state::STRING) AS state,
    TRIM(record:address.zip_code::STRING) AS zip_code,
    TRIM(record:address.country::STRING)  AS country,
    {{ standardize_text('record:preferred_communication::STRING') }} AS preferred_communication,
    {{ standardize_text('record:occupation::STRING') }} AS occupation,
    {{ standardize_text('record:income_bracket::STRING') }} AS income_bracket,
    {{ standardize_text('record:loyalty_tier::STRING') }} AS loyalty_tier,
    {{ standardize_text('record:preferred_payment_method::STRING') }} AS preferred_payment_method,

    TRY_TO_NUMBER(record:total_purchases::STRING, 12, 0) AS total_purchases,

    TRY_TO_NUMBER(record:total_spend::STRING, 12, 2) AS total_spend,
    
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