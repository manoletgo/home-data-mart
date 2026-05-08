with outage_data as (
    select *
    from {{ ref('int_home_outage_exposure') }}
),
outage_in_window as (
    select
        a.external_id,
        a.statement_mo,
        b.txn_dt,
        b.total_outage_hours,
        a.cutoff_end
    from {{ ref('ml_home_subs_framework') }} a
    left join outage_data b
        on a.external_id = cast(b.account_no as bigint)
        and b.txn_dt between (a.cutoff_start + interval '3' month) and a.cutoff_end
),
agg as (
    select
        external_id,
        statement_mo,
        coalesce(sum(total_outage_hours), 0) as out_total_outage_hours_rct,
        coalesce(count(total_outage_hours), 0) as out_total_outage_frequency_rct,
        coalesce(avg(total_outage_hours), 0) as out_avg_outage_hours_rct,
        coalesce(max(total_outage_hours), 0) as out_max_outage_hours_rct,
        -- compute days since the most recent outage
        coalesce(
            cast((max(cutoff_end) - max(txn_dt)) as integer),
            null
        ) as days_since_last_outage
    from outage_in_window
    group by 1, 2
)
select *
from agg
