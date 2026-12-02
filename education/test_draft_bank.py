import csv
import tempfile
import unittest
from pathlib import Path
from bank_excel import import_bank
from draft_bank import collect, assemble
from sync_bank import ROOT

class DraftTests(unittest.TestCase):
    def test_inventory_and_workbook(self):
        paths = sorted((ROOT / "bank").glob("grade2-*.csv"))
        rows, counts = collect(paths)
        self.assertGreaterEqual(counts["ریاضی"], 178)
        self.assertGreaterEqual(counts["علوم"], 100)
        self.assertGreaterEqual(counts["فارسی"], 70)
        self.assertGreaterEqual(counts["املا"], 70)
        self.assertGreaterEqual(counts["قرآن"], 30)
        self.assertGreaterEqual(counts["هدیه‌های آسمان"], 30)
        self.assertEqual(len(rows), sum(counts.values()))
        with tempfile.TemporaryDirectory() as d:
            out, book, restored = [Path(d)/x for x in ("all.csv", "all.xlsx", "restored.csv")]
            self.assertEqual(assemble(paths, out, book), counts)
            import_bank(book, restored)
            with restored.open(encoding="utf-8-sig") as f:
                self.assertEqual(list(csv.DictReader(f)), rows)
            with self.assertRaises(FileExistsError):
                assemble(paths, out, book)

    def test_same_stem_different_options_and_reordered_duplicate(self):
        path = ROOT / "bank/grade2-stage01.csv"
        with path.open(encoding="utf-8-sig", newline="") as f:
            reader = csv.DictReader(f)
            fields = reader.fieldnames
            drills = [r for r in reader if r["id"] in ("M2-031", "M2-033")]
        self.assertEqual(len(drills), 2)
        self.assertEqual(drills[0]["prompt"], drills[1]["prompt"])
        with tempfile.TemporaryDirectory() as d:
            p = Path(d)/"comparison.csv"
            def write(rows):
                with p.open("w", encoding="utf-8", newline="") as f:
                    writer = csv.DictWriter(f, fieldnames=fields)
                    writer.writeheader()
                    writer.writerows(rows)
            write(drills)
            self.assertEqual(len(collect([p])[0]), 2)
            clone = dict(drills[0], id="new-id")
            clone["option_1"], clone["option_3"] = clone["option_3"], clone["option_1"]
            clone["correct_index"] = "1"
            write(drills + [clone])
            with self.assertRaisesRegex(ValueError, "Duplicate or empty question"):
                collect([p])

    def test_duplicate_rejected(self):
        path = ROOT / "bank/grade2-stage01.csv"
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            collect([path, path])

if __name__ == "__main__":
    unittest.main()
