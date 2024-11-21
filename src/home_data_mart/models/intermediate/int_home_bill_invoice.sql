with min_max_statement_mo_ref as (
    select min(statement_mo) as min_statement_mo
    , max(statement_mo) as max_statement_mo
    from {{ ref('stg_home_bill_invoice') }}
),
invoice_stg_data as (
    select a.*
	, case when 
        (closing_balnc <= 200) or 
        (
            ((closing_balnc + coalesce(lead_billed_payments, 0)) <= 200) and 
            (coalesce(lead_last_payment_date, cast('2099-12-31' as date format 'YYYY-MM-DD')) < ck_date)
        )
        or (statement_mo = (select max_statement_mo from min_max_statement_mo_ref))
        then 0 else 1 end as ck_event
    , sum(1-no_charges) over (partition by external_id order by statement_date desc ROWS UNBOUNDED PRECEDING) as is_charges_cum
    from {{ ref('stg_home_bill_invoice') }} a
)
select a.* 
, case when row_number() over (partition by external_id order by statement_date asc) = 1
        and statement_mo <> (select min_statement_mo from min_max_statement_mo_ref)
        then 1 else 0 end as first_billing
, case when row_number() over (partition by a.external_id order by a.statement_date desc) = 1 
        and statement_mo <> (select max_statement_mo from min_max_statement_mo_ref)
        then 1 else 0 end as last_billing
, case when current_charges <= 200 then 1 else 0 end as is_suspended
from invoice_stg_data a
where is_charges_cum > 0