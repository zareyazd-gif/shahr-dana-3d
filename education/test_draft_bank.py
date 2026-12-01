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
        self.assertGreaterEqual(counts["ریاضی"], 98)
        self.assertGreaterEqual(counts["علوم"], 24)
        self.assertEqual(len(rows), sum(counts.values()))
        with tempfile.TemporaryDirectory() as d:
            out, book, restored = [Path(d)/x for x in ("all.csv", "all.xlsx", "restored.csv")]
            self.assertEqual(assemble(paths, out, book), counts)
            import_bank(book, restored)
            with restored.open(encoding="utf-8-sig") as f:
                self.assertEqual(list(csv.DictReader(f)), rows)
            with self.assertRaises(FileExistsError):
                assemble(paths, out, book)

    def test_duplicate_rejected(self):
        path = ROOT / "bank/grade2-stage01.csv"
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            collect([path, path])

if __name__ == "__main__":
    unittest.main()
