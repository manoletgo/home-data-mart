select a.icmsaccountnumber
, a.bus_zone
, b.pa_barangay
, b.pa_city
, b.pa_province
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
    , pa_barangay
    , pa_city
    , pa_province
    from {{ source('pldt_base','home_kenan_service_snapshot') }}
    where pa_barangay <> ''
    and service_type in ('PLDT-Group: Main Services', 'PLDT-Group: DSL')
    qualify row_number() over (partition by icmsaccountnumber order by service_type, svc_disconnectdate desc nulls first)=1) b
    -- row number = 1 means that physical location to be used is data (ie DSL) and active service (disconnect date is null)
    -- as they are first in order of precedence
    --qualify row_number() over (partition by icmsaccountnumber order by service_type desc, svc_disconnectdate)=1) b
on a.icmsaccountnumber = b.icmsaccountnumber