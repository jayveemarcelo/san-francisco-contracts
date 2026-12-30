"""Step 1. Download both files from the city's data service (the SODA API) into raw/.

The API returns data in pages, so a file is read a page at a time until a short page comes back.
"""
import csv
import os
import pathlib
import time

import requests

API = "https://data.sf.gov/resource/{}.csv"
RAW = pathlib.Path("raw")

SOURCES = {
    # One row for each supplier on each contract. Sorting by row ID keeps the pages from overlapping.
    "contracts": ("cqi5-hm2d", 25_000, {"$order": ":id"}),
    # Payments added up by contract, so the API does the grouping and the download stays small.
    # "Direct Payments" rows are left out because many carry the wrong contract number.
    # The service times out when it has to sort these totals, so they come unsorted in one large page.
    "payments": (
        "p5r5-fd7g",
        200_000,
        {
            "$select": "contract_number, sum(vouchers_paid) as paid, sum(encumbrance_balance) as open_orders",
            "$where": "contract_number is not null and purchase_order != 'Direct Payments'",
            "$group": "contract_number",
        },
    ),
}


def get(session, url, params, tries=5):
    """Ask for one page. Wait and try again if the service is busy."""
    for attempt in range(tries):
        try:
            reply = session.get(url, params=params, timeout=120)
            if reply.status_code != 429 and reply.status_code < 500:
                reply.raise_for_status()
                return reply.content.decode("utf-8")
            problem = f"status {reply.status_code}"
        except (requests.ConnectionError, requests.Timeout) as error:
            problem = type(error).__name__
        wait = 5 * 2**attempt
        print(f"  {problem}, trying again in {wait} seconds")
        time.sleep(wait)
    raise SystemExit(f"Gave up on {url} after {tries} tries")


def download(session, name, dataset, size, query):
    rows, header, page = 0, None, 0
    with open(RAW / f"{name}.csv", "w", newline="", encoding="utf-8") as file:
        out = csv.writer(file)
        while True:
            text = get(session, API.format(dataset), {**query, "$limit": size, "$offset": page * size})
            lines = list(csv.reader(text.splitlines(keepends=True)))
            if header is None:
                header = lines[0]
                out.writerow(header)
            elif lines[0] != header:
                raise SystemExit(f"The columns in {name} changed between pages")
            out.writerows(lines[1:])
            rows += len(lines) - 1
            page += 1
            if len(lines) - 1 < size:
                break
            if "$order" not in query:
                raise SystemExit(f"{name} no longer fits in one page of {size:,} rows")
    print(f"{name}: {rows:,} rows in {page} pages")


if __name__ == "__main__":
    RAW.mkdir(exist_ok=True)
    with requests.Session() as session:
        # Optional. The service works without a token, but a free one raises the limits.
        if token := os.environ.get("SODA_APP_TOKEN"):
            session.headers["X-App-Token"] = token
        for name, (dataset, size, query) in SOURCES.items():
            download(session, name, dataset, size, query)
