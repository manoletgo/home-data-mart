/* with service_stg_data as (
    select icmsaccountnumber, regexp_substr(telephonenumber, '^[0-9]+') as telephonenumber
    , svc_activedate
    , svc_disconnectdate - interval '1' day as svc_disconnectdate 
    from {{ source('pldt_base', 'home_kenan_service_snapshot') }}
    where regexp_substr(telephonenumber, '^[0-9]+') is not null
    and not regexp_substr(telephonenumber, '^[0-9]+') = '0'
)
select icmsaccountnumber, telephonenumber
, min(svc_activedate) as svc_activedate
, max(svc_disconnectdate) as svc_disconnectdate
from service_stg_data a
group by 1, 2 */

select icmsaccountnumber
, service_id as telephonenumber
, activation_mo as svc_activedate
, disconnect_mo as svc_disconnectdate
from {{ ref('stg_home_kenan_service') }}
where regexp_substr(service_id, '^[0-9]+') is not null
and not regexp_substr(service_id, '^[0-9]+') = '0'