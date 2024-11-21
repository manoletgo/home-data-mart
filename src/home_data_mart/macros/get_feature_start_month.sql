{% macro get_feature_start_month() %}
    {%- set dbt_feature_start = get_feature_start_mo_var()-%}
    {%- if dbt_feature_start -%}
        DATE '{{ dbt_feature_start }}'
    {%- else -%}
        CURRENT_DATE
    {%- endif -%}
{% endmacro %}

{%- macro get_feature_start_mo_var() -%}
{{ env_var('DBT_ENV_FEATURE_START_MO') }}
{%- endmacro -%}