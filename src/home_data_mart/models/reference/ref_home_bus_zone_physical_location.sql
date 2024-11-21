with location_stg_data as (
    select pa_barangay, pa_city, pa_province, bus_zone, count(*) as inst_cnt 
	from {{ ref('stg_home_svc_physical_location') }}
	group by 1, 2, 3, 4
)
select * from location_stg_data
qualify row_number() over (partition by pa_barangay, pa_city, pa_province order by inst_cnt desc) = 1