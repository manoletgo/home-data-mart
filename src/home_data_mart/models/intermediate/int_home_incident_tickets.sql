with incident_stg_data as (
    select account_number
    , complaint_description
    , prom_reported as incident_ticket_start_dt
    , prom_cleared as incident_ticket_end_dt
    , case when (prom_cleared - prom_reported) = 0 then 12.0 else (prom_cleared - prom_reported) * 24.0 end as incident_ticket_duration 
    , worg_mapping, last_mile_tagging
    , case when outage_tagging <> '' then '1' else outage_tagging end as outage_tagging
    , last_prom_pcat_name, prom_prsc_name
    from {{ source('pldt_base', 'home_closed_tickets') }}
    union all
    select a.*
    from
	(select account_number
	, compl_type as complaint_description
	, prom_reported as incident_ticket_start_dt
	, prom_cleared as incident_ticket_end_dt
	, case when (prom_cleared - prom_reported) = 0 then 12.0 else (prom_cleared - prom_reported) * 24.0 end as incident_ticket_duration
	, PROM_WORG_NAME
	, case when 'LAST MILE' in PROM_PCAT_NAME then '1' else '0' end as last_mile_tagging
	, case when 'OUTAGE' in PROM_PCAT_NAME then '1' else '0' end as outage_tagging
	, PROM_PCAT_NAME as last_prom_pcat_name
	, investigation1 || ' ; ' || investigation2 || ' ; ' || investigation3 || ' ; ' || investigation4 as prom_prsc_name 
    from {{ source('pldt_base','home_closed_tickets_new') }} 
    qualify row_number() over (partition by PROM_NUMBER order by account_number nulls last)=1) a
	--where REGEXP_SIMILAR(trim(ACCOUNT_NO), '^[0-9]+$') = 1
),
incident_ref_data as (
    select worg_mapping
    , last_mile_tagging
    , outage_tagging
    , last_prom_pcat_name
    , prom_prsc_name
    , incident_category
    from {{ ref('seed_incident_categories') }}
),
temp_incident_ref_data_fallouts as (
    select prom_prsc_name, incident_category 
	from
	(select prom_prsc_name, incident_category, count(*) as inst_cnt
	from incident_ref_data
	group by 1, 2) a
	qualify row_number() over (partition by prom_prsc_name order by inst_cnt)=1
)
select a.*
, case when lower(a.last_prom_pcat_name) like '%last mile%' then 1 else 0 end as is_last_mile
, case when lower(a.prom_prsc_name) like '%planned activity%' then 'Maintenance and Planned Activities'
        else coalesce(b.incident_category, c.incident_category) 
        end as incident_category
from incident_stg_data a
left join incident_ref_data b
on a.worg_mapping = b.worg_mapping
and a.last_mile_tagging = b.last_mile_tagging
and a.outage_tagging = b.outage_tagging
and a.last_prom_pcat_name = b.last_prom_pcat_name
and a.prom_prsc_name = b.prom_prsc_name
left join temp_incident_ref_data_fallouts c
on a.prom_prsc_name = c.prom_prsc_name
