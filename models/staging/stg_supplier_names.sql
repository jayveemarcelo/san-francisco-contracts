-- The same supplier is often typed several ways: "CNG MECHANICAL" and "CNG Mechanical", or with and without "Inc."
-- This gives every spelling a shared supplier_id. Names with different endings, such as Inc and LLC, stay apart
-- because they can be different companies.
with spellings as (
    select supplier as spelling, count(*) as times_used
    from (
        select supplier from {{ ref('stg_contract_suppliers') }}
        union all
        select prime_contractor from {{ ref('stg_contract_suppliers') }} where prime_contractor is not null
    )
    group by 1
),

simplified as (
    -- Upper case, "&" becomes "AND", punctuation goes, and a leading "THE" goes
    select
        *,
        regexp_replace(trim(regexp_replace(regexp_replace(regexp_replace(
            replace(upper(spelling), '&', ' AND '),
            '[-/,]', ' ', 'g'), '[^A-Z0-9 ]', '', 'g'), '\s+', ' ', 'g')), '^THE ', '') as simple_name
    from spellings
),

split as (
    select
        *,
        case regexp_extract(simple_name, ' (INC|INCORPORATED|LLC|CORP|CORPORATION|CO|COMPANY|LTD|LIMITED|LP|LLP)$', 1)
            when '' then null
            when 'INCORPORATED' then 'INC'
            when 'CORPORATION' then 'CORP'
            when 'COMPANY' then 'CO'
            when 'LIMITED' then 'LTD'
            else regexp_extract(simple_name, ' (INC|LLC|CORP|CO|LTD|LP|LLP)$', 1)
        end as ending,
        regexp_replace(simple_name, ' (INC|INCORPORATED|LLC|CORP|CORPORATION|CO|COMPANY|LTD|LIMITED|LP|LLP)$', '') as base_name
    from simplified
),

grouped as (
    select
        *,
        case
            when count(distinct ending) over (partition by base_name) <= 1 then base_name
            else base_name || '|' || coalesce(ending, '')
        end as match_name
    from split
)

select
    spelling,
    match_name,
    -- Show the spelling the city uses most
    first_value(spelling) over (partition by match_name order by times_used desc, spelling) as supplier,
    dense_rank() over (order by match_name) as supplier_id
from grouped
