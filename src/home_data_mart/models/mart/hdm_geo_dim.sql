with geo_stg_data as (
    select report_mo
    , bus_zone
    , pa_barangay
    , pa_city
    , pa_province
    , subs_count
    , sum(subs_count) over (partition by report_mo, bus_zone) as zone_subs_count
    , first_billing_count
    , last_billing_count
    , home_share
    , converge_share
    , globe_share
    , feis
    from {{ ref('hdm_geo_fact') }}
),
zone_stats_data as (
    select report_mo
    , bus_zone
    , 100.00 * sum(first_billing_count)/sum(subs_count) as first_billing_rate
    , 100.00 * sum(last_billing_count)/sum(subs_count) as last_billing_rate
    , sum(subs_count) as subs_count
    , avg(zone_subs_count) as zone_subs_count
    , 100.0000000 * sum(1.0000000 * (1.0000000 * subs_count / zone_subs_count) * home_share) as home_share
    , 100.0000000 * sum(1.0000000 * (1.0000000 * subs_count / zone_subs_count) * converge_share) as converge_share
    , 100.0000000 * sum(1.0000000 * (1.0000000 * subs_count / zone_subs_count) * globe_share) as globe_share
    , sum(1.0000000 * (1.0000000 * subs_count / zone_subs_count) * feis) as feis
    from geo_stg_data
    group by 1, 2
)
select * from zone_stats_data