with negative_data as (
	select * 
    from {{ ref('ml_home_all_features') }}
	where is_churned_after_5mo = 0
	and is_churned_after_4mo = 0
	and is_churned_after_3mo = 0
	AND is_churned_after_2mo = 0
	AND is_churned_after_1mo = 0 
	and statement_mo between '2024-01-01' and '2024-05-01'
	and bus_zone in (
		'PASIG-PATEROS-TAGUIG'
		,'PASIG/NEW PASIG'
		,'PASAY/TAMBO'
		,'SO. PARANAQUE'
		,'NO. PARANAQUE/SO. TAGUIG'
		,'TARLAC'
	)
    and tenure > 3
	sample 50000
),
positive_data as (
	select * 
    from {{ ref('ml_home_all_features') }}
	where is_churned_after_5mo = 1
	and is_churned_after_4mo = 0
	and is_churned_after_3mo = 0
	AND is_churned_after_2mo = 0
	AND is_churned_after_1mo = 0
	and bus_zone in (
		'PASIG-PATEROS-TAGUIG'
		,'PASIG/NEW PASIG'
		,'PASAY/TAMBO'
		,'SO. PARANAQUE'
		,'NO. PARANAQUE/SO. TAGUIG'
		,'TARLAC'
	)
	and statement_mo between '2024-01-01' and '2024-05-01'
    and tenure > 3
),
output_data as (
	select * from negative_data
	union all
	select * from positive_data
)
select *
from output_data