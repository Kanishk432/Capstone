{% macro flatten_json(source_table, json_key) %}

SELECT
    f.value AS record,
    file_name,
    load_timestamp
FROM {{ source_table }},
LATERAL FLATTEN(input => data:{{ json_key }}) f

{% endmacro %}