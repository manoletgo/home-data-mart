select cx_advisory_ref
, district
, cx_zone
, services_affected
, type_of_outage
, TO_TIMESTAMP(case when actual_downtime like '%10/24/2024 07:02%' then '2024-10-24 07:02:00'
                when actual_downtime = '' then date_endorsed
                else actual_downtime
                end , 'YYYY-MM-DD HH24:MI:SS') AS actual_downtime
, TO_TIMESTAMP(case when r_actual_restore_datetime = '03/25/20223 07:01' then '2023-03-25 07:01:00'
                when r_actual_restore_datetime like  '%08/13/2024 21:15%' then '2024-08-13 21:15:00'
                when r_actual_restore_datetime = '1/16/2023 18:45 / 01/15/2023 13:03' then '2023-01-16 18:45:00'
                when r_actual_restore_datetime = 'PLDT# 2024-0206-39' then '2024-02-01 00:00:00'
                when r_actual_restore_datetime = '' then null--'2099-12-31 00:00:00'
                when substring(r_actual_restore_datetime from 1 for 7) in ('GALANG,','LIPORAD','MATA, Z','PLDT# 2','PUNO, K') then r_actual_restore_nms_datetime 
                else r_actual_restore_datetime
                end, 'YYYY-MM-DD HH24:MI:SS') as r_actual_restore_datetime
, downtime_category
, no_of_subs_affected
, reason_for_outage
from {{ source('pldt_temp', 'rce_home_outage_cxsurv_eswup_masterfile_stg') }}