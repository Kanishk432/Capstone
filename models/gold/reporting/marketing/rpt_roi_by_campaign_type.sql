{{ config(materialized='view') }}

WITH campaign_metrics AS (

SELECT
    campaign_key,
    SUM(total_sales_influenced) AS campaign_revenue
FROM {{ ref('fact_marketing_performance') }}
GROUP BY campaign_key

),

roi_calculation AS (

SELECT
    cm.campaign_key,
    cm.campaign_revenue,
    mc.total_cost_USD,

    CASE
        WHEN mc.total_cost_USD > 0
        THEN ((cm.campaign_revenue - mc.total_cost_USD) / mc.total_cost_USD) * 100
        ELSE NULL
    END AS roi_metric

FROM campaign_metrics cm

JOIN {{ ref('dim_marketing_campaign') }} mc
    ON cm.campaign_key = mc.campaign_key

)

SELECT

    mc.campaign_type,

    SUM(mc.total_cost_USD) AS total_campaign_cost,

    SUM(rc.campaign_revenue) AS campaign_revenue,

    SUM(rc.campaign_revenue) - SUM(mc.total_cost_USD) AS net_profit,

    AVG(rc.roi_metric) AS roi

FROM roi_calculation rc

JOIN {{ ref('dim_marketing_campaign') }} mc
    ON rc.campaign_key = mc.campaign_key

GROUP BY
    mc.campaign_type

ORDER BY
    roi DESC