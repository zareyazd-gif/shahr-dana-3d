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
            require(re.fullmatch(r"https://(?:[a-zA-Z0-9-]+\\.)*chap\\.sch\\.ir(?:/[^\\s]*)?", r["source_url"]) is not None,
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

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--final-bank", type=Path)
    args = parser.parse_args()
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
