{{ config(materialized='view') }}

WITH campaign_sales AS (

SELECT
    campaign_key,
    SUM(total_sales_influenced) AS total_sales_influenced
FROM {{ ref('fact_marketing_performance') }}
GROUP BY campaign_key

)

SELECT

    mc.campaign_id,
    mc.campaign_name,

    cs.total_sales_influenced

FROM campaign_sales cs

JOIN {{ ref('dim_marketing_campaign') }} mc
ON cs.campaign_key = mc.campaign_key

ORDER BY 
    cs.total_sales_influenced DESC