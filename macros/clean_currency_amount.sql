{% macro clean_currency_amount(column_name) %}

TRY_TO_NUMBER(
    REGEXP_REPLACE({{ column_name }}, '[^0-9.]', ''),
    12,
    2
)

{% endmacro %}