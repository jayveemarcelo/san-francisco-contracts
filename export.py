"""Step 3. Save the finished tables as small CSV files for Power BI. Runs only after every test passes."""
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
