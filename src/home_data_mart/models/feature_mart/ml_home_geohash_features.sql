select a.icmsaccountnumber as external_id, a.geohash
, coalesce(b.home_churn_rate, c.home_churn_rate) as home_churn_rate
, coalesce(b.home_subs_count, c.home_subs_count) as home_subs_count
, coalesce(b.high_value_factor_score, c.high_value_factor_score) as high_value_factor_score
, coalesce(b.hv_percentile_rank, c.hv_percentile_rank) as hv_percentile_rank
, coalesce(b.mean_life_span_mo, c.mean_life_span_mo) as mean_life_span_mo
, coalesce(b.mean_life_span_percentile_rank, c.mean_life_span_percentile_rank) as mean_life_span_percentile_rank
, coalesce(b.affluent_residence_index, c.affluent_residence_index) as affluent_residence_index
, coalesce(b.large_dense_commercial_index, c.large_dense_commercial_index) as large_dense_commercial_index
from (
	select * from
	{{ ref('stg_home_kenan_service') }}
	qualify row_number() over (partition by icmsaccountnumber order by disconnect_mo desc nulls first)=1
	) a
left join (
	select geohash
	, home_churn_rate
	, home_subs_count
	, high_value_factor_score
	, hv_percentile_rank
	, mean_life_span_mo
	, mean_life_span_percentile_rank
	, affluent_residence_index
	, large_dense_commercial_index
	from {{ source('pldt_temp','ml_prepaid_geohash_profile') }}
) b
on a.geohash = b.geohash
left join (
    select median(home_churn_rate) as home_churn_rate 
    , median(home_subs_count) as home_subs_count 
    , median(high_value_factor_score) as high_value_factor_score 
	, median(hv_percentile_rank) as hv_percentile_rank
	, median(mean_life_span_mo) as mean_life_span_mo
	, median(mean_life_span_percentile_rank) as mean_life_span_percentile_rank
	, median(affluent_residence_index) as affluent_residence_index
	, median(large_dense_commercial_index) as large_dense_commercial_index
    from {{ source('pldt_temp','ml_prepaid_geohash_profile') }}
) c
on 1 = 1