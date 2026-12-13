# Poultry Farm Management & Production Tracking System

**Academic Year**: 2026–2027 (Semester I)  
**Course**: INSY 8311 – Database Development with PL/SQL  
**Instructor**: Eric Maniraguha  
**Student Name**: IRIHO BAHATI Prince  
**Student ID**: 20252IMA067  
**Academic Group**: Thursday Group D  
**Oracle PDB Name**: `D_20252IMA067_PRINCE_PLTRY_DB` (`PRINCE_ADMIN`)  
**GitHub Repository**: [https://github.com/ibprince01-droid/poultry-farm](https://github.com/ibprince01-droid/poultry-farm)

---

## 1. Problem Statement & Objectives

### Problem Statement
Commercial egg-laying poultry farms in Rwanda frequently track daily egg collection, dietary feed consumption, flock performance, and customer sales using manual paper logbooks or isolated spreadsheets. This creates three severe operational gaps:
1. **Nutritional Blindness**: Managers cannot connect dietary crude protein levels (14%–18% CP) to weekly egg production curves and Feed Conversion Ratios (FCR).
2. **Inventory Shrinkage & Overselling**: Lack of atomic inventory checks permits negative stock balances, unrecorded cracked eggs, and inconsistent invoicing.
3. **Zero Security & Audit Accountability**: Manual spreadsheets cannot prevent unauthorized edits on restricted days or retain an immutable audit trail of denied and approved transactions.

### Objectives
* **Main Objective**: Architect, populate, secure, and deploy an enterprise-grade Oracle 21c relational database powered by PL/SQL business logic, security triggers, and an interactive web portal.
* **Specific Objectives**:
  1. Audit and normalize **12,668 empirical laying hen records** into a 12-table Third Normal Form (3NF) schema.
  2. Build modular PL/SQL procedures, functions, packages, explicit cursors (`BULK COLLECT`/`FORALL`), and window-function analytics.
  3. Enforce mandatory weekday (Mon–Fri) and upcoming-month public holiday DML restrictions using simple and compound triggers with autonomous audit logging.
  4. Validate database performance using SQL Trace and `TKPROF` and harden access via least-privilege roles (`POULTRY_CLERK`) and SQL-injection-safe bind variables.
  5. Connect a live interactive browser dashboard directly to `D_20252IMA067_PRINCE_PLTRY_DB` for real-time KPI monitoring and clerk order processing.

---

## 2. Data Source (Phase 0 & II)
* **Source Citation**: Cabezas-Garcia, E. H., Rodríguez-Aguilar, D. E., & Afanador-Téllez, G. (2022). *Individual egg production of Hy-Line Brown hens during the early laying phase in response to dietary crude protein levels*. Animal Open Space, 1, 100019. [https://doi.org/10.1016/j.anopes.2022.100019](https://doi.org/10.1016/j.anopes.2022.100019)
* **License**: Creative Commons Attribution 4.0 International (CC-BY 4.0) — zero PII.
* **Size**: **12,668 raw records** across 4 tab-delimited files in [`data/raw/`](data/raw/) (~189 KB).
* **Dataset Card & Quality Counts**: See [`data/dataset_card.md`](data/dataset_card.md) (documents 976 `*` missing egg weights and 1 unrecoverable `Week = '*'` record at row 2122).

---

## 3. Business Process Modeling (Phase I)
* **Selected Process**: Egg Collection, Stock Control, and Commercial Sales Order Fulfillment.
* **Modeling Tool**: **diagrams.net (draw.io)** across 4 swimlanes (Farm Worker, Customer, Oracle PL/SQL System, Farm Manager).
* **Artifacts**: [`docs/business_process/business_process_diagram.drawio`](docs/business_process/business_process_diagram.drawio) and [`docs/business_process/business_process_explanation.pdf`](docs/business_process/business_process_explanation.pdf).

---

## 4. Database Design (Phase II & IV)
* **Logical & Physical ERD**: ![Crow's-Foot ERD](docs/design/erd.png)
* **Normalization (UNF → 1NF → 2NF → 3NF)**: [`docs/design/normalization.md`](docs/design/normalization.md)
* **Data Dictionary & FK Decision Table**: [`docs/design/data_dictionary.md`](docs/design/data_dictionary.md)
* **12 Tables in `POULTRY_DATA`**: `DIET` (5), `HEN` (40), `FEED_INTAKE` (185), `EGG_PRODUCTION` (1,395), `CLUTCH_OBSERVATION` (9,607), `PRODUCT_INVENTORY` (6), `CUSTOMER` (10), `SALES_ORDER` (120+), `ORDER_ITEM` (120+), `PAYMENT` (110+), `APP_CONFIG` (4), `HOLIDAYS` (6), and `AUDIT_LOG`.
* **Constraints & Indexes**: 117 named constraints (`ENABLED` & `VALIDATED`, zero `SYS_C*` names) and 12 indexes in `POULTRY_IDX`.

---

## 5. How to Run (Step-by-Step Execution Order)

> **Security Note**: Never commit database passwords. Replace `<your_password>` with your local PDB password or execute via local `SYSDBA` container switch.

### Step 1 — Phase III: Create PDB, Admin User & Tablespaces
Connect to `CDB$ROOT` as `SYSDBA` and run:
```sql
@database/setup/01_create_pdb.sql
@database/setup/02_create_user.sql
@database/setup/03_tablespaces.sql
@database/setup/04_archive_log.sql
@database/setup/05_verify.sql
```

### Step 2 — Phase IV: Tables, Constraints, Indexes, Views & Data Loading
Connect to `D_20252IMA067_PRINCE_PLTRY_DB` as `prince_admin` (`<your_password>`):
```sql
@database/ddl/01_create_tables.sql
@database/ddl/02_constraints.sql
@database/ddl/03_indexes.sql
@database/ddl/04_views.sql

@database/dml/05_staging_load.sql
@database/dml/06_clean.sql
@database/dml/07_load_tables.sql

@database/tests/08_constraint_tests.sql
@database/tests/09_cascade_tests.sql
@database/tests/10_validation.sql
@queries/phase4_test_queries.sql
```

### Step 3 — Phase V: Compile & Test PL/SQL Objects and Window Analytics
```sql
@plsql/functions/05_fn_get_config_value.sql
@plsql/functions/06_fn_validate_stock_avail.sql
@plsql/functions/07_fn_calc_diet_fcr.sql
@plsql/functions/08_fn_get_hen_laying_rate.sql

@plsql/procedures/01_sp_record_egg_collection.sql
@plsql/procedures/02_sp_place_egg_order.sql
@plsql/procedures/03_sp_adjust_feed_inventory.sql
@plsql/procedures/04_sp_bulk_restock_alerts.sql

@plsql/packages/09_pkg_poultry_ops.sql
@plsql/analytics/window_analyses.sql
@tests/phase5_plsql_tests.sql
```

### Step 4 — Phase VI: Triggers, Access Control, SQLi & Auditing
```sql
@plsql/triggers/01_holidays_audit_setup.sql
@plsql/triggers/02_fn_restriction_and_audit_proc.sql
@plsql/triggers/03_simple_and_compound_triggers.sql
@plsql/triggers/04_security_and_sqli_protection.sql
@tests/phase6_security_audit_tests.sql
@queries/audit_log_queries.sql
```

### Step 5 — Phase VII: Live Defence Demo & Interactive Portal
```sql
@tests/phase7_live_demo.sql
```
Launch the live dashboard in PowerShell:
```powershell
cd innovation
powershell -ExecutionPolicy Bypass -File .\start_dashboard.ps1
```

---

## 6. PL/SQL, Triggers & Security Summary (Phase V & VI)
* **PL/SQL Design Answers**: [`plsql/README.md`](plsql/README.md) | **Test Matrix**: [`tests/phase5_test_results.md`](tests/phase5_test_results.md)
* **Procedures & Package**: `sp_record_egg_collection`, `sp_place_egg_order` (with `SAVEPOINT` partial-failure rollback), `sp_adjust_feed_inventory`, `sp_bulk_restock_alerts` (Explicit Cursor + `BULK COLLECT` + `FORALL`), all grouped with private helpers inside [`pkg_poultry_ops`](plsql/packages/09_pkg_poultry_ops.sql).
* **Functions**: `fn_calc_diet_fcr` (Diet 16 FCR = `2.162`), `fn_get_hen_laying_rate` (Hen 1401 = `80.41%`), `fn_validate_stock_avail`, `fn_get_config_value`.
* **Triggers & Auditing**:
  * `fn_check_dml_rule(SYSDATE)` denies DML on weekdays (Mon–Fri) and active holidays in the current/upcoming month window (`ADD_MONTHS`/`LAST_DAY`).
  * Simple triggers (`trg_protect_product_inventory`, `trg_protect_egg_production`) + Compound Trigger (`trg_compound_sales_order`, preventing `ORA-04091`).
  * `sp_log_audit_autonomous` uses `PRAGMA AUTONOMOUS_TRANSACTION` so `DENIED` attempts stay saved in `AUDIT_LOG`.
* **Security & TKPROF**: Least-privilege user `POULTRY_CLERK` (0 direct audit/order privileges), bind-variable SQLi prevention (`sp_secure_customer_search`), TKPROF trace comparisons in [`trace/`](trace/), and full report in [`docs/phase6_report.pdf`](docs/phase6_report.pdf).

---

## 7. Interactive Innovation (Phase VII — 8 Marks)
* **Tool Used**: PowerShell Local Web Server (`System.Net.HttpListener`) + HTML5/CSS/JS Dashboard connected live to `D_20252IMA067_PRINCE_PLTRY_DB` (`innovation/start_dashboard.ps1`).
* **Why Chosen**: Replaced the Phase 0 Streamlit plan because the exam workstation runs Oracle 21c XE without Python pre-installed; the PowerShell + Oracle bridge runs natively and communicates directly with our live PDB.
* **Capabilities**: Streams live KPIs, diet egg-yield bars, district revenue bars, inventory stock, live `AUDIT_LOG` feed, and a Clerk Sales Order form calling `pkg_poultry_ops.sp_process_sale` (subject to Phase VI weekday/holiday triggers).
* **Documentation & Live Screenshot**: [`innovation/README.md`](innovation/README.md) | [`innovation/screenshots/live_dashboard.png`](innovation/screenshots/live_dashboard.png)

---

## 8. Data Pipeline, Challenges & Future Work (Phase VII)
![End-to-End Data Pipeline](docs/pipeline/data_pipeline.png)

### Challenges & How They Were Solved
1. **Raw Data Quality & Format Issues**: `HyLineBrown_Ind.Clutches.txt` contained 976 `*` missing egg weights, 1 corrupted row (`Week='*'`), and Windows `CRLF` characters. Solved by loading verbatim text into `STG_*` staging tables first, cleaning with `TRIM`/`REPLACE`/`REGEXP_LIKE`, and capturing damaged flags cleanly.
2. **Mutating Table & Rollback Persistence**: Auditing denied/multi-row `SALES_ORDER` operations in simple row triggers risked `ORA-04091` and lost `DENIED` rows upon `RAISE_APPLICATION_ERROR`. Solved using a Compound Trigger paired with `PRAGMA AUTONOMOUS_TRANSACTION`.
3. **Testing Date-Dependent Rules on a Weekday**: Tested both weekend-allowed (`2026-12-05`) and holiday-on-weekend-denied (`2026-12-26`) scenarios reliably using Oracle `ALTER SYSTEM SET FIXED_DATE`.

### Future Work
* **IoT Scale & ORDS Integration**: Connect automated digital nesting-box scales and egg counters directly to Oracle REST Data Services (ORDS) endpoints.
* **Predictive Flock Health Alerts**: Train a seasonal time-series model over `EGG_PRODUCTION` and `FEED_INTAKE` to forecast molt onset 2 weeks early.
* **Offline Mobile Sync**: Add queued synchronization for rural farm field workers experiencing intermittent connectivity.

---

## 9. Final Presentation
* [`docs/presentation/ThursD_20252IMA067_Prince_PoultryFarm_presentation.pptx`](docs/presentation/ThursD_20252IMA067_Prince_PoultryFarm_presentation.pptx) (10 slides)

---

## 10. References (APA Format)
* Al-Naji, A., Tao, Z., & Chahl, J. (2021). Computer vision and automated monitoring systems in commercial poultry farms: A review. *Computers and Electronics in Agriculture*, 182, 106014. https://doi.org/10.1016/j.compag.2021.106014
* Cabezas-Garcia, E. H., Rodríguez-Aguilar, D. E., & Afanador-Téllez, G. (2022). Individual egg production of Hy-Line Brown hens during the early laying phase in response to dietary crude protein levels. *Animal Open Space*, 1, 100019. https://doi.org/10.1016/j.anopes.2022.100019
* National Institute of Statistics of Rwanda (NISR), & MINAGRI. (2023). *Seasonal Agricultural Survey (SAS) 2023 Annual Report: Livestock and Poultry Statistics in Rwanda*. NISR Publishing. https://www.statistics.gov.rw/publication/seasonal-agricultural-survey-2023
* Oracle Corporation. (2023). *Oracle Database PL/SQL Language Reference, 21c*. Oracle Help Center. https://docs.oracle.com/en/database/oracle/oracle-database/21/lnpls/
