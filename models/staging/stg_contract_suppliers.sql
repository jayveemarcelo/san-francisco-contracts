-- One row for each supplier on each contract. Only names and data types change here.
select
    contract_no                                                   as contract_number,
    nullif(trim(contract_title), '')                              as contract_title,
    cast(term_start_date as timestamp)::date                      as start_date,
    cast(term_end_date as timestamp)::date                        as end_date,
    nullif(trim(contract_type), '')                               as contract_type,
    nullif(trim(department_code), '')                             as department_code,
    nullif(nullif(trim(prime_contractor), ''), 'Unspecified')     as prime_contractor,
    trim(project_team_supplier)                                   as supplier,
    project_team_constituent                                      as supplier_role,
    project_team_lbe_status = 'LBE'                               as is_local_business,
    coalesce(non_profit, '') = 'X'                                as is_nonprofit,
    cast(agreed_amt as decimal(18, 2))                            as awarded,
    cast(consumed_amt as decimal(18, 2))                          as open_orders,
    cast(pmt_amt as decimal(18, 2))                               as paid,
    cast(data_as_of as timestamp)::date                           as data_date
from {{ source('raw', 'contracts') }}
where contract_no is not null
