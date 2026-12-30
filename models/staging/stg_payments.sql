-- One row for each contract in the city's separate payments file.
select
    contract_number,
    cast(paid as decimal(18, 2))        as paid,
    cast(open_orders as decimal(18, 2)) as open_orders
from {{ source('raw', 'payments') }}
