{% snapshot silver_campaign_snapshot %}
{{ 
    config(
        target_database='CAPSTONE_DB',
        target_schema='SILVER',
        unique_key='campaign_id',
        strategy='timestamp',
        updated_at='load_timestamp'
    ) 
}}

SELECT *
FROM {{ ref('stg_campaigns') }}

{% endsnapshot %}