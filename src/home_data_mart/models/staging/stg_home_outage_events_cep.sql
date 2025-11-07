with parent_tickets as (
    select cast(substring(uniq_id from 1 for position('_' in uniq_id) - 1) as bigint) as ptn
    , fault_creation, count(*) as subs_count 
    from {{ source('pldt_base','home_outage_cxsurv_eswup_cares_portal') }} 
    group by 1, 2
),
staging_data as (
    select a.*, b.*
    from parent_tickets a
    left join (
        select * from {{ source('pldt_base','home_closed_tickets_new') }}
        where prom_pcat_name like '%network%'
    ) b
    on a.ptn = b.parent_ticket_number
), 
report_data as (
    select cast(ptn as varchar(100)) as cx_advisory_ref
    , cast(null as varchar(100)) as district	
    , cast(null as varchar(100)) as cx_zone	
    , compl_type as services_affected	
    , 'UNPLANNED' type_of_outage	
    , prom_pcat_name as network_segment	
    , cast(null as varchar(100)) as manifestation	
    , fault_creation as actual_downtime	
    , cast(prom_cleared as timestamp) as r_actual_restore_datetime	
    , case when prom_cleared = fault_creation 
            then 12 
            else (cast(prom_cleared as date) - cast(fault_creation as date)) * 24 
            end as eswup_outage_duration	
    , cast(case when prom_cleared = fault_creation 
            then 12 
            else (cast(prom_cleared as date) - cast(fault_creation as date)) * 24 
            end as varchar(50)) as msop_outage_duration	
    , case when prom_cleared = fault_creation 
            then 12 
            else (cast(prom_cleared as date) - cast(fault_creation as date)) * 24 
            end as total_outage_hours	
    , investigation1 as cause_of_outage_1	
    , investigation2 as cause_of_outage_2	
    , investigation3 as cause_of_outage_3	
    , cast(null as varchar(100)) as downtime_category	
    , cast(subs_count as varchar(10)) as no_of_subs_affected	
    , cast(null as varchar(500)) as reason_for_outage	
    , cast(null as varchar(100)) as outage_category
    , count(*) over (partition by ptn) as ticket_cnt
    from staging_data
    qualify row_number() over (partition by ptn order by prom_cleared asc nulls last)=1
),
median_total_outage_hours as (
    select median(total_outage_hours) as median_total_outage_hours
    from report_data
)
select cx_advisory_ref
    , district	
    , cx_zone	
    , services_affected	
    , type_of_outage	
    , network_segment	
    , manifestation	
    , actual_downtime	
    , r_actual_restore_datetime	
    , eswup_outage_duration	
    , msop_outage_duration	
    , coalesce(total_outage_hours, median_total_outage_hours) as total_outage_hours 
    , cause_of_outage_1	
    , cause_of_outage_2	
    , cause_of_outage_3	
    , downtime_category	
    , no_of_subs_affected	
    , reason_for_outage	
    , outage_category
from report_data a
left join median_total_outage_hours b
on 1=1