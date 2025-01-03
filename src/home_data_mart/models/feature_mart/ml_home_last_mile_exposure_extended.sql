{% set incident_types = ['Modem/ONU/Equipment Configuration Issues'
		,'Customer-Related Issues'
		,'Software or Reconfiguration Issues'
		,'Operational Errors and Miscellaneous'
		,'Fiber and Cabling Issues'
		,'Self-Resolved or No Trouble Found'
		,'Technical/Equipment Failures'
        ,'Signal and Power Failures']
%}

with incident_tickets_stg_data as (
    select *
    from {{ ref('int_home_incident_tickets') }}
    where is_last_mile = 1
)
select external_id, statement_mo
{% for inc_typ in incident_types %}
{% set col_name = inc_typ.lower()|replace(' ', '_')|replace('-', '_')|replace('/', '_') %}
, SUM(case 
    when incident_category = '{{ inc_typ }}' 
    then incident_ticket_duration else 0 end) as tkt_lm_{{ col_name }}_hrs_ext
{% endfor %}
, coalesce(sum(case when incident_category is null 
            or incident_category in ('Maintenance and Planned Activities', 'Unplanned Outage Incident')
        then incident_ticket_duration else 0 end), 0) as tkt_lm_unknown_issues_hrs_ext
, coalesce(sum(incident_ticket_duration), 0) as tkt_lm_duration_ext
, coalesce(count(incident_ticket_duration), 0) as tkt_lm_frequency_ext
, coalesce(avg(incident_ticket_duration), 0) as tkt_lm_avg_hours_ext
, coalesce(max(incident_ticket_duration), 0) as tkt_lm_max_hours_ext
, coalesce(sum(case when last_prom_pcat_name = 'LAST MILE' then incident_ticket_duration else 0 end), 0) as tkt_lm_out_duration_ext
, coalesce(sum(case when last_prom_pcat_name = 'LAST MILE - INSIDE' then incident_ticket_duration else 0 end), 0) as tkt_lm_in_duration_ext
, coalesce(sum(case when last_prom_pcat_name = 'LAST MILE' then 1 else 0 end), 0) as tkt_lm_out_frequency_ext
, coalesce(sum(case when last_prom_pcat_name = 'LAST MILE - INSIDE' then 1 else 0 end), 0) as tkt_lm_in_frequency_ext
, coalesce(avg(case when last_prom_pcat_name = 'LAST MILE' then incident_ticket_duration else null end), 0) as tkt_lm_out_avg_hours_ext
, coalesce(avg(case when last_prom_pcat_name = 'LAST MILE - INSIDE' then incident_ticket_duration else null end), 0) as tkt_lm_in_avg_hours_ext
from {{ ref('ml_home_subs_framework') }} a
left join incident_tickets_stg_data b
on a.external_id = account_number
and a.cutoff_start - interval '3' month <= b.incident_ticket_start_dt
and a.cutoff_end >= b.incident_ticket_start_dt
group by 1, 2