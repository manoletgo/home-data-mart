with outage_account_map_data as (
    select cast(account_no as bigint) as account_no
    , advisory_no2 
    , txn_dt 
    from {{ source('pldt_base','rce_home_outage_cxsurv_eswup') }}
    where txn_dt is not null
    union all
    select account_no
    , cast(advisory_no2 as varchar(50)) as advisory_no2
    , txn_dt
    from {{ ref('stg_home_outage_affected_cep') }}
),
outage_stg_data as (
    select cx_advisory_ref, district, cx_zone, services_affected
    , type_of_outage, network_segment, manifestation
    , total_outage_hours
    , outage_category
    , downtime_category
    , actual_downtime
    from {{ ref('int_home_outage') }}
),
outage_median_ref as (
    select median(total_outage_hours) as impute_outage_hours
    from {{ ref('int_home_outage') }}
)
select account_no, advisory_no2, txn_dt, actual_downtime
, coalesce(district, 'UNK') as district
, coalesce(cx_zone, 'UNK') as cx_zone
, coalesce(services_affected, 'UNK') as services_affected
, coalesce(type_of_outage, 'UNK') as type_of_outage
, coalesce(network_segment, 'UNK') as network_segment
, coalesce(manifestation, 'UNK') as manifestation
, case when total_outage_hours < 0 then 8.6 --impute negative outage hours using median of non-negeative hours
    when total_outage_hours > 400 then 400 --140 then 140 --cap outage hours to 140 (used min value of last decile) - a few of the outage hours are absurdly high
    when total_outage_hours is null then (select impute_outage_hours from outage_median_ref)
    else total_outage_hours end as total_outage_hours  
, outage_category
, downtime_category
from outage_account_map_data a
left join outage_stg_data b
on a.advisory_no2 = b.cx_advisory_ref
where type_of_outage <> 'PLANNED' -- removing planned outages for debugging purposes (no signals getting from QOS)