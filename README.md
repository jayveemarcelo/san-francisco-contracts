# San Francisco Contracts

**Which city contracts end soon, and which are spending faster than planned?**

On December 27, 2026, San Francisco had 6,541 active contracts I could use, worth $52.5 billion. 1,080 of them end in June 2027.

This project downloads the city's public contract data every week, cleans it, tests it, and saves small files that a Power BI report reads. The report is in progress.

## How It Works

| Step | Tool | What Happens |
|---|---|---|
| 1. Download | Python | `extract.py` reads two datasets from the city's API, a page at a time, and tries again if the service is busy |
| 2. Clean and Join | dbt and SQL | The `models/` folder turns the raw rows into one row per contract, using DuckDB |
| 3. Test | dbt | Tests stop the run if rows are missing, money is lost, or the two city files disagree too much |
| 4. Save | Python | `export.py` writes the finished tables to `data/`, plus a dated copy to `history/` |
| 5. Repeat | GitHub Actions | The whole thing runs every Monday. If a test fails, last week's files stay in place |

The city shows only today's amounts. The dated copies in `history/` build a record it doesn't publish.

## What's Here

| Folder | What It Holds |
|---|---|
| `data/` | The finished CSV files |
| `history/` | One small file for each data date |
| `models/` | The SQL, in two layers: `staging/` renames and sets data types, and `marts/` applies the rules |
| `seeds/` | Plain names for the city's department codes and contract types |
| `tests/` | The checks written for this data |
| `.github/workflows/` | The weekly schedule |

## The Finished Tables

| Table | One Row Is | Rows |
|---|---|---:|
| `contracts` | An active contract | 6,541 |
| `contract_suppliers` | A supplier in one role on one contract | 12,084 |
| `suppliers` | A prime contractor | 3,077 |
| `set_aside` | An active contract left out of the totals | 32 |
| `data_checks` | A finding about the data | 7 |
| `run_info` | Totals about the run | 1 |

Row counts are for data through December 27, 2026, and change each week.

## What I Learned About the Data

- **Every supplier's row counts.** Payments are split across the team on a contract. Counting only the prime contractor would miss $608.7 million.
- **A second source agrees.** Paid amounts match the city's separate payments file within 1% on 6,128 of 6,573 active contracts.
- **Some published amounts can't be right.** 32 active contracts have an award of zero or less, or open orders well above the award. They are listed in `set_aside` and left out of the totals. Nothing is quietly corrected.

## Try It

```
pip install -r requirements.txt
python extract.py
dbt build --profiles-dir .
python export.py
```

It needs Python 3.13, no account, and no API key. The download takes one to three minutes.

## Limitations

- Active means started and not ended on the data date. 338 contracts have no end date and are left out.
- Contracts that started before July 2017 carry only their unused balance, so they aren't compared on spending pace.
- Supplier names are combined only when they differ by case, punctuation, or a missing ending such as Inc.
- Spending faster or slower than time passing is a reason to look. It doesn't mean anything is wrong.

## Source

City and County of San Francisco, Office of the Controller: [Supplier Contracts](https://data.sf.gov/d/cqi5-hm2d) and [Vendor Payments](https://data.sf.gov/d/p5r5-fd7g). The city publishes both as public domain data. This project isn't affiliated with or endorsed by the city.

## Rights

The city's data is in the public domain. Everything else is © 2026 Jayvee Marcelo. All rights reserved. You're welcome to download the files and look through them. Please ask me before you reuse or republish them.
