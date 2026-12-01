#!/usr/bin/env python3
"""Validate the pilot CSV; support a separate, strictly gated final bank."""
import argparse
import csv
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent
TARGETS = {"ریاضی": 400, "فارسی": 250, "املا": 250, "علوم": 300,
           "قرآن": 200, "هدیه‌های آسمان": 200}
FIELDS = ["id", "grade", "subject", "topic", "prompt", "option_1",
          "option_2", "option_3", "option_4", "correct_index", "explanation"]
SOURCE_FIELDS = ["book_title", "edition", "page", "source_url", "review_status"]

def require(condition, message):
    if not condition:
        raise ValueError(message)

def load(path, final=False):
    with path.open(encoding="utf-8-sig", newline="") as f:
        reader = csv.DictReader(f)
        require(set(FIELDS + (SOURCE_FIELDS if final else [])) <= set(reader.fieldnames or []), "Missing columns")
        rows = list(reader)
    bank, ids, prompts = [], set(), set()
    counts = dict.fromkeys(TARGETS, 0)
    for r in rows:
        ident = r["id"]
        require(bool(ident) and ident not in ids, "Duplicate or empty ID: " + ident)
        ids.add(ident)
        subject = r["subject"]
        require(r["grade"] == "2" and subject in TARGETS, "Invalid grade or subject: " + ident)
        counts[subject] += 1
        raw = [r[f"option_{i}"].strip() for i in range(1, 5)]
        require(all(raw) and len(set(raw)) == 4, "Invalid options: " + ident)
        options = [int(x) if re.fullmatch(r"[0-9]+", x) else x for x in raw]
        correct = int(r["correct_index"])
        require(1 <= correct <= 4, "Invalid answer: " + ident)
        require(all(r[k].strip() for k in ("topic", "prompt", "explanation")), "Missing text: " + ident)
        key = (subject, " ".join(r["prompt"].split()), tuple(sorted(raw)))
        require(key not in prompts, "Duplicate question: " + ident)
        prompts.add(key)
        q = dict(id=ident, topic=r["topic"], prompt=r["prompt"], options=options,
                 correct=correct, explanation=r["explanation"])
        if final:
            require(all(r[k].strip() for k in SOURCE_FIELDS), "Missing source: " + ident)
            require(r["review_status"] == "verified", "Unreviewed source: " + ident)
            require(re.fullmatch(r"https://(?:[a-zA-Z0-9-]+\.)*chap\.sch\.ir(?:/[^\s]*)?", r["source_url"]) is not None,
                    "Expected official textbook URL: " + ident)
            require(r["page"].isdigit() and int(r["page"]) > 0, "Invalid page: " + ident)
            q.update(subject=subject, source={k: r[k] for k in SOURCE_FIELDS})
        bank.append(q)
    if final:
        require(counts == TARGETS, "Final subject counts do not match: " + str(counts))
    else:
        require(len(bank) == 50 and counts["ریاضی"] == 50, "Pilot count mismatch")
        require(all(sum(q["topic"] == t for q in bank) == 10 for t in
                    ["شمارش", "جمع", "تفریق", "مقایسه", "الگو"]), "Pilot topic mismatch")
    return bank

def preserve_progress_order(bank, previous):
    """Retain the question-ID sequence of an already installed bank.

    Existing profiles store the next question as an index, so inserting or
    dropping a question before that index would corrupt their progress.
    Edits must retain the ID of the same learning exercise.
    """
    by_id = {q["id"]: q for q in bank}
    require(len(by_id) == len(bank), "Duplicate new bank IDs")
    old_ids = [q["id"] for q in previous]
    require(len(set(old_ids)) == len(old_ids), "Duplicate installed bank IDs")
    missing = [ident for ident in old_ids if ident not in by_id]
    require(not missing, "Installed question IDs missing: " + ", ".join(missing))
    existing = set(old_ids)
    return [by_id[ident] for ident in old_ids] + [q for q in bank if q["id"] not in existing]


def prepare_reviewed_runtime(source, previous_path, output):
    """Prepare a separate candidate, never overwrite the shipped bank.

    Structural checks do not independently establish textbook accuracy.
    """
    bank = load(source, final=True)
    previous = json.loads(previous_path.read_text(encoding="utf-8"))
    require(isinstance(previous, list) and bool(previous), "Invalid installed bank")
    ordered = preserve_progress_order(bank, previous)
    with output.open("x", encoding="utf-8") as f:
        f.write(json.dumps(ordered, ensure_ascii=False, indent=2) + "\n")
    return ordered


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--final-bank", type=Path)
    parser.add_argument("--prepare-runtime", type=Path,
                        help="Write a separate final-bank candidate; never overwrite")
    parser.add_argument("--previous-runtime", type=Path,
                        default=ROOT / "mods/dana_education/questions.json")
    args = parser.parse_args()
    if args.prepare_runtime:
        if not args.final_bank or args.check:
            parser.error("--prepare-runtime requires --final-bank and cannot be combined with --check")
        ordered = prepare_reviewed_runtime(args.final_bank, args.previous_runtime, args.prepare_runtime)
        print(f"Prepared {len(ordered)} questions; installed progress order preserved. Review sources before release.")
        return
    bank = load(args.final_bank or ROOT / "bank/grade2-stage01.csv", final=bool(args.final_bank))
    if args.final_bank:
        print(f"{len(bank)} rows passed structural checks; source accuracy requires human/content review.")
        return
    dst = ROOT / "mods/dana_education/questions.json"
    if args.check:
        require(json.loads(dst.read_text(encoding="utf-8")) == bank, "Runtime JSON mismatch")
    else:
        dst.write_text(json.dumps(bank, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("50 pilot questions synchronized")

if __name__ == "__main__":
    main()
