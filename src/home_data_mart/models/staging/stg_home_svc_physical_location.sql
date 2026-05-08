{% set table_schema = "pldt_base" %}
{% set table_name = "home_kenan_service_snapshot" %}
{% set date_field = "load_date" %}
{% set max_date = get_max_date((table_schema, table_name), date_field, 'source') %}

select a.icmsaccountnumber
, a.bus_zone
, b.pa_barangay
, b.pa_city
, b.pa_province
, b.physical_address
, c.geohash
, b.disconnect_mo
from
    (select external_id as icmsaccountnumber
    , bus_zone
    from {{ ref('stg_home_bill_invoice') }} a
    where bus_zone <> ''
    qualify row_number() over (partition by external_id order by statement_date desc) = 1
    ) a
left join
    (select icmsaccountnumber
    , service_type
    , trunc(svc_disconnectdate, 'month') as disconnect_mo
    , pa_barangay
    , pa_city
    , pa_province
    , physical_address
    from {{ source('pldt_base','home_kenan_service_snapshot') }}
    where pa_barangay <> ''
    and service_type in ('PLDT-Group: Main Services', 'PLDT-Group: DSL')
    and load_date = '{{max_date}}'
    qualify row_number() over (partition by icmsaccountnumber order by svc_disconnectdate desc nulls first, service_type)=1) b
    -- row number = 1 means that physical location to be used is data (ie DSL) and active service (disconnect date is null)
    -- as they are first in order of precedence
    --qualify row_number() over (partition by icmsaccountnumber order by service_type desc, svc_disconnectdate)=1) b
on a.icmsaccountnumber = b.icmsaccountnumber
left join 
    (select physical_address, geohash 
    from {{ source('pldt_temp','physical_address_geohash')}}) c
on b.physical_address = c.physical_address