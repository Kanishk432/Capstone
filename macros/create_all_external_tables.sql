{% macro create_all_external_tables() %}
 
{{ create_external_table('orders_ext','orders_data') }}
 
{{ create_external_table('customer_ext','customer_data') }}
 
{{ create_external_table('product_ext','product_data') }}
 
{{ create_external_table('employee_ext','employee_data') }}
 
{{ create_external_table('campaign_ext','campaign_data') }}
 
{{ create_external_table('store_ext','store_data') }}
 
{{ create_external_table('supplier_ext','supplier_data') }}
 
{% endmacro %}