{{ config(
    materialized='incremental',
    unique_key='supplier_id'
) }}

WITH source AS (

    {{ flatten_json(source('bronze','supplier_ext'), 'suppliers_data') }}

    {% if is_incremental() %}

    WHERE load_timestamp >
        (SELECT COALESCE(MAX(load_timestamp),'1900-01-01') FROM {{ this }})

    {% endif %}

),

parsed AS (

SELECT
    record:supplier_id::STRING AS supplier_id,
    
    {{ standardize_text('record:supplier_name::STRING') }} AS supplier_name,
    {{ standardize_text('record:contact_information.contact_person::STRING') }} AS contact_person,
    {{ clean_email('record:contact_information.email::STRING') }} AS email,
    {{ normalize_phone('record:contact_information.phone::STRING') }} AS phone,
    TRIM(record:contact_information.address::STRING) AS address,
    TRIM(record:payment_terms::STRING) AS payment_terms,
    {{ standardize_text('record:supplier_type::STRING') }} AS supplier_type,
    TRIM(record:contract_details.contract_id::STRING) AS contract_id,
    TRIM(record:performance_metrics.quality_rating::STRING) AS performance_quality_rating,
    TRIM(record:preferred_carrier::STRING) AS preferred_carrier,
    {{ standardize_text('record:credit_rating::STRING') }} AS credit_rating,
    TRIM(record:tax_id::STRING) AS tax_id,
    TRIM(record:website::STRING) AS website,

    TRY_TO_NUMBER(record:lead_time_days::STRING, 12, 0) AS lead_time_days,
    TRY_TO_NUMBER(record:minimum_order_quantity::STRING, 12, 0) AS minimum_order_quantity,
    TRY_TO_NUMBER(record:year_established::STRING, 12, 0) AS year_established,
    TRY_TO_NUMBER(record:performance_metrics.response_time_hours::STRING, 12, 0) AS performance_response_time_hours,
    
    TRY_TO_NUMBER(record:performance_metrics.on_time_delivery_rate::STRING, 12, 2) AS performance_on_time_delivery_rate,
    TRY_TO_NUMBER(record:performance_metrics.average_delay_days::STRING, 12, 2) AS performance_average_delay_days,
    TRY_TO_NUMBER(record:performance_metrics.defect_rate::STRING, 12, 2) AS performance_defect_rate,
    TRY_TO_NUMBER(record:performance_metrics.returns_percentage::STRING, 12, 2) AS performance_returns_percentage,

    record:renewal_option::BOOLEAN AS contract_renewal_option,
    record:exclusivity::BOOLEAN AS contract_exclusivity,
    record:is_active::BOOLEAN AS is_active,

    COALESCE(
        TRY_TO_DATE(record:contract_details.start_date::STRING,'YYYY-MM-DD'),
        TRY_TO_DATE(record:contract_details.start_date::STRING,'DD-MM-YYYY')
    ) AS contract_start_date,
    COALESCE(
        TRY_TO_DATE(record:contract_details.end_date::STRING,'YYYY-MM-DD'),
        TRY_TO_DATE(record:contract_details.end_date::STRING,'DD-MM-YYYY')
    ) AS contract_end_date,
    COALESCE(
        TRY_TO_DATE(record:last_order_date::STRING,'YYYY-MM-DD'),
        TRY_TO_DATE(record:last_order_date::STRING,'DD-MM-YYYY')
    ) AS last_order_date,
    COALESCE(
        TRY_TO_DATE(record:last_modified_date::STRING,'YYYY-MM-DD'),
        TRY_TO_DATE(record:last_modified_date::STRING,'DD-MM-YYYY')
    ) AS last_modified_date,

    record:categories_supplied AS categories_supplied,

    file_name,
    load_timestamp

FROM source

),

deduplicated AS (

SELECT *
FROM parsed
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY supplier_id
    ORDER BY load_timestamp DESC
) = 1

)

SELECT * FROM deduplicated