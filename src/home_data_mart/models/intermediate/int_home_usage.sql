with usage_data as (
	select a.report_mo
	, coalesce(a.account_no, b.icmsaccountnumber) as account_no
	, coalesce(a.service_id, b.service_id) as service_id
	, a.option82
	, download_usages
	, upload_usages
	from
	(select report_mo, account_no, service_id, option82 
	, download_usages
	, upload_usages
	from {{ source('pldt_base','home_eaaa_usage') }}
	) a
	left join (
		select OREPLACE(option82, ':', '/') as option82, b.icmsaccountnumber, a.service_id, start_dt, end_dt 
		from temp.fsg_sapc_data a
		left join (select icmsaccountnumber, service_id from {{ ref('stg_home_kenan_service') }}) b
		on a.service_id = b.service_id
	) b
	on a.option82 = b.option82
	and a.report_mo >= b.start_dt
	and a.report_mo <= b.end_dt
	and a.report_mo >= '2024-06-01'
)
select account_no
, report_mo
, count(*) as service_count
, sum(download_usages)/1024/1024/1024 as download_usages
, sum(upload_usages)/1024/1024/1024 as upload_usages
from usage_data
where account_no is not null
group by 1, 2