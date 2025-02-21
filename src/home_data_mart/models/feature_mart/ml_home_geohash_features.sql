select a.icmsaccountnumber as external_id, a.geohash
, coalesce(b.home_churn_rate, c.home_churn_rate) as home_churn_rate
, coalesce(b.home_subs_count, c.home_subs_count) as home_subs_count
, coalesce(b.high_value_factor_score, c.high_value_factor_score) as high_value_factor_score
from {{ source('pldt_temp','fsg_home_subs_base_status_20250206') }} a
left join (
	select geohash
	, home_churn_rate
	, home_subs_count
	, high_value_factor_score
	from {{ source('pldt_temp','ml_prepaid_geohash_profile') }}
) b
on a.geohash = b.geohash
left join (
    select median(home_churn_rate) as home_churn_rate 
    , median(home_subs_count) as home_subs_count 
    , median(high_value_factor_score) as high_value_factor_score 
    from {{ source('pldt_temp','ml_prepaid_geohash_profile') }}
) c
on 1 = 1