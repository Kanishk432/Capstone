{% macro create_external_table(table_name, folder_path) %}

    {% set sql %}
    CREATE OR REPLACE EXTERNAL TABLE BRONZE.{{ table_name }} (
        data VARIANT AS ($1),
        file_name STRING AS (METADATA$FILENAME),
        load_timestamp TIMESTAMP_LTZ AS (CURRENT_TIMESTAMP())
    )
    WITH LOCATION = @CAPSTONE_DB.BRONZE.CAPSTONE_STAGE/Capstone_Project_Data/{{ folder_path }}
    FILE_FORMAT = (TYPE = JSON)
    AUTO_REFRESH = FALSE;
    {% endset %}

    {% do run_query(sql) %}

{% endmacro %}