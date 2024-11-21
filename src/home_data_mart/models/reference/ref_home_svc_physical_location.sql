with location_data as (
    select a.icmsaccountnumber
        , b.bus_zone
        , a.pa_barangay
        , a.pa_city
        , a.pa_province
    from {{ ref('stg_home_svc_physical_location') }} a
    left join {{ ref('ref_home_bus_zone_physical_location') }} b
    on a.pa_barangay = b.pa_barangay
    and a.pa_city = b.pa_city
    and a.pa_province = b.pa_province
)
select * 
from location_data