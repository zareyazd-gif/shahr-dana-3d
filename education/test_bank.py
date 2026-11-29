import csv
import tempfile
import unittest
from pathlib import Path
from sync_bank import load, FIELDS, SOURCE_FIELDS, ROOT

class BankTests(unittest.TestCase):
    def test_pilot(self):
        self.assertEqual(len(load(ROOT / "bank/grade2-stage01.csv")), 50)

    def test_unverified_final_rejected(self):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / "bank.csv"
            row = dict(zip(FIELDS, ["T1","2","فارسی","واژه","پرسش","الف","ب","ج","د","1","پاسخ"]))
            row.update(book_title="فارسی", edition="1405", page="1",
                       source_url="https://chap.sch.ir/books/test", review_status="draft")
            with p.open("w", encoding="utf-8", newline="") as f:
                w = csv.DictWriter(f, fieldnames=FIELDS + SOURCE_FIELDS)
                w.writeheader()
                w.writerow(row)
            with self.assertRaisesRegex(ValueError, "Unreviewed"):
                load(p, final=True)
            row["review_status"] = "verified"
            with p.open("w", encoding="utf-8", newline="") as f:
                w = csv.DictWriter(f, fieldnames=FIELDS + SOURCE_FIELDS)
                w.writeheader()
                w.writerow(row)
            with self.assertRaisesRegex(ValueError, "subject counts"):
                load(p, final=True)
            for url in ("https://chap.sch.ir.evil.example/books/test",
                        "https://evil.example/chap.sch.ir",
                        "http://chap.sch.ir/books/test",
                        "https://chap.sch.ir/books/white space"):
                row["source_url"] = url
                with p.open("w", encoding="utf-8", newline="") as f:
                    w = csv.DictWriter(f, fieldnames=FIELDS + SOURCE_FIELDS)
                    w.writeheader()
                    w.writerow(row)
                with self.assertRaisesRegex(ValueError, "official textbook URL"):
                    load(p, final=True)

if __name__ == "__main__":
    unittest.main()
