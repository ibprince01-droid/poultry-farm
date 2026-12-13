# Innovation Layer: Live Oracle Web Dashboard & Clerk Portal

**Option Selected**: User Interface + Live Analytics Dashboard  
**Tool & Version**: Windows PowerShell 5.1 Local HTTP Server (`System.Net.HttpListener`) + HTML5/CSS/JS Frontend connected live to **Oracle Database 21c XE** (`sqlplus.exe`)  
**Target PDB**: `D_20252IMA067_PRINCE_PLTRY_DB`  

> **Note on Tool Selection (Phase 0 -> Phase VII)**:  
> In Phase 0 we proposed Python Streamlit. Because the exam Windows workstation runs Oracle 21c XE without Python/pip pre-installed, we implemented an equivalent **live browser-based interactive dashboard and clerk order portal** using PowerShell + HTML5 connected directly to our Oracle PDB via `sqlplus`. All business rules, FCR calculations, stock deductions, and weekday/holiday security locks remain strictly inside Oracle PL/SQL.

---

## 1. What It Does
1. **Live Production & Revenue KPIs**: Queries `HEN`, `CLUTCH_OBSERVATION`, `PRODUCT_INVENTORY`, `SALES_ORDER`, and calls `pkg_poultry_ops.fn_calc_fcr(16)` live from Oracle.
2. **Nutritional & District Visualizations**: Renders live charts from `vw_diet_production_summary` (14%–18% CP diets) and completed revenue by Rwandan district.
3. **Interactive Clerk Sales Order Form**: Lets a clerk submit an order, directly calling `pkg_poultry_ops.sp_process_sale(...)`.
   * On weekends (non-holidays): Creates the order, deducts inventory, records payment, and logs `ALLOWED`.
   * On weekdays or holidays: Phase VI trigger `trg_compound_sales_order` blocks the transaction (`ORA-20103`), shows the Oracle denial banner in the UI, and logs `DENIED` via autonomous transaction.
4. **Live Security & Audit Log Viewer**: Streams the latest `ALLOWED` and `DENIED` rows directly from `AUDIT_LOG`.

---

## 2. How to Connect and Run (No Hardcoded Secrets)

Set your Oracle credentials in your terminal session using placeholders (never commit real passwords):

```powershell
$env:POULTRY_DB_USER = "prince_admin"
$env:POULTRY_DB_PWD  = "<your_password>"
$env:POULTRY_DB_TNS  = "localhost:1521/d_20252ima067_prince_pltry_db"

cd C:\Users\ELOSPACE\.gemini\antigravity\scratch\poultry-farm\innovation
powershell -ExecutionPolicy Bypass -File .\start_dashboard.ps1
```

Or simply double-click [**`launch_dashboard.bat`**](launch_dashboard.bat) in Windows Explorer.

*(When running locally as the database administrator via Windows OS authentication without an active TNS listener, omitting the environment variables connects automatically via local Bequeath into `D_20252IMA067_PRINCE_PLTRY_DB`.)*

Then open your browser to: **http://localhost:8085/**

---

## 3. Screenshots
* [`screenshots/live_dashboard.png`](screenshots/live_dashboard.png) — Live dashboard displaying real PDB metrics, diet production curves, district revenue, inventory, and live `ORA-20103` weekday security enforcement in `AUDIT_LOG`.
