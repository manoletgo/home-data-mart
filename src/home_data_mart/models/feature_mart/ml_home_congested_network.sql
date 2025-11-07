with input_data as (
    select icmsaccountnumber
    , service_id
    , trunc(start_dt, 'month') as report_mo
    , row_number() over (partition by icmsaccountnumber, service_id, trunc(start_dt, 'month') order by start_dt) as week_num
    , weakest_link
    , weakest_link_util
    , weakest_link_util_category
    from {{ source('pldt_temp', 'fsg_home_network_util_stats') }}
),
pivot_data as (
    select icmsaccountnumber
    , service_id
    , report_mo
    , sum(case when weakest_link_util_category = 'P0 >= 95% - < 100%' or weakest_link_util_category = 'P1 >= 90% - < 95%' then 1 else 0 end) as congested_network_num_weeks
    , 1.000*sum(case when weakest_link_util_category = 'P0 >= 95% - < 100%' or weakest_link_util_category = 'P1 >= 90% - < 95%' then 1 else 0 end)/count(*) as congested_network_pct
    from input_data
    group by 1, 2, 3
)
select icmsaccountnumber
, report_mo
, congested_network_num_weeks
, congested_network_pct
from pivot_data
qualify row_number() over (partition by icmsaccountnumber, report_mo order by congested_network_num_weeks desc)=1
