with geo_stg_data as (
    select report_mo
    , bus_zone
    , pa_barangay
    , pa_city
    , pa_province
    , subs_count
    , first_billing_count
    , last_billing_count
    , home_share
    , converge_share
    , globe_share
    , feis
    from {{ ref('hdm_geo_fact') }}
),
brgy_stats_data as (
    select report_mo
    , pa_barangay, pa_city, pa_province
    , 100.00 * sum(first_billing_count)/sum(subs_count) as first_billing_rate
    , 100.00 * sum(last_billing_count)/sum(subs_count) as last_billing_rate
    , sum(subs_count) as subs_count
    , 100.0000 * avg(home_share) as home_share
    , 100.0000 * avg(converge_share) as converge_share
    , 100.0000 * avg(globe_share) as globe_share
    , avg(feis) as feis
    from geo_stg_data
    group by 1, 2, 3, 4
)
select * from brgy_stats_data