{% macro get_feature_window_months() %}
    {%- set dbt_feature_window_months = get_feature_window_months_var()-%}
    {%- if dbt_feature_window_months -%}
        {{ dbt_feature_window_months }}
    {%- else -%}
        3
    {%- endif -%}
{% endmacro %}

{%- macro get_feature_window_months_var() -%}
{{ env_var('DBT_ENV_FEATURE_WINDOW_MONTHS') }}
{%- endmacro -%}