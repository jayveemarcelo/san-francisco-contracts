# San Francisco Contracts

**Which city contracts end soon, and which are spending faster than planned?**

San Francisco has thousands of active contracts worth billions of dollars. This report shows which ones need attention first, using the city's own data, updated every week.

[**See the Live Report**](https://jayveemarcelo.com/work/san-francisco-contracts) on my site, along with how I built it.

![The Ending Soon page. It shows how many contracts end soon, what they are worth, and the largest ones to plan for.](images/ending-soon.webp)

Pictures are from an earlier week. Open the live report for current numbers.

This project checks the city's public contract data every morning, cleans it, tests it, and saves small files when there is something new. The Power BI report reads those files.

## What the Report Shows

- **Contract end dates bunch up in June.** The city's budget year ends on June 30, so renewals need an early start.
- **Which contracts end soon.** Pick a window, such as 90 days, to see how many end, what they are worth, and the largest ones to plan for first.
- **Slow spending is more common than fast spending.** The report compares the share paid with the share of time used and lists the contracts to ask about, including those with no payments yet.
- **Public Utilities holds the most value.** It is well ahead of any other department.

![The Spending Pace page. It groups contracts by how the share paid compares with the share of time used.](images/spending-pace.webp)

Every contract number in the report opens the city's own record for that contract.

## How It Works

| Step | Tool | What Happens |
|---|---|---|
| 1. Download | Python | `extract.py` reads two datasets from the city's API and tries again if the service is busy |
| 2. Clean and Join | dbt and SQL | The `models/` folder turns the raw rows into one row per contract, using DuckDB |
| 3. Test | dbt | Tests stop the run if rows are missing, money is lost, or the two city files disagree too much |
| 4. Save | Python | `export.py` writes the finished tables to `data/`, plus a dated copy to `history/` |
| 5. Repeat | GitHub Actions | The whole thing runs every morning and saves only when the city has posted something new. If a test fails, the last good files stay in place |
| 6. Report | Power BI and DAX | The report reads the files in `data/` and refreshes every morning after that |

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
| `.github/workflows/` | The daily schedule |

## The Finished Tables

| Table | One Row Is |
|---|---|
| `contracts` | An active contract |
| `contract_suppliers` | A supplier in one role on one contract |
| `suppliers` | A prime contractor |
| `set_aside` | An active contract left out of the totals |
| `data_checks` | A finding about the data |
| `run_info` | Totals about the run, including the data date |
| `headlines` | The main numbers for one data date, shown on my website |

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

- **Every supplier's row counts.** Payments are split across the team on a contract. Counting only the prime contractor would miss hundreds of millions of dollars.
- **A second source agrees.** Paid amounts match the city's separate payments file within 1% on at least 90% of active contracts. If that ever drops lower, the run stops.
- **Some published amounts can't be right.** A few active contracts have an award of zero or less, or open orders well above the award. They are listed in `set_aside` and left out of the totals. Nothing is quietly corrected.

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

- Active means started and not ended on the data date. Contracts with no end date are left out.
- Contracts that started before July 2017 carry only their unused balance, so they aren't compared on spending pace.
- Supplier names are combined only when they differ by case, punctuation, or a missing ending such as Inc.
- Spending faster or slower than time passing is a reason to look. It doesn't mean anything is wrong.

## Source

City and County of San Francisco, Office of the Controller: [Supplier Contracts](https://data.sf.gov/d/cqi5-hm2d) and [Vendor Payments](https://data.sf.gov/d/p5r5-fd7g). The city publishes both as public domain data. This project isn't affiliated with or endorsed by the city.

## Rights

The city's data is in the public domain. Everything else is © 2026 Jayvee Marcelo. All rights reserved. You're welcome to download the files and look through them. Please ask me before you reuse or republish them.
