{{ config(materialized='table') }}

WITH src_product AS (

    SELECT *
    FROM {{ ref('silver_product_snapshot') }}
    WHERE dbt_valid_to IS NULL

),

transformed AS (

SELECT

    -- Surrogate Key
    {{ dbt_utils.generate_surrogate_key(['product_id','dbt_valid_from']) }} AS product_key,

    product_id,

    -- Normalize Product Name
    INITCAP(name) AS product_name,

    -- Category Hierarchy
    INITCAP(category) AS category,
    INITCAP(subcategory) AS subcategory,

    -- Brand & Attributes
    brand,
    color,
    size,

    -- Prices
    unit_price,
    cost_price,

    supplier_id,

    -- Profit Margin %
    ROUND(
        ((unit_price - cost_price) / NULLIF(unit_price,0)) * 100,
        2
    ) AS profit_margin_percentage,

    -- Product Description
    CONCAT(
        name, ' - ',
        short_description, ' - ',
        technical_specs
    ) AS product_full_description,

    -- Hierarchical Category
    CONCAT(
        category, ' > ',
        subcategory, ' > ',
        product_line
    ) AS category_hierarchy,

    -- Inventory flags
    stock_quantity,
    reorder_level,

    CASE
        WHEN stock_quantity < reorder_level
        THEN TRUE
        ELSE FALSE
    END AS low_stock_flag,

    -- SCD Tracking
    dbt_valid_from,
    dbt_valid_to

FROM src_product

)

SELECT *
FROM transformed