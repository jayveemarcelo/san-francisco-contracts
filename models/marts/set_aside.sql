-- Active contracts whose published amounts can't be right. The report lists them and leaves them out of its totals.
select
    contract_number,
    contract_title,
    prime_contractor as supplier,
    awarded,
    paid,
    open_orders,
    payments_file_open_orders
from {{ ref('all_contracts') }}
where contract_status = 'Active'
  and is_set_aside
