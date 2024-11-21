{% macro get_feature_window_days() %}
    {%- set dbt_feature_window_days = get_feature_window_days_var()-%}
    {%- if dbt_feature_window_days -%}
        {{ dbt_feature_window_days }}
    {%- else -%}
        30
    {%- endif -%}
{% endmacro %}

{%- macro get_feature_window_days_var() -%}
{{ env_var('DBT_ENV_FEATURE_WINDOW_DAYS') }}
{%- endmacro -%}