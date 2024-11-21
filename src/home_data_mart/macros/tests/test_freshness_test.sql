{% test freshness_test(model, field, error_threshold, datepart) %}
WITH max_timestamp AS (
    SELECT
        MAX({{ field }}) AS most_recent_timestamp
    FROM {{ model }}
),
failing_rows AS (
    SELECT *
    FROM max_timestamp
    WHERE most_recent_timestamp < CURRENT_DATE - INTERVAL '{{ error_threshold }}' {{ datepart }}
)
SELECT *
FROM failing_rows
{% endtest %}
