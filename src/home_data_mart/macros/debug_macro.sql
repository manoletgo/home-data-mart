{% macro print_return_value() %}
    {% set result = get_feature_window_days() %}
    {{ log('Return Value: ' ~ result, info=True ) }}
{% endmacro %}