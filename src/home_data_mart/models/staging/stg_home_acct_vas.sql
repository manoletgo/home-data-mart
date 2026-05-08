with billed_rev_stg_data as (
    select a.*
    , case when lower(component_jurisdiction) like '%monthly service fee%'
    or lower(component_jurisdiction) like '%plan%'
    or lower(component_jurisdiction) like '%device%'
    or lower(component_jurisdiction) like '%bundle%'
    or lower(component_jurisdiction) like '%unit%' then 1 else 0 end as msf_component
    , case when lower(component_jurisdiction) like '%speedboost%' 
            or lower(component_jurisdiction) like '%speed add-on%'
            then 1 else 0 end as speedboost
    , case when lower(component_jurisdiction) like '%speed add-on php50%'
            then 1 else 0 end as speedboost_50
    , case when lower(component_jurisdiction) like '%speed add-on php100%'
            then 1 else 0 end as speedboost_100
    , case when lower(component_jurisdiction) like '%speed add-on php500%'
            then 1 else 0 end as speedboost_500
    , case when lower(component_jurisdiction) like '%mesh%' then 1 else 0 end as mesh
    , case when lower(component_jurisdiction) like '%installation%' then 1 else 0 end as installation
    , case when lower(component_jurisdiction) like '%extension%' then 1 else 0 end as extension
    , case when lower(component_jurisdiction) like '%add on-push%' then 1 else 0 end as add_on_push_button
    , case when lower(component_jurisdiction) like '%lock%' or lower(wired_data_plan) like '%lock%' then 1 else 0 end as lock_in_contract
    , case when lower(component_jurisdiction) like '%call%' then 1 else 0 end as call_features
    , case when lower(component_jurisdiction) like '%plp%' then 1 else 0 end as svc_plp
    , case when lower(component_jurisdiction) like '%idd%' or lower(component_jurisdiction) like '%international%' then 1 else 0 end as idd_features
    , case when lower(component_jurisdiction) like '%msme%' or
                lower(component_jurisdiction) like '%kaasenso%' or
                lower(component_jurisdiction) like '%enterprise%' or
                lower(component_jurisdiction) like '%negosyo%' or
                lower(component_jurisdiction) like '%business%'
            then 1 else 0 end as business_features
    , case when lower(vas_subscription) <> '' then 1 else 0 end as vas
    , case when lower(vas_subscription) like '%android_tv%' then 1 else 0 end as vas_android_tv
    --, case when lower(vas_subscription) like '%%' then 1 else 0 end as vas
    , case when lower(vas_subscription) = 'cignal' and not lower(component_jurisdiction) like '%ftth%' then 1 else 0 end as vas_cignal
    , case when lower(vas_subscription) = 'cignal' and lower(component_jurisdiction) like '%ftth%' then 1 else 0 end as vas_cignal_ftth
    , case when lower(vas_subscription) = 'cignal_ala_carte' then 1 else 0 end as vas_cignal_ala_carte
    , case when lower(vas_subscription) like '%call all%' then 1 else 0 end as vas_call_all 
    , case when (lower(vas_subscription) like '%wifi%' or lower(component_jurisdiction) like '%mesh%') then 1 else 0 end as vas_wifi_mesh -- and not lower(vas_subscription) like '%pocket wifi%'
    , case when lower(vas_subscription) like '%telpad%' then 1 else 0 end as vas_telpad 
    , case when lower(vas_subscription) like '%regine%' then 1 else 0 end as vas_regine
    , case when lower(vas_subscription) like '%famcam%' or lower(vas_subscription) like '%eufycam%' then 1 else 0 end as vas_famcam
    from {{ source('pldt_base','home_billed_rev') }} a
    --where component_jurisdiction in (
    --'*Monthly Service Fee (Voice)'
    --,'*Monthly Service Fee (Data)'
    --)
),
data_out as (
    select accountnumber
    , trunc(statement_date, 'month') as statement_mo
    , sum(mrc) * 1.12 as msf
    , case when sum(speedboost) > 0 then 1 else 0 end as speedboost
    , case when sum(speedboost_50) > 0 then 1 else 0 end as speedboost_50
    , case when sum(speedboost_100) > 0 then 1 else 0 end as speedboost_100
    , case when sum(speedboost_500) > 0 then 1 else 0 end as speedboost_500
    , case when sum(mesh) > 0 then 1 else 0 end as mesh
    , case when sum(installation) > 0 then 1 else 0 end as installation
    , case when sum(extension) > 0 then 1 else 0 end as extension
    , case when sum(add_on_push_button) > 0 then 1 else 0 end as add_on_push_button
    , case when sum(lock_in_contract) > 0 then 1 else 0 end as lock_in_contract
    , case when sum(call_features) > 0 then 1 else 0 end as call_features
    , case when sum(svc_plp) > 0 then 1 else 0 end as svc_plp
    , case when sum(idd_features) > 0 then 1 else 0 end as idd_features
    , case when sum(business_features) > 0 then 1 else 0 end as business_features
    , case when sum(vas) > 0 then 1 else 0 end as vas
    , case when sum(vas_android_tv) > 0 then 1 else 0 end as vas_android_tv
    , case when sum(vas_cignal) > 0 then 1 else 0 end as vas_cignal
    , case when sum(vas_cignal_ftth) > 0 then 1 else 0 end as vas_cignal_ftth
    , case when sum(vas_cignal_ala_carte) > 0 then 1 else 0 end as vas_cignal_ala_carte
    , case when sum(vas_call_all) > 0 then 1 else 0 end as vas_call_all
    , case when sum(vas_wifi_mesh) > 0 then 1 else 0 end as vas_wifi_mesh
    , case when sum(vas_telpad) > 0 then 1 else 0 end as vas_telpad
    , case when sum(vas_regine) > 0 then 1 else 0 end as vas_regine
    , case when sum(vas_famcam) > 0 then 1 else 0 end as vas_famcam
    from billed_rev_stg_data
    group by 1, 2
)
select * from data_out