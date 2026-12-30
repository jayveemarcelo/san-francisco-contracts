-- A few bad amounts are normal. If more than 2% look wrong, the city's file or our rule has changed.
select contracts_set_aside, contracts_active
from {{ ref('run_info') }}
where contracts_set_aside > contracts_active * 0.02
