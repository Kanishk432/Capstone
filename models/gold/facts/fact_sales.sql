{{ config(
    materialized='table'
) }}

WITH order_data AS (

SELECT *
FROM {{ ref('stg_orders') }}

),

customer_dim AS (

SELECT *
FROM {{ ref('dim_customers') }}

),

product_dim AS (

SELECT *
FROM {{ ref('dim_product') }}

),

store_dim AS (

SELECT *
FROM {{ ref('dim_store') }}

),

employee_dim AS (

SELECT *
FROM {{ ref('dim_employee') }}

),

campaign_dim AS (

SELECT *
FROM {{ ref('dim_marketing_campaign') }}

),

date_dim AS (

SELECT *
FROM {{ ref('dim_date') }}

),

joined AS (

SELECT

    -- Order Information
    o.order_id,

    -- Dimension Keys
    c.customer_key,
    p.product_key,
    s.store_key,
    d.date_key,
    e.employee_key,
    m.campaign_key,

    -- Measures
    o.product_quantity AS quantity_sold,

    o.product_unit_price AS unit_price,

    o.product_discount_amount AS discount_amount,

    o.shipping_cost,

    p.cost_price,

    -- Region from Store Dimension
    s.region,

    -- Sales Channel Derived
    CASE
        WHEN LOWER(o.order_source) LIKE '%mobile%' 
        OR LOWER(o.order_source) LIKE '%website%' 
        THEN 'Online'
        ELSE 'In-Store'
    END AS sales_channel,

    -- Customer Segment
    c.segment AS customer_segment

FROM order_data o

LEFT JOIN customer_dim c
    ON o.customer_id = c.customer_id

LEFT JOIN product_dim p
    ON o.product_id = p.product_id

LEFT JOIN store_dim s
    ON o.store_id = s.store_id

LEFT JOIN employee_dim e
    ON o.employee_id = e.employee_id

LEFT JOIN campaign_dim m
    ON o.campaign_id = m.campaign_id

LEFT JOIN date_dim d
    ON CAST(o.order_date AS DATE) = d.full_date

),

final AS (

SELECT

    -- Surrogate Key
    {{ dbt_utils.generate_surrogate_key(['order_id','product_key']) }} AS sales_key,

    order_id,

    customer_key,
    product_key,
    store_key,
    date_key,
    employee_key,
    campaign_key,

    quantity_sold,

    unit_price,

    -- Total Sales Amount
    quantity_sold * unit_price AS total_sales_amount,

    -- Cost Amount
    quantity_sold * cost_price AS cost_amount,

    discount_amount,

    shipping_cost,

    -- Profit Calculation
    (
        (quantity_sold * unit_price)
        - (quantity_sold * cost_price)
        - discount_amount
        - shipping_cost
    ) AS profit_amount,

    region,

    sales_channel,

    customer_segment AS customer_segment_impact

FROM joined

)

SELECT *
FROM final