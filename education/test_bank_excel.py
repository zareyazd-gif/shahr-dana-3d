import csv
import tempfile
import unittest
from pathlib import Path
from openpyxl import load_workbook
from bank_excel import export_bank, import_bank, COLUMNS
from sync_bank import ROOT, load

class ExcelTests(unittest.TestCase):
    def test_roundtrip(self):
        with tempfile.TemporaryDirectory() as d:
            src = ROOT / "bank/grade2-stage01.csv"
            x = Path(d)/"bank.xlsx"
            out = Path(d)/"bank.csv"
            export_bank(src, x)
            import_bank(x, out)
            self.assertEqual(load(src), load(out))
            with out.open(encoding="utf-8-sig") as f:
                self.assertTrue(all(r["review_status"] == "draft" for r in csv.DictReader(f)))
            wb = load_workbook(x)
            wb["Questions"]["E2"] = "=1+1"
            wb.save(x)
            with self.assertRaisesRegex(ValueError, "Formulas"):
                import_bank(x, Path(d)/"bad.csv")

if __name__ == "__main__":
    unittest.main()
