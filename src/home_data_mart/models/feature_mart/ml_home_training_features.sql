with positive_data as (
    select * 
    from {{ ref('ml_home_all_features') }}
    where is_churned_after_4mo = 1
    --and is_churned_after_4mo = 0 
    and is_churned_after_3mo = 0 
    and is_churned_after_1mo = 0 
    and is_churned_after_2mo = 0
    and statement_mo <= DATE '2025-05-01'
    and statement_mo > DATE '2024-05-01'
    and months_between(disconnect_mo, statement_mo) between 3 and 6
    --sample 1500000
),
negative_data as (
    select * from
    (select {{ get_filtered_columns('ml_home_all_features', ['']) }}
    from (
        select a.*
        , random(1, 10000) as rn
        from pldt_temp.ml_home_all_features a
        where is_churned_after_4mo = 0
        --and is_churned_after_4mo = 0 
        and is_churned_after_3mo = 0 
        and is_churned_after_1mo = 0 
        and is_churned_after_2mo = 0
        and statement_mo <= DATE '2025-05-01'
        and statement_mo > DATE '2024-05-01'
        and (months_between(disconnect_mo, statement_mo) > 6 or disconnect_mo is null)
    ) a
	qualify row_number() over (partition by external_id order by rn) = 1) a
    sample 1500000
)
select * from positive_data
union all
select * from negative_data

