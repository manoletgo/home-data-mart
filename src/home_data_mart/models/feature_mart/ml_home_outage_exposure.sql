{% set outage_types = ['Environmental and Force Majeure Events'
		,'External Physical Events'
		,'Maintenance and Planned Activities'
		,'Network Congestion or Usage-Related Issues'
		,'Operational Errors and Miscellaneous'
		,'Technical/Equipment Failures'
		,'Utility/Commercial Power Issues']
%}

select external_id, statement_mo
{% for out_typ in outage_types %}
{% set col_name = out_typ.lower()|replace(' ', '_')|replace('-', '_')|replace('/', '_') %}
, SUM(case 
	when outage_category = '{{ out_typ }}' 
	then total_outage_hours else 0 end) as out_{{ col_name }}_hrs
{% endfor %}
, sum(case when outage_category is null then coalesce(total_outage_hours, 0) else 0 end) as out_unknown_issues_hrs
, coalesce(sum(total_outage_hours), 0) as out_total_outage_hours
, coalesce(count(total_outage_hours), 0) as out_total_outage_frequency
, coalesce(avg(total_outage_hours), 0) as out_avg_outage_hours
, coalesce(max(total_outage_hours), 0) as out_max_outage_hours
--, sum(case when typhoon_category <> 'Normal' then total_outage_hours else 0 end) as out_total_outage_hours_inclement
--, sum(case when typhoon_category <> 'Normal' then 1 else 0 end) as out_total_outage_frequency_inclement
from {{ ref('ml_home_subs_framework') }} a
--left join {{ ref('int_home_outage_exposure') }} b
left join {{ source('temp','temp_home_outage_exposure') }} b
on a.external_id = cast(account_no as bigint)
and a.cutoff_start <= b.txn_dt
and a.cutoff_end >= b.txn_dt
group by 1, 2