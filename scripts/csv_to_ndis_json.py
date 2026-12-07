#!/usr/bin/env python3
"""Convert NDIS.csv (repo root) to assets/ndis_support_items.json.

The backend syncs its MongoDB support_items catalogue from the CSV uploaded to
GCS (gs://invoice-660f3-ndis-catalog-*/ndis_support_items/NDIS.csv) via
backend/services/ndisCatalogSyncService.js; this script keeps the frontend's
bundled fallback asset in lock-step with the same CSV.

Value conventions (reverse-engineered from the committed asset, verified
byte-identical by `--check` against the pre-update CSV):
  - all values are trimmed strings, EXCEPT:
      * "Registration Group Number" / "Support Category Number": int when the
        value is all digits ("0107" -> 107), raw string otherwise
      * "isLegacy": bool
  - prices keep their textual form ("115.60", "1,063.13") - no float rounding
  - key order follows the canonical asset order below (differs from CSV order)

Usage:
  python3 scripts/csv_to_ndis_json.py --check   # CSV vs existing asset, exit 1 on mismatch
  python3 scripts/csv_to_ndis_json.py --write   # regenerate the asset from the CSV
  python3 scripts/csv_to_ndis_json.py --csv PATH --out PATH
"""
import argparse
import csv
import json
import sys

CANONICAL_KEYS = [
    "Support Item Number",
    "Support Item Name",
    "Registration Group Number",
    "Registration Group Name",
    "Support Category Number",
    "Support Category Name",
    "Support Category Number (PACE)",
    "Support Category Name (PACE)",
    "Unit",
    "Quote",
    "Start date",
    "End Date",
    "National",
    "Remote",
    "Very Remote",
    "Non-Face-to-Face Support Provision",
    "Provider Travel",
    "Short Notice Cancellations.",
    "NDIA Requested Reports",
    "Irregular SIL Supports",
    "Type",
    "isLegacy",
]

INT_COLUMNS = {"Registration Group Number", "Support Category Number"}
BOOL_COLUMNS = {"isLegacy"}


def convert_value(col, raw):
    v = (raw or "").strip()
    if col in BOOL_COLUMNS:
        return v.lower() == "true"
    if col in INT_COLUMNS:
        return int(v) if v.isdigit() else v
    return v


def convert(csv_path):
    items = []
    with open(csv_path, newline="", encoding="utf-8-sig") as f:
        reader = csv.DictReader(f)
        for row in reader:
            item = {}
            for col in CANONICAL_KEYS:
                if col in row:
                    item[col] = convert_value(col, row[col])
            # future-proofing: keep any non-canonical columns appended
            for col in row:
                if col not in item and row[col] is not None:
                    item[col] = convert_value(col, row[col])
            items.append(item)
    return items


def serialize(items):
    return json.dumps(items, indent=2, ensure_ascii=False) + "\n"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--csv", default="NDIS.csv")
    ap.add_argument("--out", default="assets/ndis_support_items.json")
    mode = ap.add_mutually_exclusive_group(required=True)
    mode.add_argument("--check", action="store_true",
                      help="compare conversion of --csv against --out; exit 1 on mismatch")
    mode.add_argument("--write", action="store_true",
                      help="write conversion of --csv to --out")
    args = ap.parse_args()

    items = convert(args.csv)
    numbers = [i["Support Item Number"] for i in items]
    if len(numbers) != len(set(numbers)):
        print(f"ERROR: duplicate Support Item Numbers in {args.csv}", file=sys.stderr)
        sys.exit(1)
    print(f"converted {len(items)} items from {args.csv}")

    rendered = serialize(items)
    if args.check:
        existing = open(args.out, encoding="utf-8").read()
        if existing == rendered:
            print(f"CHECK OK: {args.out} is byte-identical to the conversion of {args.csv}")
            sys.exit(0)
        # semantic comparison for a more helpful message
        old = json.loads(existing)
        same = old == items
        print(f"CHECK FAILED: {args.out} differs from conversion of {args.csv} "
              f"({'values differ' if not same else 'formatting only'})", file=sys.stderr)
        if same:
            sys.exit(2)
        sys.exit(1)
    else:
        with open(args.out, "w", encoding="utf-8") as f:
            f.write(rendered)
        print(f"wrote {args.out} ({len(items)} items)")


if __name__ == "__main__":
    main()
