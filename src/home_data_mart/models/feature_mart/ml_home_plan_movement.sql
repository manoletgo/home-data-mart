with ml_subs_framework as (
    select external_id, statement_mo
    from {{ ref('ml_home_subs_framework') }}
),
plan_movement_stg_data as (
    select *
    from {{ ref('hdm_acct_plan_movement_fact') }}
    where movement <> 'constant'
),
output_data as (
    select a.external_id
    , a.statement_mo
    , b.statement_mo as b_statement_mo
    , MONTHS_BETWEEN(a.statement_mo, b.statement_mo) as months_since_last_movement
    , b.movement
    , b.movement_msf
    from ml_subs_framework a
    left join plan_movement_stg_data b
    on a.external_id = b.accountnumber
    and a.statement_mo >= b.statement_mo
    --where movement is not null
    qualify row_number() over (partition by a.external_id, a.statement_mo order by b.statement_mo desc) = 1
)
select external_id
, statement_mo
, coalesce(months_since_last_movement, 99) as months_since_last_movement
, coalesce(movement_msf, 0) as movement_msf
from output_data