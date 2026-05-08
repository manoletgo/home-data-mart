-- depends_on: {{ ref('int_home_bill_invoice') }}
{% set table_name = "int_home_bill_invoice" %}
{% set date_field = "statement_mo" %}
{% set max_date = get_max_date(table_name, date_field) %}


select a.external_id
, a.statement_mo
, a.last_billing
, case when a.statement_mo + interval '1' month > DATE '{{max_date}}' 
        then -1
        when lead(a.external_id, 1, null) over (partition by a.external_id order by a.statement_mo asc) is null
        then 1 else 0 end as is_churned_after_1mo
, case when a.statement_mo + interval '2' month > DATE '{{max_date}}' 
        then -1
        when lead(a.external_id, 2, null) over (partition by a.external_id order by a.statement_mo asc) is null
        then 1 else 0 end as is_churned_after_2mo        
, case when a.statement_mo + interval '3' month > DATE '{{max_date}}' 
        then -1
        when lead(a.external_id, 3, null) over (partition by a.external_id order by a.statement_mo asc) is null
        then 1 else 0 end as is_churned_after_3mo
, case when a.statement_mo + interval '4' month > DATE '{{max_date}}' 
        then -1
        when lead(a.external_id, 4, null) over (partition by a.external_id order by a.statement_mo asc) is null
        then 1 else 0 end as is_churned_after_4mo
, case when a.statement_mo + interval '5' month > DATE '{{max_date}}' 
        then -1
        when lead(a.external_id, 5, null) over (partition by a.external_id order by a.statement_mo asc) is null
        then 1 else 0 end as is_churned_after_5mo
, a.tenure
, a.bus_zone
, a.pa_barangay
, a.pa_city
, a.pa_province
, a.activation_date
, a.beginning_balnc
, a.billed_payments
, a.missed_payment
, a.no_charges
, a.closing_balnc
, a.current_charges
, {{ get_filtered_columns('ml_home_clarity_so_events', ['external_id', 'statement_mo']) | trim }}
, {{ get_filtered_columns('ml_home_geo', ['external_id', 'statement_mo']) | trim }}
, {{ get_filtered_columns('ml_home_incident_tickets', ['external_id', 'statement_mo']) | trim }}
, {{ get_filtered_columns('ml_home_last_mile_exposure', ['external_id', 'statement_mo']) | trim }}
, {{ get_filtered_columns('ml_home_outage_exposure', ['external_id', 'statement_mo']) | trim }}
, {{ get_filtered_columns('ml_home_payment_behavior', ['external_id', 'statement_mo']) | trim }}
, {{ get_filtered_columns('ml_home_payment_txns', ['external_id', 'statement_mo']) | trim }}
, {{ get_filtered_columns('ml_home_plan_movement', ['external_id', 'statement_mo']) | trim }}
, {{ get_filtered_columns('ml_home_subscriptions', ['external_id', 'statement_mo']) | trim }}
, {{ get_filtered_columns('ml_home_usage', ['external_id', 'statement_mo']) | trim }}
, {{ get_filtered_columns('ml_home_last_mile_exposure_extended', ['external_id', 'statement_mo']) | trim }}
, {{ get_filtered_columns('ml_home_outage_exposure_extended', ['external_id', 'statement_mo']) | trim }}
, e.tkt_lm_duration + f.out_total_outage_hours as out_total_exposure_hrs
, l.tkt_lm_duration_ext + m.out_total_outage_hours_ext as out_total_exposure_hrs_ext
, {{ get_filtered_columns('ml_home_geo_last_mile_outbreak', ['external_id', 'statement_mo']) | trim }}
--, {{ get_filtered_columns('ml_home_qos_exposure_temp', ['external_id', 'statement_mo']) | trim }}
, {{ get_filtered_columns('ml_home_geohash_features', ['external_id']) | trim }}
, q.disconnect_mo
, r.payment_type as mobile_payment_type
, r.hst_ios
, s.slope_pldt
, s.slope_glob
, s.slope_conv
, s.market_equilibrium
, {{ get_filtered_columns('ml_home_congested_network', ['icmsaccountnumber', 'report_mo']) | trim }}
, {{ get_filtered_columns('ml_home_last_mile_exposure_recent', ['external_id', 'statement_mo']) | trim }}
, {{ get_filtered_columns('ml_home_outage_exposure_recent', ['external_id', 'statement_mo']) | trim }}
from {{ ref('ml_home_subs_framework') }} a
left join {{ ref('ml_home_clarity_so_events') }} b
on a.external_id = b.external_id
and a.statement_mo = b.statement_mo
left join {{ ref('ml_home_geo') }} c
on a.external_id = c.external_id
and a.statement_mo = c.statement_mo
left join {{ ref('ml_home_incident_tickets') }} d
on a.external_id = d.external_id
and a.statement_mo = d.statement_mo
left join {{ ref('ml_home_last_mile_exposure') }} e
on a.external_id = e.external_id
and a.statement_mo = e.statement_mo
left join {{ ref('ml_home_outage_exposure') }} f
on a.external_id = f.external_id
and a.statement_mo = f.statement_mo
left join {{ ref('ml_home_payment_behavior') }} g
on a.external_id = g.external_id
and a.statement_mo = g.statement_mo
left join {{ ref('ml_home_payment_txns') }} h
on a.external_id = h.external_id
and a.statement_mo = h.statement_mo
left join {{ ref('ml_home_plan_movement') }} i
on a.external_id = i.external_id
and a.statement_mo = i.statement_mo
left join {{ ref('ml_home_subscriptions') }} j
on a.external_id = j.external_id
and a.statement_mo = j.statement_mo
left join {{ ref('ml_home_usage') }} k
on a.external_id = k.external_id
and a.statement_mo = k.statement_mo
left join {{ ref('ml_home_last_mile_exposure_extended') }} l
on a.external_id = l.external_id
and a.statement_mo = l.statement_mo
left join {{ ref('ml_home_outage_exposure_extended') }} m
on a.external_id = m.external_id
and a.statement_mo = m.statement_mo
--left join {{ ref('ml_home_qos_exposure_temp') }} n
--on a.external_id = n.external_id
--and a.statement_mo = n.statement_mo
left join {{ ref('ml_home_geo_last_mile_outbreak') }} o
on a.external_id = o.external_id
and a.statement_mo = o.statement_mo
left join {{ ref('ml_home_geohash_features') }} p
on a.external_id = p.external_id
left join (
        select icmsaccountnumber, disconnect_mo from {{ ref('stg_home_kenan_service') }}
        qualify row_number() over (partition by icmsaccountnumber order by disconnect_mo desc nulls first)=1
) q
on a.external_id = q.icmsaccountnumber
left join (select accountnumber, payment_type, hst_ios from {{ source('pldt_temp', 'ml_prepaid_mobile_subs') }}) r
on a.external_id = r.accountnumber
left join {{ ref('ml_home_geo_trends') }} s
on a.external_id = s.external_id
and a.statement_mo = s.statement_mo
left join {{ ref('ml_home_congested_network') }} t
on a.external_id = t.icmsaccountnumber
and a.statement_mo = t.report_mo
left join {{ ref('ml_home_last_mile_exposure_recent') }} u
on a.external_id = u.external_id
and a.statement_mo = u.statement_mo
left join {{ ref('ml_home_outage_exposure_recent') }} v
on a.external_id = v.external_id
and a.statement_mo = v.statement_mo
