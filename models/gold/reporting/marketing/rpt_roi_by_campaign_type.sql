{{ config(materialized='view') }}

WITH campaign_metrics AS (

SELECT

    campaign_key,
    SUM(total_sales_influenced) AS campaign_revenue,
    MAX(roi_metric) AS roi_metric

FROM {{ ref('fact_marketing_performance') }}

GROUP BY campaign_key

)

SELECT

    mc.campaign_type,

    SUM(mc.total_cost) AS total_campaign_cost,

    SUM(cm.campaign_revenue) AS campaign_revenue,

    SUM(cm.campaign_revenue) - SUM(mc.total_cost) AS net_profit,

    AVG(cm.roi_metric) AS avg_roi

FROM campaign_metrics cm

JOIN {{ ref('dim_marketing_campaign') }} mc
ON cm.campaign_key = mc.campaign_key

WHERE mc.dbt_valid_to IS NULL

GROUP BY
    mc.campaign_type