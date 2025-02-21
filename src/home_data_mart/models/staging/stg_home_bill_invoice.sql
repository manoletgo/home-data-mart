with invoice_data as (
	select a.*
	, row_number() over (partition by external_id, statement_mo order by statement_date) as rn_asc
	, row_number() over (partition by external_id, statement_mo order by statement_date desc) as rn_desc
	from
		(select external_id 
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
	    from pldt_base.home_bill_invoice
	    qualify row_number() over (partition by external_id, statement_date order by statement_date) = 1) a
),
merged_data as (
	select external_id
	, statement_mo
	, max(statement_date) as statement_date
	, max(last_payment_date) as last_payment_date
	, max(case when rn_asc = 1 then beginning_balnc end) as beginning_balnc
	, sum(billed_payments) as billed_payments
	, sum(rentals) as rentals 
    , sum(nrc_amount) as nrc_amount 
    , max(case when rn_desc = 1 then closing_balnc end) as closing_balnc
    , sum(total_tax) as total_tax 
    , sum(current_charges) as current_charges 
    , sum(billed_adjustment) as billed_adjustment 
    , max(case when rn_desc = 1 then bus_zone end) as bus_zone
	from invoice_data
	group by 1,2
)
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
from merged_data