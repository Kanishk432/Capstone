{{ config(materialized='view') }}

SELECT

    p.product_name,
    s.store_name,

    SUM(fi.sold_quantity) /
    NULLIF(AVG((fi.beginning_inventory + fi.ending_inventory)/2),0)
    AS stock_turnover_ratio

FROM {{ ref('fact_inventory') }} fi

JOIN {{ ref('dim_product') }} p
ON fi.product_key = p.product_key

JOIN {{ ref('dim_store') }} s
ON fi.store_key = s.store_key

GROUP BY
    p.product_name,
    s.store_name

ORDER BY
    stock_turnover_ratio DESC