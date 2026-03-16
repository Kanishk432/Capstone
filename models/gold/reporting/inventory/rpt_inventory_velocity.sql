{{ config(materialized='view') }}

SELECT

    p.product_name,

    SUM(fi.sold_quantity) AS total_sold,

    CASE
        WHEN SUM(fi.sold_quantity) > 1000 THEN 'Fast Moving'
        WHEN SUM(fi.sold_quantity) BETWEEN 300 AND 1000 THEN 'Medium Moving'
        ELSE 'Slow Moving'
    END AS inventory_velocity

FROM {{ ref('fact_inventory') }} fi

JOIN {{ ref('dim_product') }} p
ON fi.product_key = p.product_key

GROUP BY
    p.product_name

ORDER BY
    total_sold DESC