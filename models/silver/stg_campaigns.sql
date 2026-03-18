{{ config(
    materialized='incremental',
    unique_key='campaign_id'
) }}

WITH source AS (

    {{ flatten_json(source('bronze','campaign_ext'), 'campaigns_data') }}

    {% if is_incremental() %}

    WHERE load_timestamp >
        (SELECT COALESCE(MAX(load_timestamp),'1900-01-01') FROM {{ this }})

    {% endif %}

),

parsed AS (

SELECT
    record:campaign_id::STRING AS campaign_id,

    {{ standardize_text('record:campaign_name::STRING') }} AS campaign_name,
    {{ standardize_text('record:target_audience::STRING') }} AS target_audience,
    {{ standardize_text('record:campaign_type::STRING') }} AS campaign_type,
    {{ standardize_text('record:channel::STRING') }} AS channel,
    TRIM(record:description::STRING) AS description,

    TRY_TO_NUMBER(
        REPLACE(REPLACE(record:budget::STRING,'$',''),',',''),
        12,2
    ) AS budget_USD,

    TRY_TO_NUMBER(
        REPLACE(REPLACE(record:total_cost::STRING,'$',''),',',''),
        12,2
    ) AS total_cost_USD,

    TRY_TO_NUMBER(
        REPLACE(REPLACE(record:total_revenue::STRING,'$',''),',',''),
        12,2
    ) AS total_revenue_USD,

    TRY_TO_NUMBER(record:roi_calculation::STRING, 12, 2) AS roi_calculation,
    
    TRY_TO_TIMESTAMP(record:start_date::STRING) AS start_date,
    TRY_TO_TIMESTAMP(record:end_date::STRING) AS end_date,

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
    PARTITION BY campaign_id
    ORDER BY load_timestamp DESC
) = 1

)

SELECT * FROM deduplicated