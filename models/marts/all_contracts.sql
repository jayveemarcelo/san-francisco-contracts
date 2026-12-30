-- One row for each published contract, active or not, with every rule applied in one place.
with lines as (
    select * from {{ ref('stg_contract_suppliers') }}
),

data_date as (
    select max(data_date) as data_date from lines
),

contracts as (
    -- Awards, payments, and open orders are split across the team, so add every supplier's row.
    -- Counting only the prime contractor would miss what its partners and subcontractors were paid.
    select
        contract_number,
        max(contract_title)                                      as contract_title,
        max(prime_contractor)                                    as prime_contractor,
        max(department_code)                                     as department_code,
        max(contract_type)                                       as city_contract_type,
        min(start_date)                                          as start_date,
        max(end_date)                                            as end_date,
        sum(awarded)                                             as awarded,
        sum(paid)                                                as paid,
        sum(open_orders)                                         as open_orders,
        coalesce(sum(awarded) filter (where is_local_business), 0) as local_business_awarded,
        coalesce(sum(paid) filter (where supplier_role <> 'Prime Contractor'), 0) as paid_to_partners,
        coalesce(bool_or(is_nonprofit) filter (where supplier_role = 'Prime Contractor'), false) as is_nonprofit,
        count(*)                                                 as suppliers_on_contract
    from lines
    group by contract_number
),

joined as (
    select
        contracts.*,
        data_date.data_date,
        coalesce(departments.department, 'Not Stated')           as department,
        coalesce(contract_types.contract_type, 'Not Stated')     as contract_type,
        names.supplier_id,
        payments.paid                                            as payments_file_paid,
        payments.open_orders                                     as payments_file_open_orders,
        awarded - contracts.paid - contracts.open_orders         as left_to_spend,
        end_date - data_date.data_date                           as days_left,
        round((data_date.data_date - start_date) / greatest(end_date - start_date, 1), 6) as time_used,
        round(contracts.paid / nullif(awarded, 0), 6)            as paid_share
    from contracts
    cross join data_date
    left join {{ ref('departments') }} as departments using (department_code)
    left join {{ ref('contract_types') }} as contract_types using (city_contract_type)
    left join {{ ref('stg_supplier_names') }} as names on names.spelling = contracts.prime_contractor
    left join {{ ref('stg_payments') }} as payments using (contract_number)
),

checked as (
    select
        *,
        case
            when start_date is null then 'No Dates'
            when start_date > data_date then 'Starts Later'
            when end_date is null then 'No End Date'
            when end_date < data_date then 'Ended'
            else 'Active'
        end as contract_status,
        awarded <= 0 or open_orders > awarded * {{ var('set_aside_ratio') }} + 1 as is_set_aside,
        abs(paid - coalesce(payments_file_paid, 0))
            <= {{ var('match_tolerance') }} * greatest(abs(paid), abs(coalesce(payments_file_paid, 0))) + 1 as payments_match
    from joined
)

select
    *,
    case
        when awarded < 100000 then 'Under $100K'
        when awarded < 1000000 then '$100K to $1M'
        when awarded < 10000000 then '$1M to $10M'
        else '$10M and Over'
    end as award_size,
    case
        -- Not a fair comparison: old contracts loaded with only their unused balance, terms over 15 years,
        -- and payments the second source doesn't confirm
        when start_date < date '2017-07-01'
            or end_date - start_date > 365.25 * 15
            or not payments_match then 'Not Compared'
        when time_used < 0.10 then 'Just Started'
        when paid_share >= 0.99 then 'Fully Paid'
        when paid <= 0 then 'Nothing Paid Yet'
        when paid_share - time_used > {{ var('pace_gap') }} then 'Spending Fast'
        when time_used - paid_share > {{ var('pace_gap') }} then 'Spending Slowly'
        else 'On Pace'
    end as spending_pace
from checked
