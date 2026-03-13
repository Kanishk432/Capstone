{{ config(materialized='table') }}

WITH sales_base AS (

SELECT
    fs.campaign_key,
    fs.customer_key,
    fs.date_key,
    fs.total_sales_amount
FROM {{ ref('fact_sales') }} fs
WHERE fs.campaign_key IS NOT NULL

),

campaign_dates AS (

SELECT
    mc.campaign_key,
    mc.start_date,
    mc.end_date
FROM {{ ref('dim_marketing_campaign') }} mc
WHERE mc.dbt_valid_to IS NULL

),

date_dimension AS (

SELECT
    date_key,
    full_date
FROM {{ ref('dim_date') }}

),

/*-------------------------------------------------------
Sales Influenced by Campaign
-------------------------------------------------------*/

sales_influenced AS (

SELECT
    sb.campaign_key,
    sb.date_key,
    SUM(sb.total_sales_amount) AS total_sales_influenced

FROM sales_base sb

JOIN campaign_dates cd
    ON sb.campaign_key = cd.campaign_key

JOIN date_dimension dd
    ON sb.date_key = dd.date_key

WHERE dd.full_date BETWEEN cd.start_date AND cd.end_date

GROUP BY
    sb.campaign_key,
    sb.date_key

),

/*-------------------------------------------------------
First Purchase Date for Each Customer
-------------------------------------------------------*/

customer_first_purchase AS (

SELECT
    customer_key,
    MIN(date_key) AS first_purchase_date

FROM {{ ref('fact_sales') }}

GROUP BY customer_key

),

/*-------------------------------------------------------
New Customers Acquired
-------------------------------------------------------*/

new_customers AS (

SELECT
    sb.campaign_key,
    sb.date_key,
    COUNT(DISTINCT sb.customer_key) AS new_customers_acquired

FROM sales_base sb

JOIN customer_first_purchase fp
    ON sb.customer_key = fp.customer_key
    AND sb.date_key = fp.first_purchase_date

JOIN campaign_dates cd
    ON sb.campaign_key = cd.campaign_key

JOIN date_dimension dd
    ON sb.date_key = dd.date_key

WHERE dd.full_date BETWEEN cd.start_date AND cd.end_date

GROUP BY
    sb.campaign_key,
    sb.date_key

),

/*-------------------------------------------------------
Repeat Purchase Customers
-------------------------------------------------------*/

repeat_customers AS (

SELECT
    customer_key,
    COUNT(*) AS purchase_count
FROM {{ ref('fact_sales') }}
GROUP BY customer_key
HAVING COUNT(*) > 1

),

repeat_purchase_metrics AS (

SELECT
    sb.campaign_key,
    sb.date_key,

    COUNT(DISTINCT CASE WHEN rc.customer_key IS NOT NULL
         THEN sb.customer_key END) AS repeat_customers,

    COUNT(DISTINCT sb.customer_key) AS total_customers

FROM sales_base sb

LEFT JOIN repeat_customers rc
    ON sb.customer_key = rc.customer_key

JOIN campaign_dates cd
    ON sb.campaign_key = cd.campaign_key

JOIN date_dimension dd
    ON sb.date_key = dd.date_key

WHERE dd.full_date BETWEEN cd.start_date AND cd.end_date

GROUP BY
    sb.campaign_key,
    sb.date_key

),

/*-------------------------------------------------------
Combine Metrics
-------------------------------------------------------*/

combined_metrics AS (

SELECT

    si.campaign_key,
    si.date_key,

    si.total_sales_influenced,

    COALESCE(nc.new_customers_acquired,0) AS new_customers_acquired,

    CASE
        WHEN rpm.total_customers > 0
        THEN (rpm.repeat_customers * 100.0) / rpm.total_customers
        ELSE NULL
    END AS repeat_purchase_rate

FROM sales_influenced si

LEFT JOIN new_customers nc
    ON si.campaign_key = nc.campaign_key
    AND si.date_key = nc.date_key

LEFT JOIN repeat_purchase_metrics rpm
    ON si.campaign_key = rpm.campaign_key
    AND si.date_key = rpm.date_key

),

/*-------------------------------------------------------
Add ROI Calculation
-------------------------------------------------------*/

final_metrics AS (

SELECT

    cm.campaign_key,
    cm.date_key,

    cm.total_sales_influenced,
    cm.new_customers_acquired,
    cm.repeat_purchase_rate,

    mc.total_cost,

    CASE
        WHEN mc.total_cost > 0
        THEN ((cm.total_sales_influenced - mc.total_cost) / mc.total_cost) * 100
        ELSE NULL
    END AS roi_metric

FROM combined_metrics cm

JOIN {{ ref('dim_marketing_campaign') }} mc
    ON cm.campaign_key = mc.campaign_key
    AND mc.dbt_valid_to IS NULL

)

SELECT *
FROM final_metrics