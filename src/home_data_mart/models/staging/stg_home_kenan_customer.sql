select cast(icmsaccountnumber as bigint) as icmsaccountnumber
, kenancustomernumber
, lastname
, firstname
, middlename
, cellularphone
, billingaddress1
, billingaddress2
, billingaddress3
, bill_city
, case when REGEXP_SIMILAR(SUBSTRING(date_create FROM 1 FOR 1), '[0-9]') = 1
		then 
			TO_CHAR( 
			CAST(                                 
			   substring(date_create from 1 for 7) ||                                                                                                                 
			   case when cast(substring(date_create from 8 for 2) as int) <= 24                                                                                           
			    then '20' || substring(date_create from 8 for 2)                                                                                                      
			    else '19' || substring(date_create from 8 for 2)                                                                                                      
			    end                                 
			   AS DATE FORMAT 'DD-MMM-YYYY')                                                
			   , 'YYYY-MM-DD')
		else null
		end as activation_date
, account_status
, customer_class
, customer_subtype
from {{ source('pldt_temp', 'rce_home_kenan_customer_snapshot_stg') }}