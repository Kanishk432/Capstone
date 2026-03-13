{{ config(materialized='table') }}

WITH campaign_src AS (

    SELECT *
    FROM {{ ref('silver_campaign_snapshot') }}
    WHERE dbt_valid_to IS NULL

),

transformed AS (

SELECT

    -- Surrogate Key
    {{ dbt_utils.generate_surrogate_key(['campaign_id','dbt_valid_from']) }} AS campaign_key,

    campaign_id,

    campaign_name,

    campaign_type,

    channel,

    -- Audience Segmentation
    CASE
        WHEN target_audience ILIKE 'Students%' THEN 'Students / Youth'
        WHEN target_audience ILIKE 'Professionals%' THEN 'Working Professionals'
        WHEN target_audience ILIKE 'Families%' THEN 'Family Segment'
        WHEN target_audience ILIKE 'Seniors%' THEN 'Senior Citizens'
        ELSE 'General Audience'
    END AS target_audience_segment,

    budget,

    total_cost,

    total_revenue,

    -- ROI Validation
    CASE
        WHEN total_cost > 0
        THEN (total_revenue - total_cost) / total_cost
        ELSE NULL
    END AS roi,

    roi_calculation AS roi_reported,

    -- Campaign Duration
    DATEDIFF(day, start_date, end_date) AS campaign_duration_days,

    start_date,
    end_date,

    dbt_valid_from,
    dbt_valid_to

FROM campaign_src

)

SELECT *
FROM transformed