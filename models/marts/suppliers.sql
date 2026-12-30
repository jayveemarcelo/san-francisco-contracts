-- One row for each prime contractor in the report.
select distinct names.supplier_id, names.supplier
from {{ ref('stg_supplier_names') }} as names
join {{ ref('contracts') }} using (supplier_id)
