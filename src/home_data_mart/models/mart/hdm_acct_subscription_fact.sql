with wdp_bundle_ref as ( ---- to determine if plan is bundled
    select wired_data_plan, avg(vas) as vas_rate
    from
    (
        select accountnumber, statement_mo, wired_data_plan, voice_plan
        from {{ ref('stg_home_acct_wdp') }}
    ) a
    left join (
        select accountnumber, statement_mo, vas 
        from {{ ref('stg_home_acct_vas') }}
    ) b
    on a.accountnumber = b.accountnumber
    and a.statement_mo = b.statement_mo
    group by 1
),
output_data as (
    select a.accountnumber, a.statement_mo, a.wired_data_plan, a.voice_plan 
    , a.msf_plan
    , case when vas_rate >= 0.7 or lower(a.wired_data_plan) like '%fiber plus%' then 1 else 0 end as is_wdp_bundled
    , a.data_speed_mbps
    , c.vas
    , c.vas_cignal
    , c.vas_cignal_ftth
    , c.vas_cignal_ala_carte
    , c.mesh
    , c.vas_wifi_mesh
    , c.vas_android_tv
    , c.vas_famcam
    , c.speedboost
    , c.speedboost_50, c.speedboost_100, c.speedboost_500
    , a.billed_charges
    from {{ ref('stg_home_acct_wdp') }} a
    left join wdp_bundle_ref b
    on a.wired_data_plan = b.wired_data_plan
    left join (
        select accountnumber, statement_mo
        , vas, vas_cignal_ftth, vas_cignal, vas_cignal_ala_carte
        , mesh, vas_wifi_mesh, vas_android_tv, vas_famcam
        , speedboost, speedboost_50, speedboost_100, speedboost_500
        from {{ ref('stg_home_acct_vas') }}
    ) c
    on a.accountnumber = c.accountnumber
    and a.statement_mo = c.statement_mo
)
select *
from output_data