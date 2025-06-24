with location_data as (
    select a.icmsaccountnumber
        , b.bus_zone
        , a.pa_barangay
        , a.pa_city
        , a.pa_province
    from {{ ref('stg_home_svc_physical_location') }} a
    left join {{ ref('ref_home_bus_zone_physical_location') }} b
    --on a.pa_barangay = b.pa_barangay
    on a.pa_city = b.pa_city
    and a.pa_province = b.pa_province
),
modified_data as (
	select icmsaccountnumber
	, bus_zone
	, pa_barangay as pa_barangay_old 
	, case 
		when REGEXP_INSTR(pa_barangay, '^[A-Za-z]+\s*\d+') = 1 then REGEXP_SUBSTR(pa_barangay, '^[A-Za-z]+\s*\d+') -- known format is "BGY ....". if a number comes after the BGY, 
            --then the number may almost be enough to uniquely identify the barangay. any terms after the number may already be excluded
		when word_count >= 4 and CHAR_LENGTH(TRIM(last_term)) <= 4 then SUBSTRING(pa_barangay FROM 1 FOR CHAR_LENGTH(pa_barangay) - POSITION(' ' IN REVERSE(pa_barangay)))
            --trimming possible fillers or noise
		else pa_barangay end AS pa_barangay
	, pa_city, pa_province
	from
		(select icmsaccountnumber, bus_zone, pa_barangay, pa_city, pa_province
		, CASE 
	        WHEN TRIM(a.pa_barangay) = '' THEN 0  -- Handle empty strings
	        ELSE CHAR_LENGTH(TRIM(a.pa_barangay)) - CHAR_LENGTH(REGEXP_REPLACE(TRIM(a.pa_barangay), '\s+', '')) + 1
	    END AS word_count
	    , substring(a.pa_barangay from CHAR_LENGTH(a.pa_barangay) - POSITION(' ' IN REVERSE(a.pa_barangay)) + 2 for POSITION(' ' IN REVERSE(a.pa_barangay)) -1) as last_term
		from
			(select icmsaccountnumber
	        , bus_zone
	        , pa_barangay
	        , pa_city
	        , pa_province
			from location_data) a
		) a
)
select * 
from modified_data