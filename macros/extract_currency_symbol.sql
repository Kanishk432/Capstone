{% macro extract_currency_symbol(column_name) %}

REGEXP_SUBSTR({{ column_name }}, '[^0-9,.\s]+')

{% endmacro %}

