with closed_so_stg_data as (
    select sero_serv_id
    , sero_ordt_type                                           
	, sero_statusdate
    , sero_completion_date                                        
	, sero_sert_abbreviation
    , sero_sped_abbreviation
    from {{ source('pldt_base', 'home_clarity_closed_so') }}
),
clarity_svc_kenan_acct_map_ref as (
    select acct_no
    , subscr_no
    , clarity_service_id
    , svc_activedate
    , svc_disconnectdate
    from {{ ref('stg_home_kenan_clarity_service_id_map') }}
)
select a.sero_serv_id
, a.sero_ordt_type                                             
, a.sero_statusdate
, a.sero_completion_date                                         
, a.sero_sert_abbreviation
, a.sero_sped_abbreviation                                
, b.acct_no
, b.subscr_no
from closed_so_stg_data a
left join clarity_svc_kenan_acct_map_ref b
on b.clarity_service_id = a.sero_serv_id                                        
and a.sero_completion_date >= b.svc_activedate                                  
and a.sero_completion_date <= b.svc_disconnectdate