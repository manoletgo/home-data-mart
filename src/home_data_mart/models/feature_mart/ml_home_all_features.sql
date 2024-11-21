select a.external_id
, a.statement_mo
, a.tenure
, a.bus_zone
, a.pa_barangay
, a.pa_city
, a.pa_province
, a.beginning_balnc
, a.billed_payments
, a.missed_payment
, a.no_charges
, a.closing_balnc
, a.current_charges
, {{ get_filtered_columns('ml_home_clarity_so_events', ['external_id', 'statement_mo']) }}
, {{ get_filtered_columns('ml_home_geo', ['external_id', 'statement_mo']) }}
, {{ get_filtered_columns('ml_home_incident_tickets', ['external_id', 'statement_mo']) }}
, {{ get_filtered_columns('ml_home_last_mile_exposure', ['external_id', 'statement_mo']) }}
, {{ get_filtered_columns('ml_home_outage_exposure', ['external_id', 'statement_mo']) }}
, {{ get_filtered_columns('ml_home_payment_behavior', ['external_id', 'statement_mo']) }}
, {{ get_filtered_columns('ml_home_payment_txns', ['external_id', 'statement_mo']) }}
, {{ get_filtered_columns('ml_home_plan_movement', ['external_id', 'statement_mo']) }}
, {{ get_filtered_columns('ml_home_subscriptions', ['external_id', 'statement_mo']) }}
, {{ get_filtered_columns('ml_home_usage', ['external_id', 'statement_mo']) }}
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
