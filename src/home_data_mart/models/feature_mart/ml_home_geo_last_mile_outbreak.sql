{% set incident_types = ['Modem/ONU/Equipment Configuration Issues'
		,'Customer-Related Issues'
		,'Software or Reconfiguration Issues'
		,'Operational Errors and Miscellaneous'
		,'Fiber and Cabling Issues'
		,'Self-Resolved or No Trouble Found'
		,'Technical/Equipment Failures'
        ,'Signal and Power Failures']
%}

with framework_data as (
    select external_id
    , statement_mo
    , cutoff_start
    , cutoff_end
    , bus_zone
    , pa_barangay
    , pa_city
    , pa_province
    from {{ ref('ml_home_subs_framework') }}
),
brgy_stats_data as (
    select statement_mo, pa_barangay, pa_city, pa_province
    {% for inc_typ in incident_types %}
    {% set col_name = inc_typ.lower()|replace(' ', '_')|replace('-', '_')|replace('/', '_') %}
    , 100.00 * sum(case when tkt_lm_{{ col_name }}_hrs_ext > 0 then 1 else 0 end)/count(*) as brgy_tkt_lm_{{ col_name }}_pct_affected
    {% endfor %}
    , 100.00 * sum(case when tkt_lm_unknown_issues_hrs_ext > 0 then 1 else 0 end)/count(*) as brgy_tkt_lm_unknown_issues_pct_affected
    , 100.00 * sum(case when tkt_lm_duration_ext > 0 then 1 else 0 end)/count(*) as brgy_tkt_lm_duration_pct_affected
    from {{ ref('ml_home_last_mile_exposure_extended') }} a
    left join {{ ref('ref_home_svc_physical_location') }} b
    on a.external_id = b.icmsaccountnumber
    group by 1, 2, 3, 4
),
brgy_feature_data as (
    select a.external_id
    , a.statement_mo
    , a.bus_zone
    , a.pa_barangay
    , a.pa_city
    , a.pa_province
    {% for inc_typ in incident_types %}
    {% set col_name = inc_typ.lower()|replace(' ', '_')|replace('-', '_')|replace('/', '_') %}
    , brgy_tkt_lm_{{ col_name }}_pct_affected
    {% endfor %}
    , brgy_tkt_lm_unknown_issues_pct_affected
    , brgy_tkt_lm_duration_pct_affected
    from framework_data a
    left join brgy_stats_data b
    on a.statement_mo = b.statement_mo
    and a.pa_barangay = b.pa_barangay
    and a.pa_city = b.pa_city
    and a.pa_province = b.pa_province
),
brgy_agg_data as (
	select statement_mo
	{% for inc_typ in incident_types %}
    {% set col_name = inc_typ.lower()|replace(' ', '_')|replace('-', '_')|replace('/', '_') %}
    , median(brgy_tkt_lm_{{ col_name }}_pct_affected) as brgy_tkt_lm_{{ col_name }}_pct_affected
    {% endfor %}
    , median(brgy_tkt_lm_unknown_issues_pct_affected) as brgy_tkt_lm_unknown_issues_pct_affected
    , median(brgy_tkt_lm_duration_pct_affected) as brgy_tkt_lm_duration_pct_affected
	from brgy_feature_data
	group by 1
)
select a.external_id
, a.statement_mo
{% for inc_typ in incident_types %}
{% set col_name = inc_typ.lower()|replace(' ', '_')|replace('-', '_')|replace('/', '_') %}
, coalesce(a.brgy_tkt_lm_{{ col_name }}_pct_affected, b.brgy_tkt_lm_{{ col_name }}_pct_affected) as brgy_tkt_lm_{{ col_name }}_pct_affected
{% endfor %}
, coalesce(a.brgy_tkt_lm_unknown_issues_pct_affected, b.brgy_tkt_lm_unknown_issues_pct_affected) as brgy_tkt_lm_unknown_issues_pct_affected
, coalesce(a.brgy_tkt_lm_duration_pct_affected, b.brgy_tkt_lm_duration_pct_affected) as brgy_tkt_lm_duration_pct_affected
from brgy_feature_data a
left join brgy_agg_data b
on a.statement_mo = b.statement_mo