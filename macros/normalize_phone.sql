{% macro normalize_phone(column_name) %}

CASE
    WHEN {{ column_name }} IS NULL THEN NULL
    ELSE
        CASE
            -- if number starts with +
            WHEN LEFT(TRIM({{ column_name }}),1) = '+'
            THEN
                '+' ||
                REGEXP_REPLACE(
                    SUBSTR(TRIM({{ column_name }}),2),
                    '[^0-9A-Za-z]',
                    ''
                )

            -- otherwise remove everything except digits and letters
            ELSE
                REGEXP_REPLACE(
                    TRIM({{ column_name }}),
                    '[^0-9A-Za-z]',
                    ''
                )
        END
END

{% endmacro %}