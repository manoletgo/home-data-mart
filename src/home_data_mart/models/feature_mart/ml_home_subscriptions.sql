select a.external_id
, a.statement_mo
--, b.statement_mo as b_statement_mo
, b.wired_data_plan
, b.msf_plan
, coalesce(avg(b.billed_charges) over (partition by a.external_id, a.statement_mo), 0) as avg_billed_charges
, coalesce(b.voice_plan, 0) as voice_plan 
, coalesce(b.is_wdp_bundled, 0) as is_wdp_bundled 
, coalesce(max(b.vas) over (partition by a.external_id, a.statement_mo), 0) as vas_last_3mos
from
    (
        select external_id, statement_start, statement_end, cutoff_end, statement_mo
        from {{ ref('ml_home_subs_framework') }}
    ) a
left join
    (select accountnumber
    , statement_mo
    , wired_data_plan
    , voice_plan
    , msf_plan
    , is_wdp_bundled
    , vas
    , billed_charges
    from {{ ref('hdm_acct_subscription_fact') }} 
    where wired_data_plan <> ''
    ) b
on a.external_id = b.accountnumber
and a.statement_mo >= b.statement_mo
and a.statement_mo - interval '3' month < b.statement_mo
qualify row_number() over (partition by a.external_id, a.statement_mo order by b.statement_mo desc) = 1