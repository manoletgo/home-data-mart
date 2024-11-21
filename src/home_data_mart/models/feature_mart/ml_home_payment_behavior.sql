with bill_invoice_payment_stg_data as (
    select a.external_id
    , a.statement_mo
    , b.statement_mo as b_statement_mo
    , a.cutoff_end as cutoff_payment_date
    , b.current_charges
    , b.is_suspended
    , case when b.statement_date + b.days_till_payment > cutoff_payment_date then null
            else b.days_till_payment end as days_till_payment -- ensure days_till_payment does not exceed the payment threshold date to avoid data leakage
    from (
        select external_id, statement_start, statement_end, cutoff_end, statement_mo
        from {{ ref('ml_home_subs_framework') }}
    ) a
    left join (
        select external_id
        , statement_date
        , statement_mo
        , current_charges
        , days_till_payment
        , valid_cum_paymentamount
        , is_suspended 
        from {{ ref('int_home_bill_invoice_payment') }}
    ) b
    on a.external_id = b.external_id
    and a.statement_mo >= b.statement_mo
),
aggregated_stg_data as (
    select external_id
    , statement_mo
    , days_till_payment
    , current_charges
    , case when row_number() over (partition by external_id, statement_mo order by b_statement_mo desc) = 1 then is_suspended else null end as is_suspended
    , avg(days_till_payment) over (partition by external_id, statement_mo) as avg_days_till_payment
    , avg(current_charges) over (partition by external_id, statement_mo) as avg_current_charges
    , case when row_number() over (partition by external_id, statement_mo order by b_statement_mo desc) = 1 then days_till_payment else null end as final_dtp 
    , case when row_number() over (partition by external_id, statement_mo order by b_statement_mo desc) = 2 then days_till_payment else null end as penult_dtp
    , case when row_number() over (partition by external_id, statement_mo order by b_statement_mo desc) = 3 then days_till_payment else null end as antepenult_dtp
    , case when row_number() over (partition by external_id, statement_mo order by b_statement_mo desc) = 4 then days_till_payment else null end as preantepenult_dtp
    from bill_invoice_payment_stg_data
)
select external_id
, statement_mo
, coalesce(avg_days_till_payment, 999) as avg_days_till_payment
, coalesce(avg(is_suspended), 1) as is_suspended 
, coalesce(avg(abs(days_till_payment - avg_days_till_payment)), 999) as mad_days_till_payment --mean absolute deviation
, coalesce(avg(abs(current_charges - avg_current_charges)), 999) as mad_current_charges --mean absolute deviation
, count(*) as num_months
, avg(final_dtp) as final_dtp 
, avg(penult_dtp) as penult_dtp 
from aggregated_stg_data
group by 1, 2, 3

