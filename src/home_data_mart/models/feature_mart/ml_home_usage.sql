with usage_stg_data as (
    select a.external_id
    , a.statement_mo
    , coalesce(b.download_usages, 0) as download_usages
    , coalesce(b.upload_usages, 0) as upload_usages
    , coalesce(b.service_count, 0) as service_count
    , row_number() over (partition by a.external_id, a.statement_mo order by b.report_mo asc) as rn
    from {{ ref('ml_home_subs_framework') }} a
    left join {{ ref('int_home_usage') }} b
    on a.external_id = b.account_no
    and trunc(a.cutoff_start, 'month') <= b.report_mo
    and a.cutoff_end >= b.report_mo
),
linear_regression_sums as (
   select external_id, statement_mo
   , count(*) as n
   , sum(rn) as sum_x
   , sum(download_usages) as sum_dl
   , sum(upload_usages) as sum_ul
   , avg(download_usages) as avg_dl
   , avg(upload_usages) as avg_ul
   , sum(rn*rn) as sum_x2
   , sum(rn*download_usages) as sum_xdl
   , sum(rn*upload_usages) as sum_xul
   , max(service_count) as service_count
   from usage_stg_data
   group by 1, 2
),
slope_intercept_dl AS (
    SELECT external_id, statement_mo,
        case when n = 1 then 0 else (n * sum_xdl - sum_x * sum_dl) / (n * sum_x2 - sum_x * sum_x) end AS slope_dl,
        case when n = 1 then sum_dl else (sum_dl * sum_x2 - sum_x * sum_xdl) / (n * sum_x2 - sum_x * sum_x) end AS intercept_dl
        , avg_dl 
    FROM linear_regression_sums
),
slope_intercept_ul AS (
    SELECT external_id, statement_mo,
        case when n = 1 then 0 else (n * sum_xul - sum_x * sum_ul) / (n * sum_x2 - sum_x * sum_x) end AS slope_ul,
        case when n = 1 then sum_ul else (sum_ul * sum_x2 - sum_x * sum_xul) / (n * sum_x2 - sum_x * sum_x) end AS intercept_ul
        , avg_ul
    FROM linear_regression_sums
)
select base.external_id, base.statement_mo
, base.service_count as usg_service_count
, a.slope_dl as usg_slope_dl
, a.intercept_dl as usg_intercept_dl
, 1.0*a.slope_dl/(a.intercept_dl+1) as usg_slope_over_intercept_dl
, a.avg_dl as usg_avg_dl
, b.slope_ul as usg_slope_ul
, b.intercept_ul as usg_intercept_ul
, 1.0*b.slope_ul/(b.intercept_ul+1) as usg_slope_over_intercept_ul
, b.avg_ul as usg_avg_ul
from linear_regression_sums base
left join slope_intercept_dl a
on base.external_id = a.external_id
and base.statement_mo = a.statement_mo
left join slope_intercept_ul b
on a.external_id = b.external_id
and a.statement_mo = b.statement_mo


