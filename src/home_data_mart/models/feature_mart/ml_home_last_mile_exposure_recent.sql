with incident_tickets_stg_data as (
    select *
    from {{ ref('int_home_incident_tickets') }}
    where is_last_mile = 1
),
tickets_in_window as (
    select
        a.external_id,
        a.statement_mo,
        b.incident_ticket_start_dt,
        b.incident_ticket_duration,
        a.cutoff_end
    from {{ ref('ml_home_subs_framework') }} a
    left join incident_tickets_stg_data b
        on a.external_id = b.account_number
        and b.incident_ticket_start_dt between 
            (a.cutoff_start + interval '3' month) and a.cutoff_end
),
agg as (
    select
        external_id,
        statement_mo,
        coalesce(sum(incident_ticket_duration), 0) as tkt_lm_duration_rct,
        coalesce(count(incident_ticket_duration), 0) as tkt_lm_frequency_rct,
        coalesce(avg(incident_ticket_duration), 0) as tkt_lm_avg_hours_rct,
        coalesce(max(incident_ticket_duration), 0) as tkt_lm_max_hours_rct,
        -- Days since last ticket
        coalesce(
            cast((max(cutoff_end) - max(incident_ticket_start_dt)) as integer),  -- cutoff_end is same per subscriber per month
        null) as days_since_last_ticket
    from tickets_in_window
    group by 1, 2
)
select *
from agg
