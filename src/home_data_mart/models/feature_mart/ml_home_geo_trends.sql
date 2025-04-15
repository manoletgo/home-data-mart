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
linear_regression_sums as (
    select external_id
    , statement_mo
    , count(*) as n
    , sum(rn) as sum_x
    , sum(brgy_home_share) as sum_pldt
    , sum(brgy_converge_share) as sum_conv
    , sum(brgy_globe_share) as sum_glob
    , avg(brgy_home_share) as avg_pldt
    , avg(brgy_converge_share) as avg_conv
    , avg(brgy_globe_share) as avg_glob
    , sum(rn*rn) as sum_x2
    , sum(rn*brgy_home_share) as sum_xpldt
    , sum(rn*brgy_converge_share) as sum_xconv
    , sum(rn*brgy_globe_share) as sum_xglob
    from
    (
        select a.external_id
        , a.statement_mo
        , c.home_share as brgy_home_share
		, c.converge_share as brgy_converge_share
		, c.globe_share as brgy_globe_share
        , row_number() over (partition by a.external_id, a.statement_mo order by c.report_mo) as rn
        from framework_data a
        left join brgy_stats_data c
        on a.statement_mo >= c.report_mo
        and a.pa_barangay = c.pa_barangay
        and a.pa_city = c.pa_city
        and a.pa_province = c.pa_province
    ) a
    group by 1, 2
),
slope_intercept AS (
    SELECT external_id
        , statement_mo
        , case when n = 1 then 0 else (n * sum_xpldt - sum_x * sum_pldt) / (n * sum_x2 - sum_x * sum_x) end AS slope_pldt
        , case when n = 1 then sum_pldt else (sum_pldt * sum_x2 - sum_x * sum_xpldt) / (n * sum_x2 - sum_x * sum_x) end AS intercept_pldt
        , avg_pldt
        , case when n = 1 then 0 else (n * sum_xconv - sum_x * sum_conv) / (n * sum_x2 - sum_x * sum_x) end AS slope_conv
        , case when n = 1 then sum_conv else (sum_conv * sum_x2 - sum_x * sum_xconv) / (n * sum_x2 - sum_x * sum_x) end AS intercept_conv
        , avg_conv
        , case when n = 1 then 0 else (n * sum_xglob - sum_x * sum_glob) / (n * sum_x2 - sum_x * sum_x) end AS slope_glob
        , case when n = 1 then sum_glob else (sum_glob * sum_x2 - sum_x * sum_xglob) / (n * sum_x2 - sum_x * sum_x) end AS intercept_glob
        , avg_glob
    FROM linear_regression_sums
)
select a.external_id
, a.statement_mo
, b.slope_pldt
, b.intercept_pldt
, b.avg_pldt
, b.slope_conv
, b.intercept_conv
, b.avg_conv
, b.slope_glob
, b.intercept_glob
, b.avg_glob
, case when b.slope_pldt > -0.20 
        and b.slope_pldt <= 0.05 
        and b.slope_conv > -0.25 
        and b.slope_conv <= 0.10 
        then 'High' 
        else 'Low' 
        end as market_equilibrium
from framework_data a
left join slope_intercept b
on a.external_id = b.external_id
and a.statement_mo = b.statement_mo