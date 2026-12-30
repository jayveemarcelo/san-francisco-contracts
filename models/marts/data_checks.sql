-- The findings table on the Data Checks page, in the order the page shows them.
select 1 as sort_order, 'Payments split across the team' as finding,
    '$' || format('{:,.1f}', paid_to_partners / 1000000) || 'M' as amount,
    'Adds every supplier on a contract. Counting only the prime contractor would miss this much paid.' as what_the_report_does
from {{ ref('run_info') }}
union all
select 2, 'Paid doesn''t match the second source', format('{:,}', contracts_active - contracts_matched),
    'Keeps the contract and leaves it out of Spending Pace.' from {{ ref('run_info') }}
union all
select 3, 'No end date', format('{:,}', contracts_without_dates),
    'Leaves the contract out of active contracts.' from {{ ref('run_info') }}
union all
select 4, 'Paid and ordered over the award', format('{:,}', contracts_over_award),
    'Keeps it and shows what is left in red.' from {{ ref('run_info') }}
union all
select 5, 'Ends in 2067 or later', format('{:,}', contracts_far_end),
    'Keeps it. Most are long housing grants.' from {{ ref('run_info') }}
union all
select 6, 'Started before July 2017', format('{:,}', contracts_old_system),
    'Leaves it out of Spending Pace. The city loaded only the unused balance.' from {{ ref('run_info') }}
union all
select 7, 'Same supplier, different spelling', names_before || ' to ' || names_after,
    'Combines names that differ only by case, punctuation, or a missing ending such as Inc.' from {{ ref('run_info') }}
