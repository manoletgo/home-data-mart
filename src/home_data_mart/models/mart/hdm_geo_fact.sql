with bill_invoice_stg_data as (
    select a.external_id
    , a.statement_mo
    , a.first_billing
    , a.last_billing
    , coalesce(b.bus_zone, a.bus_zone) as bus_zone
    , b.pa_barangay
    , b.pa_city
    , b.pa_province
    from {{ ref('int_home_bill_invoice') }} a
    left join {{ ref('ref_home_svc_physical_location') }} b
    on a.external_id = b.icmsaccountnumber
),
lau_stats_ref_data as (
    select pa_city, pa_province
    , home_share_q4_2024
	, converge_share_q4_2024
	, globe_share_q4_2024
	, total_share_q4_2024
    , home_share_q2_2024
	, converge_share_q2_2024
	, globe_share_q2_2024
	, total_share_q2_2024
	, home_share_q4_2023
	, converge_share_q4_2023
	, globe_share_q4_2023
	, total_share_q4_2023
	, home_share_q2_2023
	, converge_share_q2_2023
	, globe_share_q2_2023
	, total_share_q2_2023
    , feis_2023
    from {{ source('pldt_temp','pldt_home_qos_zone_stats') }}
    qualify row_number() over (
        partition by pa_city, pa_province
        order by pop desc
    ) = 1
),
aggregated_data as (
    select a.statement_mo as report_mo
    , a.bus_zone
    , a.pa_barangay
    , a.pa_city
    , a.pa_province
    , count(*) as subs_count
    , sum(a.first_billing) as first_billing_count
    , sum(a.last_billing) as last_billing_count
    from bill_invoice_stg_data a
    group by 1, 2, 3, 4, 5
),
output_data as (
    select a.report_mo
    , a.bus_zone
    , a.pa_barangay
    , a.pa_city
    , a.pa_province
    , a.subs_count
    , a.first_billing_count
    , a.last_billing_count
    , case when a.report_mo <= DATE '2023-06-01' then home_share_q2_2023
            when a.report_mo <= DATE '2023-12-01' then home_share_q4_2023
            when a.report_mo <= DATE '2024-06-01' then home_share_q2_2024
            else home_share_q4_2024 end as home_share
    , case when a.report_mo <= DATE '2023-06-01' then converge_share_q2_2023
            when a.report_mo <= DATE '2023-12-01' then converge_share_q4_2023
            when a.report_mo <= DATE '2024-06-01' then converge_share_q2_2024
            else converge_share_q4_2024 end as converge_share
    , case when a.report_mo <= DATE '2023-06-01' then globe_share_q2_2023
            when a.report_mo <= DATE '2023-12-01' then globe_share_q4_2023
            when a.report_mo <= DATE '2024-06-01' then globe_share_q2_2024
            else globe_share_q4_2024 end as globe_share
    , feis_2023 as feis
    from aggregated_data a
    left join lau_stats_ref_data b
    on a.pa_city = b.pa_city
    and a.pa_province = b.pa_province
)
select * from output_data