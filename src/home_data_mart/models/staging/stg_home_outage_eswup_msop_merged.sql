with outage_raw_data as (
    select cx_advisory_ref, sdm_ticket
    , case when tt_number is not null then tt_number else sdt_number end as primary_sdm_ticket, work_order_id as secondary_sdm_ticket
    , case when tt_number is not null or sdt_number is not null then 'PRIMARY'
            when work_order_id is not null then 'SECONDARY'
            else 'UNKNOWN' end as network_segment
    , b.manifestation
    , COALESCE(b.actual_outage_duration, c.actual_mttr) as actual_outage_duration
    , coalesce(b.trouble_category, c.cause_of_outage) as cause_of_outage_1
    , coalesce(b.reason_for_outage__rfo_, c.subcause_1) as cause_of_outage_2
    , c.subcause2 as cause_of_outage_3
    --, b.Reason_for_Outage__RFO_, b.TROUBLE_CATEGORY
    from {{ ref('stg_home_outage_cxsurv_eswup_sdm_ticket_mapping') }} a
    --left join (select * from pldt_temp.home_msop_primary where PRIMARY_OR_SECONDARY = 'PRIMARY') b
    left join {{ ref('stg_home_msop_primary') }} b
    on b.tt_number = a.sdm_ticket
    or b.SDT_NUMBER = a.sdm_ticket
    left join {{ ref('stg_home_msop_secondary') }} c
    on a.sdm_ticket = c.work_order_id    
)
select cx_advisory_ref
, sdm_ticket
, network_segment
, case when network_segment = 'SECONDARY' and manifestation is null 
        then 'PHYSICAL' 
        else COALESCE(manifestation, 'UNKNOWN')
        end as manifestation
, actual_outage_duration
, cause_of_outage_1
, cause_of_outage_2
, cause_of_outage_3
from outage_raw_data
qualify row_number() over (
    partition by cx_advisory_ref 
    order by network_segment asc, manifestation desc) = 1