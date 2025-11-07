select a.external_id
, a.statement_mo
--, b.statement_mo as b_statement_mo
, REGEXP_REPLACE(b.wired_data_plan, '- Voice', '- Data') as wired_data_plan
, b.msf_plan
, coalesce(avg(b.billed_charges) over (partition by a.external_id, a.statement_mo), 0) as avg_billed_charges
, coalesce(b.voice_plan, 0) as voice_plan 
, coalesce(b.is_wdp_bundled, 0) as is_wdp_bundled 
, coalesce(max(b.vas) over (partition by a.external_id, a.statement_mo), 0) as vas_last_3mos
, coalesce(b.vas_cignal, 0) as vas_cignal
, coalesce(b.vas_android_tv, 0) as vas_android_tv
, coalesce(b.vas_famcam, 0) as vas_famcam
, coalesce(b.speedboost, 0) as speedboost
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
    , case when vas_cignal > 0 or vas_cignal_ftth > 0 or vas_cignal_ala_carte > 0 then 1 else 0 end as vas_cignal
    , case when vas_android_tv > 0 then 1 else 0 end as vas_android_tv
    , case when vas_famcam > 0 then 1 else 0 end as vas_famcam
    , case when speedboost > 0 then 1 else 0 end as speedboost
    , billed_charges
    from {{ ref('hdm_acct_subscription_fact') }} 
    where wired_data_plan <> ''
    ) b
on a.external_id = b.accountnumber
and a.statement_mo >= b.statement_mo
and a.statement_mo - interval '3' month < b.statement_mo
qualify row_number() over (partition by a.external_id, a.statement_mo order by b.statement_mo desc) = 1