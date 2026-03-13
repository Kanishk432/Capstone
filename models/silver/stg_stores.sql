{{ config(
    materialized='incremental',
    unique_key='store_id'
) }}

WITH source AS (

    {{ flatten_json(source('bronze','store_ext'), 'stores_data') }}

    {% if is_incremental() %}

    WHERE load_timestamp >
        (SELECT COALESCE(MAX(load_timestamp),'1900-01-01') FROM {{ this }})

    {% endif %}

),

parsed AS (

SELECT
    record:store_id::STRING AS store_id,
    record:manager_id::STRING AS manager_id,
    
    {{ standardize_text('record:store_name::STRING') }} AS store_name,
    TRIM(record:address.street::STRING) AS street,
    {{ standardize_text('record:address.city::STRING') }} AS city,
    TRIM(record:address.state::STRING) AS state,
    TRIM(record:address.zip_code::STRING) AS zip_code,
    TRIM(record:address.country::STRING) AS country,
    TRIM(record:region::STRING) AS region,
    {{ standardize_text('record:store_type::STRING') }} AS store_type,
    {{ normalize_phone('record:phone_number::STRING') }} AS phone_number,
    {{ clean_email('record:email::STRING') }} AS email,

    TRY_TO_TIME(SPLIT_PART(record:operating_hours.weekdays::STRING,'-',1)) AS weekdays_start,
    TRY_TO_TIME(SPLIT_PART(record:operating_hours.weekdays::STRING,'-',2)) AS weekdays_end,
    TRY_TO_TIME(SPLIT_PART(record:operating_hours.weekends::STRING,'-',1)) AS weekends_start,
    TRY_TO_TIME(SPLIT_PART(record:operating_hours.weekends::STRING,'-',2)) AS weekends_end,
    TRY_TO_TIME(SPLIT_PART(record:operating_hours.holidays::STRING,'-',1)) AS holidays_start,
    TRY_TO_TIME(SPLIT_PART(record:operating_hours.holidays::STRING,'-',2)) AS holidays_end,
    
    TRY_TO_NUMBER(record:employee_count::STRING, 10, 0) AS employee_count,

    TRY_TO_NUMBER(record:size_sq_ft::STRING, 10, 2) AS size_sq_ft,
    TRY_TO_NUMBER(record:monthly_rent::STRING, 10, 2) AS monthly_rent,
    TRY_TO_NUMBER(record:sales_target::STRING, 10, 2) AS sales_target,
    TRY_TO_NUMBER(record:current_sales::STRING, 10, 2) AS current_sales,

    record:is_active::BOOLEAN AS is_active,

    record:services AS services,

    COALESCE(
        TRY_TO_DATE(record:opening_date::STRING,'YYYY-MM-DD'),
        TRY_TO_DATE(record:opening_date::STRING,'DD-MM-YYYY')
    ) AS opening_date,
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
    PARTITION BY store_id
    ORDER BY load_timestamp DESC
) = 1

)

SELECT * FROM deduplicated