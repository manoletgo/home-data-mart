select external_id, statement_date
, statement_date as statement_start
, lead(statement_date, 1, null) over (partition by external_id order by statement_date) - 1 as statement_end
, last_payment_date, statement_mo, beginning_balnc, billed_payments
, case when beginning_balnc + billed_payments + billed_adjustment > 200 then 1 else 0 end as missed_payment
, case when current_charges = 0 then 1 else 0 end as no_charges
, statement_end + 7 as ck_date -- changing back to 7 days from 29 days -- 2024-06-18
, lead(last_payment_date, 1, null) over (partition by external_id order by statement_date) as lead_last_payment_date
, lead(billed_payments, 1, null) over (partition by external_id order by statement_date) as lead_billed_payments
, rentals, nrc_amount, closing_balnc, total_tax, current_charges, billed_adjustment
, case when bus_zone like '%LAS PI%' then 'LAS PINAS/PAMPLONA'
    when bus_zone like '%NO. PARA%' then 'NO. PARANAQUE/SO. TAGUIG'
    when bus_zone like '%SO. PARA%' then 'SO. PARANAQUE'
    else bus_zone end as bus_zone
from (
    select external_id 
    , statement_date
    , ADD_MONTHS(TO_CHAR(CAST(last_payment_date AS DATE FORMAT 'YY/MM/DD'), 'YYYY-MM-DD'), 100 * 12) as last_payment_date
    , cast(substring(cast(cast(statement_date as date format 'YYYY-MM-DD') as varchar(10)) from 1 for 7) || '-01' as date format 'YYYY-MM-DD') as statement_mo
    , beginning_balnc
    , billed_payments
    , rentals
    , nrc_amount
    , closing_balnc
    , total_tax
    , current_charges
    , billed_adjustment
    , bus_zone
    from {{ source('pldt_base', 'home_bill_invoice') }}
    qualify row_number() over (partition by external_id, statement_date order by statement_date) = 1
) a