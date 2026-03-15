{{ config(materialized='table') }}

WITH date_series AS (

SELECT
    DATEADD(day, seq4(), '2020-01-01') AS full_date
FROM TABLE(GENERATOR(ROWCOUNT => 4000))

),

date_attributes AS (

SELECT

    -- Surrogate Key
    TO_NUMBER(TO_CHAR(full_date,'YYYYMMDD')) AS date_key,

    full_date,

    -- Calendar Attributes
    YEAR(full_date) AS year,

    QUARTER(full_date) AS quarter,

    MONTH(full_date) AS month,

    WEEK(full_date) AS week,

    DAYOFWEEK(full_date) AS day_of_week_number,

    DAYNAME(full_date) AS day_of_week,

    DAY(full_date) AS day_of_month,

    -- Season
    CASE
        WHEN MONTH(full_date) IN (12,1,2) THEN 'Winter'
        WHEN MONTH(full_date) IN (3,4,5) THEN 'Spring'
        WHEN MONTH(full_date) IN (6,7,8) THEN 'Summer'
        ELSE 'Fall'
    END AS season,

    -- Holiday Flag (US)
    CASE

        WHEN TO_CHAR(full_date,'MM-DD') = '01-01' THEN TRUE
        WHEN TO_CHAR(full_date,'MM-DD') = '07-04' THEN TRUE
        WHEN TO_CHAR(full_date,'MM-DD') = '12-25' THEN TRUE
        WHEN TO_CHAR(full_date,'MM-DD') = '11-11' THEN TRUE

        -- Thanksgiving (4th Thursday November)
        WHEN MONTH(full_date) = 11
             AND DAYOFWEEK(full_date) = 4
             AND DAY(full_date) BETWEEN 22 AND 28
        THEN TRUE

        ELSE FALSE

    END AS holiday_flag

FROM date_series

)

SELECT *
FROM date_attributes