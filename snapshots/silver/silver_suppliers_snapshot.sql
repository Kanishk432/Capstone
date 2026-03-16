{% snapshot silver_suppliers_snapshot %}
{{ 
    config(
        target_database='CAPSTONE_DB',
        target_schema='SILVER',
        unique_key='supplier_id',
        strategy='timestamp',
        updated_at='load_timestamp'
    ) 
}}

SELECT *
FROM {{ ref('stg_suppliers') }}

{% endsnapshot %}