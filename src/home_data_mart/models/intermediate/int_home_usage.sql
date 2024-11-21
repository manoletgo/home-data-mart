select account_no
, report_mo
, count(*) as service_count
, sum(download_usages)/1024/1024/1024 as download_usages
, sum(upload_usages)/1024/1024/1024 as upload_usages
from pldt_base.home_eaaa_usage
where account_no is not null
group by 1, 2