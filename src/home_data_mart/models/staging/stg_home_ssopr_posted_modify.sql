select accountnumber
, trunc(posted_dt, 'month') as report_mo 
, REGEXP_REPLACE(package_out, 'Fibr', 'Fiber') as package_out
, total_out
, REGEXP_REPLACE(package_in, 'Fibr', 'Fiber') as package_in 
, total_in
, case when total_out > total_in then 'downgrade'
    when total_out < total_in then 'upgrade'
    when total_out = total_in then 'constant'
    end as movement
from {{ source('pldt_base','campaign_ssopr_posted_modify') }}
qualify row_number() over (partition by accountnumber, trunc(posted_dt, 'month') order by posted_dt desc) = 1