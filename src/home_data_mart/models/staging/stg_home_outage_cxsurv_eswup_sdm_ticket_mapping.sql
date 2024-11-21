select cx_advisory_ref
, sdm_ticket
, case when REGEXP_INSTR(substring(cx_advisory_ref from 7 for 7), '^[0-9]{4}-[0-9]{2}') = 1
        then cast(substring(cx_advisory_ref from 7 for 7) || '-01' as date)
        else null
        end as advisory_yrmo
from {{ source('pldt_temp', 'home_outage_cxsurv_eswup_sdm_ticket_mapping') }}