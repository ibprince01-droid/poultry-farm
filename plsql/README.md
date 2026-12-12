# Phase V — PL/SQL Development Design & Architecture

**Course**: INSY 8311 & Database Development with PL/SQL  
**Student Name**: IRIHO BAHATI Prince  
**Student ID**: 20252IMA067  
**Academic Group**: Thursday Group D  
**Project**: Poultry Farm Management & Production Tracking System  
**Target PDB**: `D_20252IMA067_PRINCE_PLTRY_DB`  

---

## Answers to Phase V Design Questions

### 1. Which business problem does each of your procedures and functions solve, and why should that logic live in the database rather than in the application?
* **`sp_record_egg_collection`**: Atomically records a bird's weekly egg count and body weight into `EGG_PRODUCTION` while converting eggs into commercial trays (`STANDARD_TRAY_EGGS` from `APP_CONFIG`) and incrementing `PRODUCT_INVENTORY`.
* **`sp_place_egg_order`**: Handles end-to-end commercial sales invoicing—locking inventory rows (`FOR UPDATE`), verifying stock, creating `SALES_ORDER`, inserting `ORDER_ITEM`, deducting `PRODUCT_INVENTORY`, and recording `PAYMENT` inside one atomic transaction.
* **`sp_adjust_feed_inventory`**: Safely adjusts feed bag stock levels with boundary checks (`stock + delta >= 0`) and records the net delta applied.
* **`sp_bulk_restock_alerts`**: Uses an explicit cursor with `BULK COLLECT` and `FORALL` to scan all SKUs at or below `reorder_level` and bulk-insert restock warnings into `AUDIT_LOG`.
* **`fn_calc_diet_fcr`**: Calculates the biological Feed Conversion Ratio (kg feed consumed / kg egg mass produced) for a given dietary protein group.
* **`fn_validate_stock_avail`**: Pre-validates whether requested order quantities can be fulfilled from current stock (`AVAILABLE` vs `INSUFFICIENT`).
* **`fn_get_config_value`**: Dynamically retrieves business constants from `APP_CONFIG`.
* **`fn_get_hen_laying_rate`**: Computes laying efficiency percentage for an individual bird across its observed weeks.
* **`pkg_poultry_ops`**: Consolidates all core farm operations into a single modular package with private internal helpers (`fn_priv_compute_line_total`, `sp_priv_log_action`).

**Why this logic lives in the database (Oracle PL/SQL) rather than the application**:
1. **Single Source of Truth**: Whether data enters via the Streamlit app, SQL Developer, or a batch job, the exact same validation, stock deduction, and pricing rules run.
2. **Row-Level Concurrency Control**: Using `SELECT ... FOR UPDATE` inside PL/SQL prevents race conditions when two clerks sell the last egg trays simultaneously.
3. **Reduced Network Round-Trips**: Multi-step order creation executes inside Oracle in one call instead of 5 separate SQL round-trips from client code.

---

### 2. How will your code keep working if the data type or size of a column changes later?
Every parameter, local variable, and record buffer in all procedures, functions, and packages uses Oracle anchored declarations (**`%TYPE`** and **`%ROWTYPE`**), such as:
* `p_product_id IN product_inventory.product_id%TYPE`
* `v_stock product_inventory.stock_quantity%TYPE`
* `v_order_rec sales_order%ROWTYPE`

If a column later expands (for example, `product_id` changing from `VARCHAR2(20)` to `VARCHAR2(40)` or `unit_price_rwf` changing from `NUMBER(10,2)` to `NUMBER(14,2)`), Oracle automatically invalidates and recompiles dependent PL/SQL objects using the updated dictionary metadata—preventing truncation or `ORA-06502` numeric/value errors.

---

### 3. Which values in your code might change in the future, and how will you avoid writing them directly into the code?
Business parameters that change over time—such as eggs per commercial tray (`30`), default reorder threshold (`50`), VAT exemption rate (`0`), and maximum single-line order quantity (`500`)—are **never hardcoded** as magic numbers in PL/SQL. Instead, they are stored in the `APP_CONFIG` table and fetched dynamically at runtime via `fn_get_config_value('STANDARD_TRAY_EGGS')`. Changing a business rule requires a simple `UPDATE app_config` rather than editing and recompiling PL/SQL code.

---

