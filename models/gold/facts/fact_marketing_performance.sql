{{ config(materialized='table') }}

WITH campaign_dim AS (

SELECT
    campaign_key,
    start_date,
    end_date,
    total_cost
FROM {{ ref('dim_marketing_campaign') }}
WHERE dbt_valid_to IS NULL

),

date_dim AS (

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
    fs.campaign_key,
    fs.customer_key,
    fs.date_key,
    fs.total_sales_amount
FROM {{ ref('fact_sales') }} fs

JOIN campaign_dim cd
    ON fs.campaign_key = cd.campaign_key

JOIN date_dim dd
    ON fs.date_key = dd.date_key

WHERE fs.campaign_key IS NOT NULL
AND dd.full_date BETWEEN cd.start_date AND cd.end_date

),

/*-------------------------------------------------------
Customer First Purchase (Across Entire History)
-------------------------------------------------------*/

customer_first_purchase AS (

SELECT
    customer_key,
    MIN(date_key) AS first_purchase_date
FROM {{ ref('fact_sales') }}
GROUP BY customer_key

),

/*-------------------------------------------------------
Customer Purchase Counts
-------------------------------------------------------*/

customer_purchase_counts AS (

SELECT
    customer_key,
    COUNT(*) AS purchase_count
FROM {{ ref('fact_sales') }}
GROUP BY customer_key

),

/*-------------------------------------------------------
Customer Flags
-------------------------------------------------------*/

customer_flags AS (

SELECT
    si.campaign_key,
    si.customer_key,
    si.date_key,
    si.total_sales_amount,

    /* First Purchase Flag */

    CASE
        WHEN si.date_key = fp.first_purchase_date
        THEN 1
        ELSE 0
    END AS first_purchase_flag,

    /* Repeat Purchase Flag */

    CASE
        WHEN pc.purchase_count > 1
        THEN 1
        ELSE 0
    END AS repeat_purchase_flag

FROM sales_influenced si

LEFT JOIN customer_first_purchase fp
    ON si.customer_key = fp.customer_key

LEFT JOIN customer_purchase_counts pc
    ON si.customer_key = pc.customer_key

),

/*-------------------------------------------------------
Campaign Revenue Aggregation
-------------------------------------------------------*/

campaign_revenue AS (

SELECT
    campaign_key,
    SUM(total_sales_amount) AS total_sales_influenced
FROM sales_influenced
GROUP BY campaign_key

),

/*-------------------------------------------------------
New Customers Acquired
-------------------------------------------------------*/

new_customers AS (

SELECT
    si.campaign_key,
    COUNT(DISTINCT si.customer_key) AS new_customers_acquired
FROM sales_influenced si

JOIN customer_first_purchase fp
    ON si.customer_key = fp.customer_key
    AND si.date_key = fp.first_purchase_date

GROUP BY si.campaign_key

),

/*-------------------------------------------------------
Repeat Purchase Rate
-------------------------------------------------------*/

repeat_purchase_rate AS (

SELECT
    campaign_key,

    COUNT(DISTINCT CASE WHEN repeat_purchase_flag = 1 THEN customer_key END) * 100.0
    /
    NULLIF(COUNT(DISTINCT CASE WHEN first_purchase_flag = 1 THEN customer_key END),0)
    AS repeat_purchase_rate

FROM customer_flags
GROUP BY campaign_key

),

/*-------------------------------------------------------
ROI Calculation
-------------------------------------------------------*/

roi_metrics AS (

SELECT
    cr.campaign_key,
    cr.total_sales_influenced,
    cd.total_cost,

    CASE
        WHEN cd.total_cost > 0
        THEN ((cr.total_sales_influenced - cd.total_cost) / cd.total_cost) * 100
        ELSE NULL
    END AS roi_metric

FROM campaign_revenue cr

JOIN campaign_dim cd
    ON cr.campaign_key = cd.campaign_key

)

SELECT

    {{ dbt_utils.generate_surrogate_key([
        'cf.campaign_key',
        'cf.date_key',
        'cf.customer_key'
    ]) }} AS marketing_performance_key,

    cf.campaign_key,
    cf.date_key,
    cf.customer_key,

    cf.total_sales_amount AS total_sales_influenced,

    /* First purchase indicator */

    cf.first_purchase_flag,

    /* Repeat purchase indicator */

    cf.repeat_purchase_flag,

    /* New customer indicator */

    CASE
        WHEN cf.first_purchase_flag = 1
        THEN 1
        ELSE 0
    END AS new_customer_flag,

    nc.new_customers_acquired,

    rpr.repeat_purchase_rate,

    rm.roi_metric

FROM customer_flags cf

LEFT JOIN new_customers nc
    ON cf.campaign_key = nc.campaign_key

LEFT JOIN repeat_purchase_rate rpr
    ON cf.campaign_key = rpr.campaign_key

LEFT JOIN roi_metrics rm
    ON cf.campaign_key = rm.campaign_key