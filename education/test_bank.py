import csv
import json
from unittest.mock import patch
import tempfile
import unittest
from pathlib import Path
from sync_bank import load, FIELDS, SOURCE_FIELDS, ROOT, preserve_progress_order, prepare_reviewed_runtime

class BankTests(unittest.TestCase):
    def test_pilot(self):
        self.assertEqual(len(load(ROOT / "bank/grade2-stage01.csv")), 50)

    def test_preserve_installed_progress(self):
        old = [{"id": "A"}, {"id": "B"}]
        new = [{"id": "C"}, {"id": "B"}, {"id": "A", "prompt": "edited"}]
        result = preserve_progress_order(new, old)
        self.assertEqual([q["id"] for q in result], ["A", "B", "C"])
        self.assertEqual(result[0]["prompt"], "edited")
        with self.assertRaisesRegex(ValueError, "missing"):
            preserve_progress_order(new[:2], old)
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            preserve_progress_order(new + new[:1], old)

    def test_prepare_separate_candidate(self):
        with tempfile.TemporaryDirectory() as d:
            previous, out, source = [Path(d)/x for x in ("installed.json", "candidate.json", "final.csv")]
            previous.write_text('[{"id":"A"},{"id":"B"}]', encoding="utf-8")
            new = [{"id": "C"}, {"id": "A"}, {"id": "B"}]
            original = previous.read_bytes()
            # Mock only the already-tested full-bank validation, not ordering or file output.
            with patch("sync_bank.load", return_value=new) as validate:
                prepare_reviewed_runtime(source, previous, out)
                validate.assert_called_once_with(source, final=True)
                self.assertEqual([q["id"] for q in json.loads(out.read_text())], ["A", "B", "C"])
                with self.assertRaises(FileExistsError):
                    prepare_reviewed_runtime(source, previous, out)
                with self.assertRaises(FileExistsError):
                    prepare_reviewed_runtime(source, previous, previous)
            self.assertEqual(previous.read_bytes(), original)
            with self.assertRaises(FileNotFoundError):
                prepare_reviewed_runtime(source, previous, Path(d)/"unreviewed.json")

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
