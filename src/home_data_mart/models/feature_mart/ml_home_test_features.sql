with one_month_full_base_data as (
    select * 
    from {{ ref('ml_home_all_features') }}
    where statement_mo = DATE '2024-05-01'
)
select * from one_month_full_base_data

