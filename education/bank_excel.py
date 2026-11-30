"""Export/import an editable XLSX bank without changing runtime data."""
import argparse
import csv
from pathlib import Path
from openpyxl import Workbook, load_workbook
from openpyxl.styles import Font, PatternFill
from openpyxl.worksheet.datavalidation import DataValidation
from sync_bank import FIELDS, SOURCE_FIELDS, TARGETS

COLUMNS = FIELDS + SOURCE_FIELDS

def export_bank(src, dst):
    wb = Workbook()
    ws = wb.active
    ws.title = "Questions"
    ws.sheet_view.rightToLeft = True
    ws.append(COLUMNS)
    with open(src, encoding="utf-8-sig", newline="") as f:
        for row in csv.DictReader(f):
            ws.append([row.get(k) or ("draft" if k == "review_status" else "") for k in COLUMNS])
    for row in ws.iter_rows():
        for cell in row:
            if cell.value is not None:
                cell.data_type = "s"
    for cell in ws[1]:
        cell.font = Font(bold=True, color="FFFFFF")
        cell.fill = PatternFill("solid", fgColor="244761")
        ws.column_dimensions[cell.column_letter].width = 45 if cell.value in ("prompt", "explanation", "source_url") else 20
    ws.freeze_panes = "D2"
    ws.auto_filter.ref = ws.dimensions
    for field, formula in (("subject", '"' + ",".join(TARGETS) + '"'), ("review_status", '"draft,verified"'), ("correct_index", '"1,2,3,4"')):
        dv = DataValidation(type="list", formula1=formula, allow_blank=True)
        dv.showErrorMessage = True
        ws.add_data_validation(dv)
        col = ws.cell(1, COLUMNS.index(field)+1).column_letter
        dv.add(f"{col}2:{col}1601")
    wb.save(dst)

def import_bank(src, dst):
    wb = load_workbook(src, read_only=True, data_only=False)
    try:
        rows = wb["Questions"].iter_rows()
        if [c.value for c in next(rows)] != COLUMNS:
            raise ValueError("Unexpected workbook columns")
        data = []
        for row in rows:
            if any(c.data_type == "f" for c in row):
                raise ValueError("Formulas are not allowed in question data")
            if all(c.value is None for c in row):
                continue
            data.append(["" if c.value is None else str(c.value) for c in row])
        with open(dst, "x", encoding="utf-8-sig", newline="") as f:
            writer = csv.writer(f)
            writer.writerow(COLUMNS)
            writer.writerows(data)
    finally:
        wb.close()

if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("mode", choices=["export", "import"])
    p.add_argument("source", type=Path)
    p.add_argument("destination", type=Path)
    a = p.parse_args()
    if a.destination.exists():
        p.error("Destination already exists")
    (export_bank if a.mode == "export" else import_bank)(a.source, a.destination)
