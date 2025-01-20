{% macro get_max_date(table_name, date_field, table_type='ref') %}
    {% if execute %}
        {% if table_type == 'ref' %}
            {% set table_ref = ref(table_name) %}
        {% elif table_type == 'source' %}
            {% set table_ref = source(table_name[0], table_name[1]) %}
        {% else %}
            {{ exceptions.raise_compiler_error("Invalid table_type. Use 'ref' or 'source'.") }}
        {% endif %}

        {% set query %}
            select max({{ date_field }}) as max_date
            from {{ table_ref }}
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