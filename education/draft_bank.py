"""Assemble all editable drafts without changing the shipped pilot bank."""
import argparse
import csv
from pathlib import Path
from sync_bank import ROOT, FIELDS, SOURCE_FIELDS, TARGETS
from bank_excel import export_bank

COLUMNS = FIELDS + SOURCE_FIELDS

def collect(paths):
    rows, ids, prompts = [], set(), set()
    counts = dict.fromkeys(TARGETS, 0)
    for path in paths:
        with path.open(encoding="utf-8-sig", newline="") as f:
            reader = csv.DictReader(f)
            if not set(FIELDS) <= set(reader.fieldnames or []):
                raise ValueError(f"Missing columns: {path}")
            for raw in reader:
                row = {k: (raw.get(k) or "").strip() for k in COLUMNS}
                row["review_status"] = row["review_status"] or "draft"
                ident, subject = row["id"], row["subject"]
                if not ident or ident in ids:
                    raise ValueError(f"Duplicate or empty ID: {ident}")
                if row["grade"] != "2" or subject not in TARGETS:
                    raise ValueError(f"Invalid grade or subject: {ident}")
                opts = [row[f"option_{i}"] for i in range(1, 5)]
                if not all(opts) or len(set(opts)) != 4 or row["correct_index"] not in ("1", "2", "3", "4"):
                    raise ValueError(f"Invalid answers: {ident}")
                # Comparison drills can share a stem while using different numbers.
                # Match the runtime validator: reordering options cannot hide duplicates.
                key = (subject, " ".join(row["prompt"].split()), tuple(sorted(opts)))
                if not key[1] or key in prompts:
                    raise ValueError(f"Duplicate or empty question: {ident}")
                if not row["topic"] or not row["explanation"]:
                    raise ValueError(f"Missing learning content: {ident}")
                if row["review_status"] not in ("draft", "verified"):
                    raise ValueError(f"Invalid review status: {ident}")
                if row["review_status"] == "verified" and not all(row[k] for k in SOURCE_FIELDS):
                    raise ValueError(f"Missing source metadata: {ident}")
                counts[subject] += 1
                if counts[subject] > TARGETS[subject]:
                    raise ValueError(f"Subject quota exceeded: {subject}")
                ids.add(ident)
                prompts.add(key)
                rows.append(row)
    if not rows:
        raise ValueError("No questions")
    return rows, counts

def assemble(paths, csv_path, workbook_path):
    if csv_path.exists() or workbook_path.exists():
        raise FileExistsError("Refusing to overwrite an existing export")
    rows, counts = collect(paths)
    with csv_path.open("x", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=COLUMNS)
        writer.writeheader()
        writer.writerows(rows)
    export_bank(csv_path, workbook_path)
    return counts

if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("csv", type=Path)
    p.add_argument("xlsx", type=Path)
    a = p.parse_args()
    counts = assemble(sorted((ROOT / "bank").glob("grade2-*.csv")), a.csv, a.xlsx)
    print("Draft inventory (NOT textbook verification):", counts)
