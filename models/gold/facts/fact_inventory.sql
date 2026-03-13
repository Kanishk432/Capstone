{{ config(
    materialized='table'
) }}

WITH product_data AS (

SELECT *
FROM {{ ref('stg_products') }}

),

order_data AS (

SELECT *
FROM {{ ref('stg_orders') }}

),

product_dim AS (

SELECT *
FROM {{ ref('dim_product') }}

),

store_dim AS (

SELECT *
FROM {{ ref('dim_store') }}

),

supplier_dim AS (

SELECT *
FROM {{ ref('dim_supplier') }}

),

date_dim AS (

SELECT *
FROM {{ ref('dim_date') }}

),

/* -------------------------------- */
/* Sold Quantity per Product Store Date */
/* -------------------------------- */

sales_agg AS (

SELECT

    product_id,
    store_id,
    CAST(order_date AS DATE) AS order_date,

    SUM(product_quantity) AS sold_quantity

FROM order_data

GROUP BY
product_id,
store_id,
CAST(order_date AS DATE)

),

/* -------------------------------- */
/* Inventory Base */
/* -------------------------------- */

inventory_base AS (

SELECT

    p.product_id,

    p.supplier_id,

    s.store_id,

    d.date_key,
    d.full_date,

    -- Beginning Inventory
    p.stock_quantity AS beginning_inventory,

    -- Purchased Quantity (simulated procurement)
    p.reorder_level AS purchased_quantity,

    COALESCE(sa.sold_quantity,0) AS sold_quantity,

    p.cost_price

FROM product_data p

CROSS JOIN store_dim s

LEFT JOIN sales_agg sa
    ON p.product_id = sa.product_id
    AND s.store_id = sa.store_id

LEFT JOIN date_dim d
    ON sa.order_date = d.full_date

),

/* -------------------------------- */
/* Join Dimension Keys */
/* -------------------------------- */

joined AS (

SELECT

    pd.product_key,
    sd.store_key,
    sp.supplier_key,
    ib.date_key,

    ib.beginning_inventory,
    ib.purchased_quantity,
    ib.sold_quantity,

    ib.cost_price

FROM inventory_base ib

LEFT JOIN product_dim pd
    ON ib.product_id = pd.product_id

LEFT JOIN store_dim sd
    ON ib.store_id = sd.store_id

LEFT JOIN supplier_dim sp
    ON ib.supplier_id = sp.supplier_id

),

/* -------------------------------- */
/* Final Calculations */
/* -------------------------------- */

final AS (

SELECT

    {{ dbt_utils.generate_surrogate_key([
        'product_key',
        'store_key',
        'supplier_key',
        'date_key'
    ]) }} AS inventory_key,

    product_key,
    date_key,
    store_key,
    supplier_key,

    beginning_inventory,

    purchased_quantity,

    sold_quantity,

    /* Ending Inventory */

    beginning_inventory
    + purchased_quantity
    - sold_quantity
    AS ending_inventory,

    /* Inventory Value */

    (beginning_inventory
    + purchased_quantity
    - sold_quantity)
    * cost_price
    AS inventory_value,

    /* Average Inventory */

    (
        (beginning_inventory +
        (beginning_inventory
        + purchased_quantity
        - sold_quantity))
        / 2
    ) AS average_inventory,

    /* Stock Turnover Ratio */

    CASE
        WHEN (
            (beginning_inventory +
            (beginning_inventory
            + purchased_quantity
            - sold_quantity))
            / 2
        ) > 0
        THEN
            sold_quantity /
            (
            (beginning_inventory +
            (beginning_inventory
            + purchased_quantity
            - sold_quantity))
            / 2
            )
        ELSE NULL
    END AS stock_turnover_ratio,

    /* Supplier Contribution % */

    CASE
        WHEN purchased_quantity > 0
        THEN (purchased_quantity / purchased_quantity) * 100
        ELSE 0
    END AS supplier_contribution_percentage

FROM joined

)

SELECT *
FROM final