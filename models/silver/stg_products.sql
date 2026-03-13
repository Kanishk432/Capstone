{{ config(
    materialized='incremental',
    unique_key='product_id'
) }}

WITH source AS (

    {{ flatten_json(source('bronze','product_ext'), 'products_data') }}

    {% if is_incremental() %}

    WHERE load_timestamp >
        (SELECT COALESCE(MAX(load_timestamp),'1900-01-01') FROM {{ this }})

    {% endif %}

),

parsed AS (

SELECT
    record:product_id::STRING AS product_id,
    record:supplier_id::STRING AS supplier_id,
    
    {{ standardize_text('record:name::STRING') }} AS name,
    TRIM(record:short_description::STRING) AS short_description,
    TRIM(record:technical_specs::STRING) AS technical_specs,
    {{ standardize_text('record:category::STRING') }} AS category,
    {{ standardize_text('record:subcategory::STRING') }} AS subcategory,
    {{ standardize_text('record:product_line::STRING') }} AS product_line,
    TRIM(record:brand::STRING) AS brand,
    TRIM(record:color::STRING) AS color,
    TRIM(record:size::STRING) AS size,
    TRIM(record:warranty_period::STRING) AS warranty_period,

    -- For weight
    TRY_TO_NUMBER(REGEXP_REPLACE(record:weight::STRING, '[^0-9\.]', '')) AS weight_value,
    TRIM(REGEXP_REPLACE(record:weight::STRING, '[0-9\.]+', '')) AS weight_unit,

    -- For dimensions
    SPLIT_PART(REGEXP_REPLACE(record:dimensions::STRING, '[^0-9 x\.]', ''), ' x ', 1)::NUMBER AS length_value,
    SPLIT_PART(REGEXP_REPLACE(record:dimensions::STRING, '[^0-9 x\.]', ''), ' x ', 2)::NUMBER AS width_value,
    SPLIT_PART(REGEXP_REPLACE(record:dimensions::STRING, '[^0-9 x\.]', ''), ' x ', 3)::NUMBER AS height_value,
    TRIM(REGEXP_REPLACE(record:dimensions::STRING, '[0-9 x\.]+', '')) AS dimensions_unit,
        
    TRY_TO_NUMBER(record:stock_quantity::STRING, 12, 0) AS stock_quantity,
    TRY_TO_NUMBER(record:reorder_level::STRING, 12, 0) AS reorder_level,

    TRY_TO_NUMBER(record:unit_price::STRING, 12, 2) AS unit_price,
    TRY_TO_NUMBER(record:cost_price::STRING, 12, 2) AS cost_price,
    
    record:is_featured::BOOLEAN AS is_featured,

    COALESCE(
        TRY_TO_DATE(record:launch_date::STRING,'YYYY-MM-DD'),
        TRY_TO_DATE(record:launch_date::STRING,'DD-MM-YYYY')
    ) AS launch_date,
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
    PARTITION BY product_id
    ORDER BY load_timestamp DESC
) = 1

)

SELECT * FROM deduplicated