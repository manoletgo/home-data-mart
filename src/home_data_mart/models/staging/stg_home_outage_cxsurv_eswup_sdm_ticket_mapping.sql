{% set regex_pattern = '([A-Z]{2,3}-\d{8}-\d{5})' %}

-- select cx_advisory_ref
-- , sdm_ticket
-- , case when REGEXP_INSTR(substring(cx_advisory_ref from 7 for 7), '^[0-9]{4}-[0-9]{2}') = 1
--         then cast(substring(cx_advisory_ref from 7 for 7) || '-01' as date)
--         else null
--         end as advisory_yrmo
-- from {{ source('pldt_temp', 'home_outage_cxsurv_eswup_sdm_ticket_mapping') }}

WITH RECURSIVE extracted AS (
    SELECT
        cx_advisory_ref,
        sdm_ticket,
        REGEXP_SUBSTR(sdm_ticket, '{{regex_pattern}}', 1, 1) AS matched_value,
        REGEXP_INSTR(sdm_ticket, '{{regex_pattern}}', 1, 1) AS start_pos,
        1 AS occurrence
    FROM
        {{ source('pldt_temp', 'rce_home_outage_cxsurv_eswup_masterfile_stg') }}
    UNION ALL
    SELECT
        cx_advisory_ref,
        sdm_ticket,
        REGEXP_SUBSTR(sdm_ticket, '{{regex_pattern}}', start_pos + LENGTH(matched_value), 1) AS matched_value,
        REGEXP_INSTR(sdm_ticket, '{{regex_pattern}}', start_pos + LENGTH(matched_value), 1) AS start_pos,
        occurrence + 1 AS occurrence
    FROM
        extracted
    WHERE
        matched_value IS NOT NULL
)
SELECT 
    cx_advisory_ref,
    matched_value as sdm_ticket
    , case when REGEXP_INSTR(substring(cx_advisory_ref from 7 for 7), '^[0-9]{4}-[0-9]{2}') = 1
        then cast(substring(cx_advisory_ref from 7 for 7) || '-01' as date)
        else null
        end as advisory_yrmo
FROM 
    extracted
WHERE 
    matched_value IS NOT NULL