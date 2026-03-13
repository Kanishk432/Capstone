{{ config(
    materialized='incremental',
    unique_key='employee_id'
) }}

WITH source AS (

    {{ flatten_json(source('bronze','employee_ext'), 'employees_data') }}

    {% if is_incremental() %}

    WHERE load_timestamp >
        (SELECT COALESCE(MAX(load_timestamp),'1900-01-01') FROM {{ this }})

    {% endif %}

),

parsed AS (

SELECT
    record:employee_id::STRING AS employee_id,
    record:work_location::STRING AS work_location,
    record:manager_id::STRING AS manager_id,
    
    {{ standardize_text('record:first_name::STRING') }} AS first_name,
    {{ standardize_text('record:last_name::STRING') }} AS last_name,
    {{ clean_email('record:email::STRING') }} AS email,
    {{ normalize_phone('record:phone::STRING') }} AS phone,
    {{ standardize_text('record:role::STRING') }} AS role,
    {{ standardize_text('record:department::STRING') }} AS department,
    TRIM(record:employment_status::STRING) AS employment_status,
    {{ standardize_text('record:education::STRING') }} AS education,
    TRIM(record:address.street::STRING) AS street,
    {{ standardize_text('record:address.city::STRING') }} AS city,
    TRIM(record:address.state::STRING) AS state,
    TRIM(record:address.zip_code::STRING) AS zip_code,
    
    TRY_TO_NUMBER(record:salary::STRING, 12, 2) AS salary,
    TRY_TO_NUMBER(record:sales_target::STRING, 12, 2) AS sales_target,
    TRY_TO_NUMBER(record:current_sales::STRING, 12, 2) AS current_sales,
    TRY_TO_NUMBER(record:performance_rating::STRING, 12, 1) AS performance_rating,

    COALESCE(
        TRY_TO_DATE(record:hire_date::STRING,'YYYY-MM-DD'),
        TRY_TO_DATE(record:hire_date::STRING,'DD-MM-YYYY')
    ) AS hire_date,
    COALESCE(
        TRY_TO_DATE(record:date_of_birth::STRING,'YYYY-MM-DD'),
        TRY_TO_DATE(record:date_of_birth::STRING,'DD-MM-YYYY')
    ) AS date_of_birth,
    COALESCE(
        TRY_TO_DATE(record:last_modified_date::STRING,'YYYY-MM-DD'),
        TRY_TO_DATE(record:last_modified_date::STRING,'DD-MM-YYYY')
    ) AS last_modified_date,

    record:certifications AS certifications,

    file_name,
    load_timestamp

FROM source

),

deduplicated AS (

SELECT *
FROM parsed
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY employee_id
    ORDER BY load_timestamp DESC
) = 1

)

SELECT * FROM deduplicated