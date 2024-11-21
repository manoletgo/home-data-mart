with acct_stg_data as (
    select icmsaccountnumber
    , cast(activation_date as date) as activation_date
    from {{ ref('stg_home_kenan_customer') }} a
    where activation_date is not null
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
)
select coalesce(icmsaccountnumber, external_id) as icmsaccountnumber
, coalesce(a.activation_date, b.activation_date) as activation_date
from acct_stg_data a
full outer join fallout_subs_base b
on a.icmsaccountnumber = b.external_id