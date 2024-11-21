with billed_rev_stg_data as (
    select *
    from {{ source('pldt_base','home_billed_rev') }}
    where lower(component_jurisdiction) like '%monthly service fee%'
    or lower(component_jurisdiction) like '%plan%'
    or lower(component_jurisdiction) like '%device%'
    or lower(component_jurisdiction) like '%bundle%'
    or lower(component_jurisdiction) like '%unit%'
),
data_out as (
    select accountnumber, statement_date, wired_data_plan
    , round(sum(mrc) * 1.12,0) as msf
    from billed_rev_stg_data
    group by 1, 2, 3
),
data_out_2 as (
    select accountnumber, wired_data_plan, msf
    , row_number() over (
        partition by accountnumber, wired_data_plan
        order by instance_cnt desc
    ) as rn
    from
    (select accountnumber, wired_data_plan, msf
    , count(*) as instance_cnt
    from data_out
    group by 1, 2, 3) a
    qualify rn = 1
),
data_out_3 AS (
    SELECT wired_data_plan, msf_plan, msf, sub_count
    , row_number() OVER (
        PARTITION BY wired_data_plan
        ORDER BY sub_count desc
    ) AS rn
    FROM (
        select wired_data_plan
        , REGEXP_SUBSTR(wired_data_plan, '[0-9]+') as msf_plan
        , msf, count(distinct accountnumber) as sub_count
        from data_out_2
        group by 1, 2, 3
    ) a
    qualify rn = 1
)
select *
from data_out_3
