-- At least 90% of active contracts must show the same paid amount in both city files.
select contracts_matched, contracts_active
from {{ ref('run_info') }}
where contracts_matched < contracts_active * 0.90
