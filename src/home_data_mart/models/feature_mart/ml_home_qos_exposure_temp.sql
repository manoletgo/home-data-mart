select *
from {{ source('pldt_temp', 'ml_home_qos_exposure_features_temp') }}