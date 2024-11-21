select work_order_id
, actual_mttr
, cause_of_outage
, subcause_1
, subcause2
, cast(YEAR_ || '-' || LATEST_MONTH || '-01' as date format 'YYYY-MMM-DD') as incident_yrmo
from {{ source('pldt_temp', 'home_msop_secondary') }}