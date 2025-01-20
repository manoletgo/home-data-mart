{% test test_column_length(model, field, error_threshold) %}
    WITH failing_rows AS (
        SELECT
            *
        FROM {{ model }}
        WHERE LENGTH({{ field }}) > {{ error_threshold }}
    )
    SELECT *
    FROM failing_rows
{% endtest %}