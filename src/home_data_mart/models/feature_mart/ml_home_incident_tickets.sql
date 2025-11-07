{% set complaint_types = ['VOICE AND DATA PROBLEM'
		,'SLOW/INTERMITTENT CONNECTION'
		,'DIAL TONE SIGNAL PROBLEM'
		,'NO INTERNET/DATA CONNECTION']
%}

with incident_tickets_stg_data as (
    select *
    from {{ ref('int_home_incident_tickets') }}
    --from {{ source('temp','temp_home_incident_tickets') }}
)
select external_id, statement_mo
{% for comp_typ in complaint_types %}
{% set col_name = comp_typ.lower()|replace(' ', '_')|replace('/', '_') %}
, SUM(case 
    when complaint_description = '{{ comp_typ }}' 
    then 1 else 0 end) as tkt_inc_{{ col_name }}_cnt
{% endfor %}
, coalesce(sum(incident_ticket_duration), 0) as tkt_inc_duration
, coalesce(count(incident_ticket_duration), 0) as tkt_inc_frequency
--, sum(case when typhoon_category <> 'Normal' then incident_ticket_duration else 0 end) as tkt_inc_duration_inclement
--, sum(case when typhoon_category <> 'Normal' then 1 else 0 end) as tkt_inc_frequency_inclement
from {{ ref('ml_home_subs_framework') }} a
left join incident_tickets_stg_data b
on a.external_id = account_number
and a.cutoff_start <= b.incident_ticket_start_dt
and a.cutoff_end >= b.incident_ticket_start_dt
group by 1, 2