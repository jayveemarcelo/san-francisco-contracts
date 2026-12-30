-- Warns when the city adds a department or contract type that the seed files don't have a plain name for.
{{ config(severity = 'warn') }}
select contract_number, department_code, city_contract_type
from {{ ref('all_contracts') }}
where contract_status = 'Active'
  and (department = 'Not Stated' or contract_type = 'Not Stated')
