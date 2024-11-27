{% macro print_return_value() %}
    --{% set result = get_feature_window_days() %}
    {% set result = get_max_date('int_home_bill_invoice', 'statement_mo') %}
    {{ log('Return Value: ' ~ result, info=True ) }}
{% endmacro %}