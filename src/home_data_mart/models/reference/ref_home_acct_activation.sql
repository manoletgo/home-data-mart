{% set table_schema = "pldt_base" %}
{% set table_name = "home_kenan_service_snapshot" %}
{% set date_field = "load_date" %}
{% set max_date = get_max_date((table_schema, table_name), date_field, 'source') %}

with acct_stg_data as (
    --select icmsaccountnumber
    --, cast(activation_date as date) as activation_date
    --from {{ ref('stg_home_kenan_customer') }} a
    --where activation_date is not null
	select icmsaccountnumber
	, svc_activedate as activation_date
	from {{ source('pldt_base','home_kenan_service_snapshot') }}
	where load_date = '{{max_date}}'
	qualify row_number() over (partition by icmsaccountnumber order by svc_activedate asc nulls last)=1
),
min_statement_mo_ref as (
    select min(statement_mo) as min_statement_mo
    from {{ ref('int_home_bill_invoice') }}
),
fallout_subs_base as (
    select external_id
    , statement_date as activation_date
    from {{ ref('int_home_bill_invoice') }} a
    where first_billing = 1
    and statement_mo > (select min_statement_mo from min_statement_mo_ref)
),
activation_data as (
    select coalesce(icmsaccountnumber, external_id) as icmsaccountnumber
    , coalesce(a.activation_date, b.activation_date) as activation_date
    from acct_stg_data a
    full outer join fallout_subs_base b
    on a.icmsaccountnumber = b.external_id
),
discon_data as (
	select icmsaccountnumber
	, svc_disconnectdate as discon_date
	--, sum(case when service_status <> 'Disconnected' then 1 else 0 end) as svc_cnt_not_discon
	--, max(svc_disconnectdate) as discon_date
	from {{ source('pldt_base','home_kenan_service_snapshot') }}
	where load_date = '{{max_date}}'
	qualify row_number() over (partition by icmsaccountnumber order by svc_disconnectdate desc nulls first)=1
	--group by 1
),
dsl_discon_data as (
	select icmsaccountnumber
	, count(*) as svc_count
	, sum(case when service_status = 'Disconnected' then 1 else 0 end) as discon_svc_cnt
	, min(svc_activedate) as activ_date
	, max(svc_disconnectdate) as discon_date
	from {{ source('pldt_base','home_kenan_service_snapshot') }}
	where load_date = '{{max_date}}'
	and service_type = 'PLDT-Group: DSL'
	group by 1
),
iptv_discon_data as (
	select icmsaccountnumber
	, count(*) as svc_count
	, sum(case when service_status = 'Disconnected' then 1 else 0 end) as discon_svc_cnt
	, min(svc_activedate) as activ_date
	, max(svc_disconnectdate) as discon_date
	from {{ source('pldt_base','home_kenan_service_snapshot') }}
	where load_date = '{{max_date}}'
	and service_type = 'PLDT-IP TV'
	group by 1
)
select a.icmsaccountnumber
, a.activation_date
, b.discon_date
, c.activ_date as data_activ_date
, d.activ_date as iptv_activ_date
--, case when b.svc_cnt_not_discon = 0 then b.discon_date else null end as acct_discon_date
, case when c.svc_count = c.discon_svc_cnt then c.discon_date else null end as data_discon_date
, case when d.svc_count = d.discon_svc_cnt then d.discon_date else null end as iptv_discon_date
from activation_data a
left join discon_data b
on a.icmsaccountnumber = b.icmsaccountnumber
left join dsl_discon_data c
on a.icmsaccountnumber = c.icmsaccountnumber
left join iptv_discon_data d
on a.icmsaccountnumber = d.icmsaccountnumber
