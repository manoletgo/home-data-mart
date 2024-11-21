select tt_number
, sdt_number
, manifestation
, actual_outage_duration
, trouble_category
, reason_for_outage__rfo_
, cast(YEAR_ || '-' || MONTH_ || '-01' as date format 'YYYY-MMM-DD') as incident_yrmo
from {{ source('pldt_temp', 'home_msop_primary') }}