{% macro get_filtered_columns(table_name, exclude_columns) %}
    {% set columns = adapter.get_columns_in_relation(ref(table_name)) %}

    {% set filtered_columns = [] %}
    {% for column in columns %}
        {% if column.name not in exclude_columns %}
            {% do filtered_columns.append(column.name) %}
        {% endif %}
    {% endfor %}

    {{ filtered_columns | join(', ') }}
{% endmacro %}
