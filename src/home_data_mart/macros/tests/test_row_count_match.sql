{% test row_count_match(model, compare_model) %}

    with row_counts as (
        select 
            (select count(*) from {{ model }}) as model_row_count,
            (select count(*) from {{ ref(compare_model) }}) as compare_model_row_count
    )
    select *
    from row_counts
    where abs(model_row_count - compare_model_row_count) / compare_model_row_count > 0.00001
{% endtest %}
