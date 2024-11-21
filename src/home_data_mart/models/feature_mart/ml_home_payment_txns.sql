with payment_stg_data as (
    select accountno
    , ADD_MONTHS(cast(statement_date as date format 'YYYY-MM-DD'), -1) as statement_date
    , paymenttransdate
    , paymentamount
    from {{ source('pldt_base','home_bill_payment') }}
)
select external_id, statement_mo
, coalesce(count(paymentamount), 0) as payment_count
, coalesce(avg(paymentamount), 0) as avg_payment_amount
, avg(paymenttransdate-statement_date) as avg_days_bw_soa_start_and_pymt_dt
, max(paymenttransdate-statement_date) as max_days_bw_soa_start_and_pymt_dt
, min(paymenttransdate-statement_date) as min_days_bw_soa_start_and_pymt_dt
from {{ ref('ml_home_subs_framework') }} a
left join payment_stg_data b
on a.external_id = b.accountno
and a.cutoff_start <= b.paymenttransdate
and a.cutoff_end >= b.paymenttransdate
group by 1, 2