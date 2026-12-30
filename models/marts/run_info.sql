-- One row of totals about this run. Feeds the Welcome and Data Checks pages, and the checks in the tests folder.
with lines as (
    select
        count(*) as supplier_rows,
        max(data_date) as data_date
    from {{ ref('stg_contract_suppliers') }}
),

names as (
    select
        coalesce(sum(spellings), 0) as names_before,
        count(*) as names_after
    from (
        select count(*) as spellings
        from {{ ref('stg_supplier_names') }}
        group by supplier_id
        having count(*) > 1
    )
)

select
    lines.data_date,
    lines.supplier_rows,
    count(*)                                                                   as contracts_published,
    count(*) filter (where contract_status = 'Ended')                          as contracts_ended,
    count(*) filter (where contract_status = 'Starts Later')                   as contracts_starting_later,
    count(*) filter (where contract_status in ('No End Date', 'No Dates'))     as contracts_without_dates,
    count(*) filter (where contract_status = 'Active')                         as contracts_active,
    count(*) filter (where contract_status = 'Active' and not is_set_aside)    as contracts_used,
    count(*) filter (where contract_status = 'Active' and is_set_aside)        as contracts_set_aside,
    count(*) filter (where contract_status = 'Active' and payments_match)      as contracts_matched,
    sum(paid) filter (where contract_status = 'Active')                        as paid_contracts_file,
    sum(payments_file_paid) filter (where contract_status = 'Active')          as paid_payments_file,
    sum(paid_to_partners) filter (where contract_status = 'Active' and not is_set_aside) as paid_to_partners,
    count(*) filter (where contract_status = 'Active' and not is_set_aside and left_to_spend < -1) as contracts_over_award,
    count(*) filter (where contract_status = 'Active' and not is_set_aside and end_date >= date '2067-01-01') as contracts_far_end,
    count(*) filter (where contract_status = 'Active' and not is_set_aside and start_date < date '2017-07-01') as contracts_old_system,
    names.names_before,
    names.names_after
from {{ ref('all_contracts') }}
cross join lines
cross join names
group by lines.data_date, lines.supplier_rows, names.names_before, names.names_after
