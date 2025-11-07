{% set table_schema = "pldt_base" %}
{% set table_name = "home_kenan_service_snapshot" %}
{% set date_field = "load_date" %}
{% set max_date = get_max_date((table_schema, table_name), date_field, 'source') %}

with raw_data as (
    select a.*
    , b.geohash
    from
    (select icmsaccountnumber
    , telephonenumber as service_id
    , physical_address
    , pa_barangay
    , pa_city
    , pa_province
    , trunc(svc_activedate, 'month') as activation_mo
    , trunc(svc_disconnectdate, 'month') as disconnect_mo
    , service_status
    , load_date
    from {{ source('pldt_base', 'home_kenan_service_snapshot') }}
    where load_date = '{{max_date}}') a
    left join (
        select physical_address, geohash 
        from {{ source('pldt_temp','physical_address_geohash') }}
    ) b
    on a.physical_address = b.physical_address
),
activation as (
    select icmsaccountnumber
    , service_id
    , physical_address
    , pa_barangay
    , pa_city
    , pa_province
    , geohash
    , trunc(activation_mo, 'month') as activation_mo 
    , load_date
    from raw_data
    qualify row_number() over (partition by icmsaccountnumber, service_id order by activation_mo)=1
),
disconnection as (
    select a.icmsaccountnumber
    , a.service_id
    , a.svc_cnt
    , coalesce(b.discon_svc_cnt, 0) as discon_svc_cnt
    , b.disconnect_mo
    from
        (select icmsaccountnumber
        , service_id
        , count(*) as svc_cnt
        from raw_data
        group by 1, 2) a
    left join 
        (select icmsaccountnumber
        , service_id
        , count(*) as discon_svc_cnt
        , max(disconnect_mo) as disconnect_mo 
        from raw_data
        where disconnect_mo is not null
        group by 1, 2) b
    on a.icmsaccountnumber = b.icmsaccountnumber
    and a.service_id = b.service_id
),
service_status as (
    select icmsaccountnumber
    , service_id
    , service_status 
    from raw_data
    qualify row_number() over (partition by icmsaccountnumber, service_id order by service_status) = 1
),
service_data as (
    select a.icmsaccountnumber
    , a.service_id
    , a.physical_address
    , a.pa_barangay
    , a.pa_city
    , a.pa_province
    , a.geohash
    , a.activation_mo
    , c.service_status
    , a.load_date
    , case when b.svc_cnt = b.discon_svc_cnt then b.disconnect_mo end as disconnect_mo
    from activation a
    left join disconnection b
    on a.icmsaccountnumber = b.icmsaccountnumber
    and a.service_id = b.service_id
    left join service_status c
    on a.icmsaccountnumber = c.icmsaccountnumber
    and a.service_id = c.service_id
)
select * from service_data