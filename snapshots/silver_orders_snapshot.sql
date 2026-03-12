{% snapshot silver_orders_snapshot %}
{{ 
    config(
        target_database='CAPSTONE_DB',
        target_schema='SILVER',
        unique_key='order_item_id',
        strategy='timestamp',
        updated_at='load_timestamp'
    ) 
}}

SELECT *
FROM {{ ref('stg_orders') }}

{% endsnapshot %}