{% macro get_feature_end_month() %}
    {%- set dbt_feature_end = get_feature_end_mo_var()-%}
    {%- if dbt_feature_end -%}
        DATE '{{ dbt_feature_end }}'
    {%- else -%}
        CURRENT_DATE
    {%- endif -%}
{% endmacro %}

{%- macro get_feature_end_mo_var() -%}
{{ env_var('DBT_ENV_FEATURE_END_MO') }}
{%- endmacro -%}