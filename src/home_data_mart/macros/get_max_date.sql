{% macro get_max_date(table_name, date_field) %}
    {% if execute %}
        {% set query %}
            select max({{ date_field }}) as max_date
            from {{ ref(table_name) }}
        {% endset %}
        
        {{ log("Query: " ~ query, info=True) }}
        
        {% set results = run_query(query) %}
        {% if results is none or results.rowcount == 0 %}
            {{ exceptions.raise_compiler_error("Query returned no rows or failed.") }}
        {% endif %}
        
        {% set max_date = results.columns[0].values()[0] %}
        {{ log("Max date: " ~ max_date, info=True) }}
        {{ return(max_date) }}
    {% else %}
        {{ return("1970-01-01") }}  {# Placeholder date for compilation #}
    {% endif %}
{% endmacro %}

