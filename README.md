# San Francisco Contracts

**Which city contracts end soon, and which are spending faster than planned?**

On December 27, 2026, San Francisco had 6,541 active contracts I could use, worth $52.5 billion. 1,080 of them end in June 2027.

[**See the Live Report**](https://app.powerbi.com/view?r=eyJrIjoiMWViNDI3OWQtNzEzNi00NTFlLWJjMmUtMGM4N2E4NjdkMGVhIiwidCI6IjBiNTNiZjNhLTcyMTAtNDdlOC1iZGRhLWZhMWNhYmRiNTNlYSJ9). It opens in the browser with no sign-in.

![The Ending Soon page. 597 contracts worth $2.18 billion end in the next 90 days, and 1,080 end in June 2027.](images/ending-soon.webp)

This project downloads the city's public contract data every week, cleans it, tests it, and saves small files. The Power BI report reads those files.

## What the Report Shows

- **June is the crunch.** 1,080 contracts end in June 2027. The next busiest month in the year ahead has 344.
- **597 contracts end within 90 days.** They are worth $2.18 billion, and 38 of them are $10 million or more.
- **252 contracts are spending fast.** Their paid share is more than 20 points ahead of the time used. Another 778 have no payments yet.
- **One department holds a quarter of the value.** Public Utilities has $13.9 billion, or 26% of all awards.

![The Spending Pace page. 252 contracts are being paid much faster than time is passing, and 778 have no payments yet.](images/spending-pace.webp)

Every contract number in the report opens the city's own record for that contract.

## How It Works

| Step | Tool | What Happens |
|---|---|---|
| 1. Download | Python | `extract.py` reads two datasets from the city's API and tries again if the service is busy |
| 2. Clean and Join | dbt and SQL | The `models/` folder turns the raw rows into one row per contract, using DuckDB |
| 3. Test | dbt | Tests stop the run if rows are missing, money is lost, or the two city files disagree too much |
| 4. Save | Python | `export.py` writes the finished tables to `data/`, plus a dated copy to `history/` |
| 5. Repeat | GitHub Actions | The whole thing runs every Monday. If a test fails, last week's files stay in place |
| 6. Report | Power BI and DAX | The report reads the files in `data/` and refreshes every Tuesday |

The city shows only today's amounts. The dated copies in `history/` build a record it doesn't publish.

## What's Here

| Folder | What It Holds |
|---|---|
| `report/` | The Power BI project: eight pages plus a drill-through page, the data model, and every measure, saved as text files |
| `dax/` | The three calculations worth reading first |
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

## The Data Model

One row in Contracts is one active contract. Everything else describes it, and every relationship filters one way.

| Table | One Row Is |
|---|---|
| Contracts | An active contract |
| Suppliers | A prime contractor |
| Departments | A city department |
| Contract Types | A type of contract |
| Award Size | A range of award amounts |
| Spending Pace | A group, from Spending Fast to Not Compared |
| Calendar | A day, matched to the contract's end date |
| Contract Suppliers | A supplier in one role on one contract, filtered by Contracts |

The rules that decide spending pace are in dbt, so they are tested before the report sees them. The report's measures total, rank, and compare them.

## What I Learned About the Data

- **Every supplier's row counts.** Payments are split across the team on a contract. Counting only the prime contractor would miss $608.7 million.
- **A second source agrees.** Paid amounts match the city's separate payments file within 1% on 6,128 of 6,573 active contracts.
- **Some published amounts can't be right.** 32 active contracts have an award of zero or less, or open orders well above the award. They are listed in `set_aside` and left out of the totals. Nothing is quietly corrected.

## Try It

**The report:** download this repository, extract it, and open `report/San Francisco Contracts.pbip` in Power BI Desktop on Windows. Select Refresh. If it asks how to connect, choose Anonymous.

**The data pipeline:**

```
pip install -r requirements.txt
python extract.py
dbt build --profiles-dir .
python export.py
```

It needs Python 3.13, no account, and no API key. The download takes about a minute.

## Limitations

- The numbers and pictures on this page are from December 27, 2026. The live report changes each week.
- Active means started and not ended on the data date. 338 contracts have no end date and are left out.
- Contracts that started before July 2017 carry only their unused balance, so they aren't compared on spending pace.
- Supplier names are combined only when they differ by case, punctuation, or a missing ending such as Inc.
- Spending faster or slower than time passing is a reason to look. It doesn't mean anything is wrong.

## Source

City and County of San Francisco, Office of the Controller: [Supplier Contracts](https://data.sf.gov/d/cqi5-hm2d) and [Vendor Payments](https://data.sf.gov/d/p5r5-fd7g). The city publishes both as public domain data. This project isn't affiliated with or endorsed by the city.

## Rights

The city's data is in the public domain. Everything else is © 2026 Jayvee Marcelo. All rights reserved. You're welcome to download the files and look through them. Please ask me before you reuse or republish them.
