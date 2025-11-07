with billed_rev_stg_data as (
    select *
    from {{ source('pldt_base','home_billed_rev') }}
    where trunc(statement_date, 'month') >= date '2023-07-01'
)
select a.accountnumber
, trunc(a.statement_date, 'month') as statement_mo
, acct_tenure_days
, wired_data_plan
, case when b.accountnumber is null then 1 else 0 end as voice_plan
, c.service_status
, REGEXP_SUBSTR(wired_data_plan, '[0-9]+') as msf_plan
, d.billed_charges
, row_number() over (
    partition by a.accountnumber, trunc(a.statement_date, 'month')
    order by case when wired_data_plan = '' then null else wired_data_plan end asc nulls last
) as rn
from ( 
    select accountnumber
    , statement_date
    , acct_tenure_days
    , service_status
    , case when wired_data_plan = '' and 
            (REGEXP_SUBSTR(package_usagetype, ' [0-9]{3,4}') is not null or lower(package_usagetype) like '%beyond fiber plan%') and 
            not lower(package_usagetype) like '% of %'
        then package_usagetype else wired_data_plan end as wired_data_plan  
    from billed_rev_stg_data
) a -- population data
left join (
    select distinct accountnumber
    , statement_date
    from billed_rev_stg_data
    where lower(component_jurisdiction) like '%data%'
    or lower(package_usagetype) like '%data%'
) b -- data vs voice only
on a.accountnumber = b.accountnumber
and a.statement_date = b.statement_date
left join (
    select distinct accountnumber
    , statement_date
    , service_status
    from billed_rev_stg_data
    where service_status <> ''
) c -- service status
on a.accountnumber = c.accountnumber
and a.statement_date = c.statement_date
left join (
    select accountnumber
    , statement_date
    , sum(mrc) * 1.12 as billed_charges
    from billed_rev_stg_data
    group by 1, 2
) d -- billed charges
on a.accountnumber = d.accountnumber
and a.statement_date = d.statement_date
--where trunc(statement_date, 'month') = '2023-02-01'
qualify rn=1