"""Step 3. Save the finished tables as small CSV files for Power BI. Runs only after every test passes."""
import csv
import datetime as dt
import pathlib

import duckdb

DATA, HISTORY = pathlib.Path("data"), pathlib.Path("history")
TABLES = {
    "contracts": "contract_number",
    "contract_suppliers": "contract_number, awarded desc, supplier, supplier_role, local_business",
    "suppliers": "supplier_id",
    "set_aside": "open_orders desc, contract_number",
    "data_checks": "sort_order",
    "run_info": "data_date",
}

# The main numbers, one row for each data date. The rules match the report's measures of the same names.
HEADLINES = """
with days as (select max(data_date) as data_date from run_info),
months as (
    select strftime(end_date, '%Y-%m') as month, count(*) as contracts
    from contracts, days
    where end_date < data_date + interval 12 month
    group by month order by contracts desc, month limit 1
)
select
    count(*) as active_contracts,
    sum(awarded)::decimal(18, 2) as awarded,
    sum(paid)::decimal(18, 2) as paid,
    count(*) filter (days_left <= 90) as ending_90_days,
    coalesce(sum(left_to_spend) filter (days_left <= 90 and left_to_spend > 0), 0)::decimal(18, 2) as left_90_days,
    count(*) filter (spending_pace = 'Spending Fast') as spending_fast,
    (select month from months) as busiest_month,
    (select contracts from months) as busiest_month_contracts
from contracts
"""


def next_refresh(now):
    """Power BI picks up new files at 9:00 AM Pacific, which is 16:00 UTC in summer and 17:00 in winter."""
    return now.date() + dt.timedelta(days=now.time() >= dt.time(15, 45))


def save_headlines(db, data_date):
    path = DATA / "headlines.csv"
    rows = {}
    if path.exists():
        with path.open(newline="") as f:
            rows = {row["data_date"]: row for row in csv.DictReader(f)}
    result = db.execute(HEADLINES)
    names = [column[0] for column in result.description]
    kept = rows.get(str(data_date), {}).get("report_refresh")
    rows[str(data_date)] = {
        "data_date": str(data_date),
        "report_refresh": kept or str(next_refresh(dt.datetime.now(dt.timezone.utc))),
        **dict(zip(names, result.fetchone())),
    }
    with path.open("w", newline="") as f:
        writer = csv.DictWriter(f, ["data_date", "report_refresh", *names], lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows[date] for date in sorted(rows))

with duckdb.connect("contracts.duckdb", read_only=True) as db:
    for folder in (DATA, HISTORY):
        folder.mkdir(exist_ok=True)
    for table, order in TABLES.items():
        rows = db.sql(f"select * from {table} order by {order}")
        rows.write_csv(str(DATA / f"{table}.csv"), header=True)
        print(f"{table}: {len(rows):,} rows")

    # The city shows only today's amounts. Keeping one small file for each data date builds the history it doesn't publish.
    date = db.execute("select data_date from run_info").fetchall()[0][0]
    db.sql(
        "select contract_number, awarded, paid, open_orders, end_date from contracts order by contract_number"
    ).write_parquet(str(HISTORY / f"{date}.parquet"), compression="zstd")
    save_headlines(db, date)
