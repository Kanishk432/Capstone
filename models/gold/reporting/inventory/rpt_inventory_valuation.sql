{{ config(materialized='view') }}

SELECT

    p.product_name,
    s.store_name,

    SUM(fi.inventory_value) AS total_inventory_value

FROM {{ ref('fact_inventory') }} fi

JOIN {{ ref('dim_product') }} p
ON fi.product_key = p.product_key

JOIN {{ ref('dim_store') }} s
ON fi.store_key = s.store_key

GROUP BY
    p.product_name,
    s.store_name

ORDER BY
    total_inventory_value DESC