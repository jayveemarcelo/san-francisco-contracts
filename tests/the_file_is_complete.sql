-- The city's file has held about 50,000 rows. A much smaller one means the download stopped early.
select supplier_rows, contracts_active
from {{ ref('run_info') }}
where supplier_rows < 45000
   or contracts_active < 5000
