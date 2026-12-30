-- One row for each supplier on each contract in the report. Feeds the Contract Details page.
select
    lines.contract_number,
    names.supplier,
    lines.supplier_role,
    case when lines.is_local_business then 'Yes' else 'No' end as local_business,
    sum(lines.awarded) as awarded,
    sum(lines.paid)    as paid
from {{ ref('stg_contract_suppliers') }} as lines
join {{ ref('contracts') }} as contracts using (contract_number)
join {{ ref('stg_supplier_names') }} as names on names.spelling = lines.supplier
group by all