### 4. Which Oracle errors can each subprogram raise, and how will you turn them into messages a user can understand?
* **Predefined Oracle Exceptions Handled**:
  * `NO_DATA_FOUND`: Raised when looking up a non-existent `customer_id`, `product_id`, `hen_id`, or `config_key` -> translated into clear messages like `"Customer ID CUST-999 was not found in the farm registry."`
  * `DUP_VAL_ON_INDEX`: Raised if a duplicate `transaction_ref` or `(hen_id, week_no)` is submitted -> translated into `"Duplicate transaction reference: this payment receipt was already recorded."`
  * `VALUE_ERROR` / `ZERO_DIVIDE`: Guarded when calculating Feed Conversion Ratio or laying rates if egg mass or observation weeks equal zero -> safely returns `0` or raises a clear diagnostic.
* **User-Defined Exceptions (`-20001` to `-20010`)**:
  * `e_insufficient_stock` (`-20001`): `"Insufficient inventory for product P-EGG-LG: requested 5000, available 1500."`
  * `e_invalid_quantity` (`-20002`): `"Order quantity must be greater than zero."`
  * `e_invalid_payment_mode` (`-20003`): `"Unsupported payment mode; use MOMO, BANK_TRANSFER, or CASH."`

---

### 5. Where should each COMMIT happen: inside the procedure or in the program that calls it? Why?
* **Design Principle**: Transaction boundaries (`COMMIT` / `ROLLBACK`) belong to the **caller** (the orchestrating client block or top-level API procedure), NOT blindly inside low-level helper procedures.
* **Implementation in This Project**:
  * Low-level procedures (`sp_record_egg_collection`, `sp_adjust_feed_inventory`) do **not** issue `COMMIT`, allowing a caller to bundle multiple calls into a single atomic unit of work or roll back cleanly if a later step fails.
  * Multi-step transactional orchestrators (`sp_place_egg_order`) establish an explicit `SAVEPOINT sp_order_start` at entry; if any sub-step fails (e.g., invalid payment after inserting the order header), it executes `ROLLBACK TO sp_order_start` before raising the clean error—guaranteeing all-or-nothing atomicity while letting the caller control the outer `COMMIT` (or optionally passing `p_auto_commit BOOLEAN DEFAULT FALSE`).

---

### 6. What does each window-function result tell you about your business, and what decision could someone make from it?
1. **`RANK() / DENSE_RANK()` (Top-Performing Hens per Diet)**: Ranks every hen within its 14%–18% CP diet group by cumulative eggs laid. Managers use this to identify high-persistence genetic traits and determine which CP ration produces the best return on feed cost.
2. **`LAG()` (Week-over-Week Laying Drop Detection)**: Compares each hen's current `eggs_laid` against its previous week (`LAG(eggs_laid)`). A drop of $\ge 3$ eggs/week flags potential early disease, heat stress, or feed interruption for immediate veterinary inspection.
3. **`SUM() OVER (...)` (Cumulative Revenue Running Total by District)**: Tracks cumulative RWF revenue across dates partitioned by district (`Gasabo`, `Nyarugenge`, `Kicukiro`, etc.), enabling sales managers to prioritize delivery truck routes toward fastest-growing markets.
4. **`AVG() OVER (ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)` (3-Week Moving Average Egg Curve)**: Smooths weekly biological fluctuations per diet group so procurement officers can forecast egg tray supply 2–3 weeks ahead for supermarket contracts.

---

### 7. How will you prove that every object you created compiled without errors?
Every object is verified by querying Oracle's data dictionary immediately after execution:
```sql
SELECT object_name, object_type, status
FROM all_objects
WHERE owner = 'PRINCE_ADMIN'
  AND object_type IN ('PROCEDURE', 'FUNCTION', 'PACKAGE', 'PACKAGE BODY')
ORDER BY object_type, object_name;
```
All objects must report `STATUS = 'VALID'`, and `all_errors` must return 0 rows.

---

### 8. Naming Convention Used and Why It Matters
| Object / Element | Prefix | Example |
| :--- | :--- | :--- |
| Stored Procedure | `sp_` | `sp_place_egg_order` |
| Stored Function | `fn_` | `fn_calc_diet_fcr` |
| Package | `pkg_` | `pkg_poultry_ops` |
| Explicit Cursor | `cur_` | `cur_low_stock` |
| User-Defined Exception | `e_` | `e_insufficient_stock` |
| Parameter | `p_` | `p_customer_id` |
| Local Variable | `v_` | `v_unit_price` |
| Constant | `c_` | `c_max_eggs_wk` |
| Table / Collection Type | `t_` | `t_low_stock_tab` |

Consistent prefixes immediately distinguish parameters from database column names—preventing silent SQL shadowing bugs (e.g., `WHERE customer_id = p_customer_id` instead of `WHERE customer_id = customer_id`)—and make maintenance effortless for any reviewer.
