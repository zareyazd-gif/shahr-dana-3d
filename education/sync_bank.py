#!/usr/bin/env python3
"""Regenerate the runtime question bank from its Excel-editable UTF-8 CSV."""
import csv
import json
from pathlib import Path
import sys
root = Path(__file__).resolve().parent
src = root / "bank/grade2-stage01.csv"
dst = root / "mods/dana_education/questions.json"
with src.open(encoding="utf-8-sig", newline="") as f:
    rows = list(csv.DictReader(f))
assert len(rows) == 50
assert len({r["id"] for r in rows}) == 50
bank = []
for r in rows:
    assert r["grade"] == "2" and r["subject"] == "ریاضی"
    options = [int(r[f"option_{i}"]) for i in range(1,5)]
    correct = int(r["correct_index"])
    assert 1 <= correct <= 4 and len(set(options)) == 4
    assert r["prompt"] and r["explanation"]
    bank.append(dict(id=r["id"], topic=r["topic"], prompt=r["prompt"],
                     options=options, correct=correct, explanation=r["explanation"]))
assert len({(q["prompt"], tuple(q["options"])) for q in bank}) == 50
assert all(sum(q["topic"] == topic for q in bank) == 10 for topic in
    ["شمارش","جمع","تفریق","مقایسه","الگو"])
if "--check" in sys.argv:
    assert json.loads(dst.read_text(encoding="utf-8")) == bank
else:
    dst.write_text(json.dumps(bank, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")
print("50 valid questions; 5 topics; CSV and runtime JSON synchronized")
