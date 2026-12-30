-- One row for each contract that is active on the data date and has amounts that make sense.
-- This is the main table in the Power BI model.
select
    contract_number,
    contract_title,
    supplier_id,
    department,
    contract_type,
    award_size,
    spending_pace,
    start_date,
    end_date,
    days_left,
    time_used,
    paid_share,
    awarded,
    paid,
    open_orders,
    left_to_spend,
    local_business_awarded,
    is_nonprofit,
    suppliers_on_contract,
    payments_file_paid,
    payments_match
from {{ ref('all_contracts') }}
where contract_status = 'Active'
  and not is_set_aside
