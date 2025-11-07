with outage_stg_data as (
    select a.cx_advisory_ref, district, cx_zone, services_affected, type_of_outage, actual_downtime, r_actual_restore_datetime
    , CAST(r_actual_restore_datetime AS DATE) - CAST(actual_downtime AS DATE) AS day_diff
        , (EXTRACT(HOUR FROM r_actual_restore_datetime) - EXTRACT(HOUR FROM actual_downtime)) AS hour_diff
        , (EXTRACT(MINUTE FROM r_actual_restore_datetime) - EXTRACT(MINUTE FROM actual_downtime)) AS minute_diff
        , (EXTRACT(SECOND FROM r_actual_restore_datetime) - EXTRACT(SECOND FROM actual_downtime)) AS second_diff
    , b.network_segment, b.manifestation, b.actual_outage_duration
    , b.cause_of_outage_1
    , b.cause_of_outage_2
    , b.cause_of_outage_3
    , a.downtime_category, a.no_of_subs_affected, a.reason_for_outage
    from {{ ref('stg_home_outage_cxsurv_eswup_masterfile') }} a
    left join {{ ref('stg_home_outage_eswup_msop_merged') }} b
    on a.cx_advisory_ref = b.cx_advisory_ref
),
outage_int1_data as (
    select cx_advisory_ref, district, cx_zone, services_affected, type_of_outage, actual_downtime, r_actual_restore_datetime
    , case when day_diff * 24 + hour_diff + minute_diff / 60.0 + second_diff / 3600.0 < -8000 
                then (day_diff * 24 + hour_diff + minute_diff / 60.0 + second_diff / 3600.0) + (365*24)
                else day_diff * 24 + hour_diff + minute_diff / 60.0 + second_diff / 3600.0 end
            AS eswup_outage_duration
    , COALESCE(network_segment, 'UNKNOWN') as network_segment
    , COALESCE(manifestation, 'UNKNOWN') as manifestation
    , actual_outage_duration as msop_outage_duration
    , cause_of_outage_1
    , cause_of_outage_2
    , cause_of_outage_3
    , downtime_category, no_of_subs_affected, reason_for_outage
    from outage_stg_data
),
outage_int2_data as (
    select cx_advisory_ref, district, cx_zone, services_affected, type_of_outage, actual_downtime, r_actual_restore_datetime
    , network_segment
    , manifestation
    , eswup_outage_duration
    , msop_outage_duration
    , cast(coalesce(msop_outage_duration, eswup_outage_duration) as double precision) as outage_duration
    , cause_of_outage_1
    , cause_of_outage_2
    , cause_of_outage_3
    , downtime_category, no_of_subs_affected, reason_for_outage
    from outage_int1_data
),
outage_dim_data as (
    select type_of_outage, network_segment, manifestation, avg(outage_duration) as avg_outage_duration, median(outage_duration) as median_outage_duration
    from outage_int2_data
    group by 1, 2, 3
),
outage_int3_data as (
    select cx_advisory_ref, district, cx_zone, services_affected
    , a.type_of_outage, a.network_segment, a.manifestation
    , cast(actual_downtime as date) as actual_downtime
    , r_actual_restore_datetime
    , eswup_outage_duration
    , msop_outage_duration
    , case when outage_duration is null or outage_duration < 0 then b.median_outage_duration else outage_duration end as total_outage_hours
    , cause_of_outage_1
    , COALESCE(cause_of_outage_2, 'NULL: ' || cause_of_outage_1) as cause_of_outage_2
    , cause_of_outage_3
    , downtime_category, no_of_subs_affected, reason_for_outage
    from outage_int2_data a
    left join outage_dim_data b
    on a.type_of_outage = b.type_of_outage
    and a.network_segment = b.network_segment
    and a.manifestation = b.manifestation
),
outage_category_ref as (
    select cause_of_outage, outage_category
    from {{ ref('seed_outage_categories') }}
), 
outage_eswup as (
    select a.*
    , case when lower(reason_for_outage) like '%auto%' and lower(reason_for_outage) like '%clear%' then 'Operational Errors and Miscellaneous'
            when a.type_of_outage = 'PLANNED' then 'Maintenance and Planned Activities'
            else coalesce(b.outage_category, c.outage_category)
            end as outage_category
    from outage_int3_data a
    left join outage_category_ref b
    on a.cause_of_outage_2 = b.cause_of_outage
    left join outage_category_ref c
    on a.reason_for_outage = c.cause_of_outage
    qualify row_number() over (partition by cx_advisory_ref order by actual_downtime desc)=1
),
outage_cep as (
    select * from {{ ref('stg_home_outage_events_cep') }}
)
select * from outage_eswup
union all
select * from outage_cep

