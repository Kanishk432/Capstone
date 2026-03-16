{% snapshot gold_customer_snapshot %}
{{ 
    config(
        target_database='CAPSTONE_DB',
        target_schema='GOLD',
        unique_key='customer_key',
        strategy='timestamp',
        updated_at='load_timestamp'
    ) 
}}

SELECT *
FROM {{ ref('dim_customers') }}

{% endsnapshot %}