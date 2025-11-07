select cbr_number
, account_no
, cast(substring(uniq_id from 1 for position('_' in uniq_id) - 1) as bigint) as advisory_no2
, fault_creation as txn_dt
, uploaded_filename as filename
from {{ source('pldt_base','home_outage_cxsurv_eswup_cares_portal') }}