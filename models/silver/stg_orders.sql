{{ config(
    materialized='incremental',
    unique_key='order_item_id'
) }}

WITH source AS (

    {{ flatten_json(source('bronze','orders_ext'), 'orders_data') }}

    {% if is_incremental() %}

    WHERE load_timestamp >
        (SELECT COALESCE(MAX(load_timestamp),'1900-01-01') FROM {{ this }})

    {% endif %}

),

parsed AS (

SELECT
    record:order_id::STRING || '_' || item.value:product_id::STRING AS order_item_id,
    record:order_id::STRING AS order_id,
    item.value:product_id::STRING AS product_id,
    record:customer_id::STRING AS customer_id,
    record:store_id::STRING AS store_id,
    record:employee_id::STRING AS employee_id,
    record:campaign_id::STRING AS campaign_id,

    {{ standardize_text('record:order_status::STRING') }} AS order_status,
    {{ standardize_text('record:payment_method::STRING') }} AS payment_method,
    {{ standardize_text('record:shipping_method::STRING') }} AS shipping_method,
    TRIM(record:shipping_address.street::STRING) AS shipping_street,
    {{ standardize_text('record:shipping_address.city::STRING') }} AS shipping_city,
    TRIM(record:shipping_address.state::STRING) AS shipping_state,
    TRIM(record:shipping_address.zip_code::STRING) AS shipping_zip_code,
    TRIM(record:billing_address.street::STRING) AS billing_street,
    {{ standardize_text('record:billing_address.city::STRING') }} AS billing_city,
    TRIM(record:billing_address.state::STRING) AS billing_state,
    TRIM(record:billing_address.zip_code::STRING) AS billing_zip_code,
    {{ standardize_text('record:order_source::STRING') }} AS order_source,

    TRY_TO_NUMBER(item.value:quantity::STRING, 38, 0) AS product_quantity,

    TRY_TO_NUMBER(item.value:unit_price::STRING, 12, 2) AS product_unit_price,
    TRY_TO_NUMBER(item.value:cost_price::STRING, 12, 2) AS product_cost_price,
    TRY_TO_NUMBER(item.value:discount_amount::STRING, 12, 2) AS product_discount_amount,
    TRY_TO_NUMBER(record:total_amount::STRING, 12, 2) AS total_amount,
    TRY_TO_NUMBER(record:discount_amount::STRING, 12, 2) AS order_discount_amount,
    TRY_TO_NUMBER(record:shipping_cost::STRING, 12, 2) AS shipping_cost,
    TRY_TO_NUMBER(record:tax_amount::STRING, 12, 2) AS tax_amount,

    TRY_TO_TIMESTAMP(record:order_date::STRING) AS order_date,
    TRY_TO_TIMESTAMP(record:shipping_date::STRING) AS shipping_date,
    TRY_TO_TIMESTAMP(record:delivery_date::STRING) AS delivery_date,
    TRY_TO_TIMESTAMP(record:estimated_delivery_date::STRING) AS estimated_delivery_date,
    TRY_TO_TIMESTAMP(record:created_at::STRING) AS created_at,

    file_name,
    load_timestamp

FROM source,
LATERAL FLATTEN(input => record:order_items) AS item

),

deduplicated AS (

SELECT *
FROM parsed
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY order_item_id
    ORDER BY load_timestamp DESC
) = 1

)

SELECT * FROM deduplicated