-- Adding up suppliers into contracts must not lose or repeat any money.
with before as (
    select sum(awarded) as awarded, sum(paid) as paid, sum(open_orders) as open_orders
    from {{ ref('stg_contract_suppliers') }}
),
after as (
    select sum(awarded) as awarded, sum(paid) as paid, sum(open_orders) as open_orders
    from {{ ref('all_contracts') }}
)
select * from before cross join after
where before.awarded <> after.awarded
   or before.paid <> after.paid
   or before.open_orders <> after.open_orders
