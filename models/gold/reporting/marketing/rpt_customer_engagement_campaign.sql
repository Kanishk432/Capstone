{{ config(materialized='view') }}

SELECT

    mc.campaign_id,
    mc.campaign_name,

    COUNT(DISTINCT fmp.customer_key) AS engaged_customers,

    COUNT(DISTINCT CASE
                WHEN fmp.new_customer_flag = 1
                THEN fmp.customer_key
            END) AS new_customers

FROM {{ ref('fact_marketing_performance') }} fmp

JOIN {{ ref('dim_marketing_campaign') }} mc
ON fmp.campaign_key = mc.campaign_key

GROUP BY
    mc.campaign_id,
    mc.campaign_name

ORDER BY
    engaged_customers DESC