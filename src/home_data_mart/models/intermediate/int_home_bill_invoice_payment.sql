with bill_invoice_stg_data as (
    select external_id
    , statement_date
    , statement_mo
    , beginning_balnc
    , billed_payments
    , current_charges
    , closing_balnc
    , case when closing_balnc > 0 then statement_date -- if closing balance > 0 payments to be accounted are after the statement date
            when closing_balnc <= 0 and last_payment_date is not null then last_payment_date -- if closing balance is <= 0 payments to 
                                                                                             -- be accounted are before the statement date
                                                                                             -- ;specifically if last payment is not null
                                                                                             -- then we can account that last payment
            when closing_balnc <= 0 and last_payment_date is null then statement_date - interval '4' month -- if last payment is null, should
                                                                                                           -- look further, like 4 months back
        end as cutoff_start -- set start date for cutoff period within which payment txns are accounted for settling the closing balance
    , case when closing_balnc > 0 then -- if closing balance > 0 then we can take account of the lead billed payment if it covers the full 
                                       -- closing balance. if not, should look further, like 4 months
                case when lead_billed_payments*-1.0 >= closing_balnc then lead_last_payment_date else statement_date + interval '4' month end 
            when closing_balnc <= 0 then statement_date -- - interval '1' day
                        -- if closing balance <= 0 then the payment to be accounted is before the statement date
        end as cutoff_end -- set end date for cutoff period within which payment txns are accounted for settling the closing balance
    , lead_last_payment_date
    , first_billing
    , last_billing
    , is_suspended
    from {{ ref('int_home_bill_invoice') }}
),
payment_computation_stg_data as (
    select a.external_id
    , a.statement_date
    , a.statement_mo
    , a.beginning_balnc
    , a.billed_payments
    , a.current_charges
    , a.closing_balnc
    , a.cutoff_start
    , a.cutoff_end
    , b.paymenttransdate
    , b.paymentamount
    , case when a.closing_balnc > 0 then
            SUM(b.paymentamount) 
                    OVER (PARTITION BY a.external_id, a.statement_date 
                            ORDER BY b.paymenttransdate ASC ROWS UNBOUNDED PRECEDING) 
            when a.closing_balnc <= 0 then
                SUM(b.paymentamount) 
                    OVER (PARTITION BY a.external_id, a.statement_date 
                            ORDER BY b.paymenttransdate DESC ROWS UNBOUNDED PRECEDING)
            end as cum_paymentamount -- compute for cummulative payment to determine earliest or latest payment 
                                     -- that settled the positive or negative closing balance, respectively 
    , lead_last_payment_date
    , first_billing
    , last_billing
    , is_suspended
    from bill_invoice_stg_data a
    left join {{ source('pldt_base','home_bill_payment') }} b
    on a.external_id = b.accountno
    and a.cutoff_start <= b.paymenttransdate
    and a.cutoff_end >= b.paymenttransdate
),
payment_computation_stg_data_2 as (
    select a.*
    , paymenttransdate - statement_date as days_till_payment
    , sum(case when cum_paymentamount >= closing_balnc then 1 else 0 end) 
        over (partition by a.external_id, a.statement_date) as valid_cum_paymentamount
    from payment_computation_stg_data a
)
select *
from payment_computation_stg_data_2 a
where (valid_cum_paymentamount = 0) or (cum_paymentamount >= closing_balnc)
qualify case when closing_balnc > 0 then
                row_number() over (PARTITION BY external_id, statement_date ORDER BY paymenttransdate ASC)
            when closing_balnc <= 0 then
                row_number() over (PARTITION BY external_id, statement_date ORDER BY paymenttransdate DESC)
            end = 1