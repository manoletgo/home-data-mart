with max_load_date_cte as (
    select max(load_date) as max_load_date
    from {{ source('pldt_base', 'kenan_clarity_service_id_map') }}
)
select accountnumber as acct_no, subscr_no, clarity_service_id                                 
, TO_CHAR(                             
    CAST(                                 
    substring(svc_activedate from 1 for 7) ||                                    
    case when cast(substring(svc_activedate from 8 for 2) as int) <= 24                                                                                           
    then '20' || substring(svc_activedate from 8 for 2)                                                                                                          
    else '19' || substring(svc_activedate from 8 for 2)                                                                                                          
    end                                 
    AS DATE FORMAT 'DD-MMM-YYYY')                                                
    , 'YYYY-MM-DD'
) as svc_activedate                                            
, TO_CHAR(                             
    CAST(                                 
    substring(svc_disconnectdate from 1 for 7) ||                                                                                                                 
    case when cast(substring(svc_disconnectdate from 8 for 2) as int) = 99                                                                                        
    then '20' || substring(svc_disconnectdate from 8 for 2)                                                                                                      
    when cast(substring(svc_disconnectdate from 8 for 2) as int) <= 24                                                                                           
    then '20' || substring(svc_disconnectdate from 8 for 2)                                                                                                      
    else '19' || substring(svc_disconnectdate from 8 for 2)                                                                                                      
    end                                 
    AS DATE FORMAT 'DD-MMM-YYYY')                                                
    , 'YYYY-MM-DD'
) as svc_disconnectdate                                        
from {{ source('pldt_base', 'kenan_clarity_service_id_map') }}
where load_date = (select max_load_date from max_load_date_cte)
