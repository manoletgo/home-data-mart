{% set feature_window_months = get_feature_window_months() %}
{% set feature_start = get_feature_start_month() %}
{% set feature_end = get_feature_end_month() %}
{% do log("INFO: Feature Months set between " ~ feature_start ~ " and " ~ feature_end, info=True) %}
{% do log("INFO: Feature Window Months set to " ~ feature_window_months, info=True) %}

with min_max_statement_mo_ref as (
    select min(statement_mo) as min_statement_mo
    , max(statement_mo) as max_statement_mo
    from {{ ref('int_home_bill_invoice') }}
),
framework_data as (
    select external_id, statement_start, statement_end
    , statement_mo - interval '{{ feature_window_months }}' month as cutoff_start
    --, statement_start as cutoff_end
    , ADD_MONTHS(statement_mo, 1) - INTERVAL '1' day as cutoff_end
    , statement_mo
    , case when row_number() over (partition by a.external_id order by a.statement_date asc) = 1
            and a.statement_mo <> (select min_statement_mo from min_max_statement_mo_ref)
            then 1 else 0 end as first_billing
    , case when row_number() over (partition by a.external_id order by a.statement_date desc) = 1 
            and a.statement_mo <> (select max_statement_mo from min_max_statement_mo_ref)
            then 1 else 0 end as last_billing
    , MONTHS_BETWEEN(a.statement_date, cast(c.activation_date as date)) as tenure
    , b.bus_zone
    , b.pa_barangay
    , b.pa_city
    , b.pa_province
    , c.activation_date
    , a.beginning_balnc
    , a.billed_payments
    , a.missed_payment
    , a.no_charges
    , a.closing_balnc
    , a.current_charges
    from {{ ref('int_home_bill_invoice') }} a
    left join {{ ref('ref_home_svc_physical_location') }} b
    on a.external_id = b.icmsaccountnumber
    left join {{ ref('ref_home_acct_activation') }} c
    on a.external_id = c.icmsaccountnumber
)
select * from framework_data
where statement_mo between {{ feature_start }} and {{ feature_end }}