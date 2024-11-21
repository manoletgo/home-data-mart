with ssopr_modify_stg_data as (
    select accountnumber, report_mo, movement, total_in, total_out
    from {{ ref('stg_home_ssopr_posted_modify') }}
),
acct_wdp_stg_data as (
    select accountnumber, statement_mo, wired_data_plan, voice_plan 
    from {{ ref('stg_home_acct_wdp') }}
)
select a.accountnumber, a.statement_mo, b.movement, total_in-total_out as movement_msf
from acct_wdp_stg_data a
left join ssopr_modify_stg_data b
on a.accountnumber = b.accountnumber
and a.statement_mo = b.report_mo