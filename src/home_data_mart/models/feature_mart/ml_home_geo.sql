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
zone_stats_data as (
    select report_mo
    , bus_zone
    , first_billing_rate
    , last_billing_rate
    , subs_count
    , zone_subs_count
    , home_share
    , converge_share
    , globe_share
    , feis
    from {{ ref('hdm_geo_dim') }}
),
brgy_stats_data as (
    select report_mo
    , pa_barangay, pa_city, pa_province
    , first_billing_rate
    , last_billing_rate
    , subs_count
    , home_share
    , converge_share
    , globe_share
    , feis
    from {{ ref('hdm_bgy_dim') }}
), 
zone_feature_data as (
    select a.external_id
    , a.statement_mo
    , avg(first_billing_rate) as zone_install_rate
    , avg(last_billing_rate) as zone_churn_rate
    , sum(zone_home_share) as zone_home_share
    , sum(zone_converge_share) as zone_converge_share
    , sum(zone_globe_share) as zone_globe_share
    , sum(zone_feis) as zone_feis
    from
    (
        select a.external_id
        , a.statement_mo
        , b.first_billing_rate
        , b.last_billing_rate
        , case when row_number() over (partition by a.external_id, a.statement_mo order by b.report_mo desc) = 1 
                    then b.home_share else 0 end as zone_home_share
        , case when row_number() over (partition by a.external_id, a.statement_mo order by b.report_mo desc) = 1 
                    then b.converge_share else 0 end as zone_converge_share
        , case when row_number() over (partition by a.external_id, a.statement_mo order by b.report_mo desc) = 1 
                    then b.globe_share else 0 end as zone_globe_share
        , case when row_number() over (partition by a.external_id, a.statement_mo order by b.report_mo desc) = 1 
                    then b.feis else 0 end as zone_feis
        from framework_data a
        left join zone_stats_data b
        on trunc(a.cutoff_start, 'month') <= b.report_mo
        and trunc(a.cutoff_end, 'month') > b.report_mo
        and a.bus_zone = b.bus_zone
    ) a
    group by 1, 2
),
zone_agg_data as (
	select statement_mo
	, median(zone_install_rate) as zone_install_rate
    , median(zone_churn_rate) as zone_churn_rate
    , median(zone_home_share) as zone_home_share
    , median(zone_converge_share) as zone_converge_share
    , median(zone_globe_share) as zone_globe_share
    , median(zone_feis) as zone_feis
	from zone_feature_data
	group by 1
),
brgy_feature_data as (
    select external_id
    , statement_mo
    , avg(first_billing_rate) as brgy_install_rate
    , avg(last_billing_rate) as brgy_churn_rate
    , sum(brgy_subs_count) as brgy_subs_count
    , sum(brgy_home_share) as brgy_home_share
    , sum(brgy_converge_share) as brgy_converge_share
    , sum(brgy_globe_share) as brgy_globe_share
    , sum(brgy_feis) as brgy_feis
    from
    (
        select a.external_id
        , a.statement_mo
        , c.first_billing_rate
        , c.last_billing_rate
        , case when row_number() over (partition by a.external_id, a.statement_mo order by c.report_mo desc) = 1 
                    then c.subs_count else 0 end as brgy_subs_count
        , case when row_number() over (partition by a.external_id, a.statement_mo order by c.report_mo desc) = 1 
                    then c.home_share else 0 end as brgy_home_share
        , case when row_number() over (partition by a.external_id, a.statement_mo order by c.report_mo desc) = 1 
                    then c.converge_share else 0 end as brgy_converge_share
        , case when row_number() over (partition by a.external_id, a.statement_mo order by c.report_mo desc) = 1 
                    then c.globe_share else 0 end as brgy_globe_share
        , case when row_number() over (partition by a.external_id, a.statement_mo order by c.report_mo desc) = 1 
                    then c.feis else 0 end as brgy_feis
        from framework_data a
        left join brgy_stats_data c
        on trunc(a.cutoff_start, 'month') <= c.report_mo
        and trunc(a.cutoff_end, 'month') > c.report_mo
        and a.pa_barangay = c.pa_barangay
        and a.pa_city = c.pa_city
        and a.pa_province = c.pa_province
    ) a
    group by 1, 2
),
brgy_agg_data as (
	select statement_mo
	, median(brgy_install_rate) as brgy_install_rate
    , median(brgy_churn_rate) as brgy_churn_rate
    , median(brgy_subs_count) as brgy_subs_count
    , median(brgy_home_share) as brgy_home_share
    , median(brgy_converge_share) as brgy_converge_share
    , median(brgy_globe_share) as brgy_globe_share
    , median(brgy_feis) as brgy_feis
	from brgy_feature_data
	group by 1
)
select a.external_id
, a.statement_mo
, coalesce(b.zone_install_rate, d.zone_install_rate) as zone_install_rate
, coalesce(b.zone_churn_rate, d.zone_churn_rate) as zone_churn_rate
, coalesce(b.zone_home_share, d.zone_home_share) as zone_home_share
, coalesce(b.zone_converge_share, d.zone_converge_share) as zone_converge_share
, coalesce(b.zone_globe_share, d.zone_globe_share) as zone_globe_share
, coalesce(b.zone_feis, d.zone_feis) as zone_feis
, coalesce(c.brgy_install_rate, e.brgy_install_rate) as brgy_install_rate
, coalesce(c.brgy_churn_rate, e.brgy_churn_rate) as brgy_churn_rate
, coalesce(c.brgy_subs_count, e.brgy_subs_count) as brgy_subs_count
, coalesce(c.brgy_home_share, e.brgy_home_share) as brgy_home_share
, coalesce(c.brgy_converge_share, e.brgy_converge_share) as brgy_converge_share
, coalesce(c.brgy_globe_share, e.brgy_globe_share) as brgy_globe_share
, coalesce(c.brgy_feis, e.brgy_feis) as brgy_feis
from framework_data a
left join zone_feature_data b
on a.external_id = b.external_id
and a.statement_mo = b.statement_mo
left join brgy_feature_data c
on a.external_id = c.external_id
and a.statement_mo = c.statement_mo
left join zone_agg_data d
on a.statement_mo = d.statement_mo
left join brgy_agg_data e
on a.statement_mo = e.statement_mo

