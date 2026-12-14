import openpyxl

path = r"C:\Users\armen\Downloads\GRP Administrativo-Revisión por par de análisis-20260526.xlsx"
wb = openpyxl.load_workbook(path, data_only=True)
for ws in wb.worksheets:
    print(f"\n=== {ws.title} rows={ws.max_row} cols={ws.max_column}")
    shown = 0
    for row in ws.iter_rows(min_row=1, max_row=min(ws.max_row, 40), values_only=True):
        values = [str(v).strip() for v in row if v is not None and str(v).strip()]
        if values:
            print(" | ".join(values)[:320])
            shown += 1
    print(f"shown={shown}")
