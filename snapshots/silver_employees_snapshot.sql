{% snapshot silver_employees_snapshot %}
{{ 
    config(
        target_database='CAPSTONE_DB',
        target_schema='SILVER',
        unique_key='employee_id',
        strategy='timestamp',
        updated_at='load_timestamp'
    ) 
}}

SELECT *
FROM {{ ref('stg_employees') }}

{% endsnapshot %}