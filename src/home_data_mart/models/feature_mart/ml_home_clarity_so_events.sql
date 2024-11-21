{% set so_types = ['MODIFY BAR'
		,'CREATE BUNDLE'
		,'MODIFY FEATURE'
		,'CREATE BK BDL'
		,'MODIFY SPEED'
		,'MODIFY PLAN'
		,'RESUME'
		,'RELOC BUNDLE'
		,'CREATE'
		,'MODIFY ATTRIBUT'
		,'MODIFY NWUP BDL'
		,'MODIFY OSP']
%}

select external_id, statement_mo
{% for so_typ in so_types %}
{% set col_name = so_typ.lower()|replace(' ', '_') %}
, SUM(case 
    when sero_ordt_type = '{{ so_typ }}' 
    then 1 else 0 end) as {{ col_name }}_count
{% endfor %}
from {{ ref('ml_home_subs_framework') }} a
left join {{ ref('int_home_clarity_closed_so') }} b
on a.external_id = b.acct_no
and a.cutoff_start <= b.sero_statusdate
and a.cutoff_end >= b.sero_statusdate
group by 1, 2