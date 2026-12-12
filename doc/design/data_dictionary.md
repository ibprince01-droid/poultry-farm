# Physical & Logical Data Dictionary

**Course**: INSY 8311 & Database Development with PL/SQL  
**Student Name**: IRIHO BAHATI Prince  
**Student ID**: 20252IMA067  
**Academic Group**: Thursday Group D  
**Project Title**: Poultry Farm Management & Production Tracking System  
**Target PDB**: `D_20252IMA067_PRINCE_PLTRY_DB`  

---

## 1. Referential Actions Reference (Oracle Support & Design Rules)

| Rule | Oracle Support | What Happens When the Parent Changes | When and Why to Apply It |
| :--- | :--- | :--- | :--- |
| **ON DELETE CASCADE** | Supported | Deleting a parent row automatically deletes all child rows referencing that parent key. | Apply when child records are strictly dependent composition parts that have no independent meaning without the parent (e.g., `ORDER_ITEM` rows cannot exist without their `SALES_ORDER`). |
| **ON DELETE SET NULL** | Supported (FK column must be nullable) | Deleting a parent row sets the foreign key column in matching child rows to `NULL`, keeping the child rows intact. | Apply when child entities should survive if a lookup/reference parent is retired or discontinued (e.g., `HEN` remains on record if an experimental `DIET` is removed). |
| **NO ACTION / RESTRICT** | `NO ACTION` is Oracle's default (no clause written). `RESTRICT` keyword is not supported in Oracle. | Oracle rejects the `DELETE` on the parent row with `ORA-02292` if any matching child rows exist. | Apply to protect historical, financial, or audit integrity so active records with transactional history cannot be accidentally erased (e.g., `CUSTOMER` cannot be deleted if they have `SALES_ORDER` records). |
| **ON UPDATE CASCADE** | Not supported in Oracle | Oracle raises `ORA-02292` if a referenced parent PK is updated while child rows exist. | Not natively available in Oracle; see Section 3 for the Oracle pattern to handle key updates. |

### Handling Key Updates in Oracle Without `ON UPDATE CASCADE`
Because Oracle does not support `ON UPDATE CASCADE`, primary keys are designed as immutable surrogate keys (generated via `IDENTITY` or sequences) so they never need to change after creation. If a business key or natural code ever requires modification, we keep the surrogate PK untouched and update a non-key attribute (like `product_code` or `diet_description`). When a genuine PK migration is unavoidable, it is executed atomically inside a PL/SQL transaction using a deferred constraint (`DEFERRABLE INITIALLY DEFERRED`) or by inserting the new parent row, updating all child FKs, and deleting the old parent row before `COMMIT`.

---

## 2. Foreign-Key Decision Table (Every Foreign Key)

| Foreign Key Name | Child Table | Parent Table | Rule Chosen | Why This Rule |
| :--- | :--- | :--- | :--- | :--- |
| `fk_hen_diet` | `HEN` | `DIET` | `ON DELETE SET NULL` | Hens remain in the flock registry even if an experimental diet profile is discontinued. |
| `fk_feed_intake_diet` | `FEED_INTAKE` | `DIET` | `NO ACTION` | Historical weekly feed consumption trials must not be lost if a diet is referenced. |
| `fk_egg_prod_hen` | `EGG_PRODUCTION` | `HEN` | `ON DELETE CASCADE` | Weekly production curves belong exclusively to a bird; removing a test bird cleans its curve rows. |
| `fk_clutch_obs_hen` | `CLUTCH_OBSERVATION` | `HEN` | `ON DELETE CASCADE` | Individual oviposition records belong strictly to a specific bird and cannot exist orphaned. |
| `fk_sales_order_customer` | `SALES_ORDER` | `CUSTOMER` | `NO ACTION` | Financial sales invoices must never be lost by deleting a customer with purchase history. |
| `fk_order_item_order` | `ORDER_ITEM` | `SALES_ORDER` | `ON DELETE CASCADE` | A line item cannot exist independently without its parent sales order header. |
| `fk_order_item_product` | `ORDER_ITEM` | `PRODUCT_INVENTORY` | `NO ACTION` | Products that have been sold in past invoices must stay protected to preserve accounting history. |
| `fk_payment_order` | `PAYMENT` | `SALES_ORDER` | `NO ACTION` | Financial settlement receipts must never be wiped while an order is being audited. |

---

## 3. Table Justifications & Column-Level Data Dictionary

### Table 1: `DIET`
* **Purpose**: Stores nutritional feed formulation profiles (crude protein levels 14%–18% CP) fed to flock groups.
* **Normalization (3NF)**: All non-key columns (`crude_protein_pct`, `diet_description`, `cost_per_kg_rwf`) depend solely on `diet_id`. Extracted from raw wide rows to eliminate partial/transitive repetition of diet attributes across 12,000+ hen observations.
* **Keys**: Natural/domain key `diet_id` (14–18 representing CP%) or explicit integer PK; `crude_protein_pct` is `UNIQUE`.

| Column | Data Type | Null? | Constraint | Why / Description |
| :--- | :--- | :--- | :--- | :--- |
| `diet_id` | `NUMBER(4)` | No | `PK (pk_diet)` | Unique identifier for each feed formulation regime (e.g., 14, 15, 16, 17, 18). |
| `crude_protein_pct` | `NUMBER(5,2)` | No | `UQ (uq_diet_cp)`, `CK (ck_diet_cp)` | Formulated crude protein percentage (> 0 and <= 50) to guarantee valid nutrition ranges. |
| `diet_description` | `VARCHAR2(100)` | No | `NOT NULL` | Human-readable label describing the nutritional ration profile. |
| `cost_per_kg_rwf` | `NUMBER(8,2)` | No | `DEFAULT 550`, `CK (ck_diet_cost)` | Feed cost per kg in RWF (> 0) used for FCR and cost-of-production analytics. |
| `created_at` | `DATE` | No | `DEFAULT SYSDATE` | Audit timestamp recording when the diet formulation was registered. |

---

### Table 2: `HEN`
* **Purpose**: Represents each individual laying bird in the Hy-Line Brown flock trial and farm housing.
* **Normalization (3NF)**: Separated from weekly production records because `breed_strain`, `diet_id`, and `initial_bw_g` depend only on the bird (`hen_id`), removing partial dependencies from `(hen_id, week_no)`.
* **Keys**: Natural composite bird code `(diet * 100 + raw_hen_no)` stored as `hen_id` PK so all 40 birds across 5 diets are uniquely distinguished (`uq_hen_raw_code` on `(diet_id, raw_hen_no)`).

| Column | Data Type | Null? | Constraint | Why / Description |
| :--- | :--- | :--- | :--- | :--- |
| `hen_id` | `NUMBER(6)` | No | `PK (pk_hen)` | Unique bird identifier across the farm (derived cleanly as `diet*100 + raw_hen_no`). |
| `diet_id` | `NUMBER(4)` | Yes | `FK (fk_hen_diet)` | Nullable FK to `DIET(diet_id)` with `ON DELETE SET NULL` if a trial diet is retired. |
| `raw_hen_no` | `NUMBER(4)` | No | `NOT NULL` | Original trial hen number (1–8 within each diet group) preserved for traceability. |
| `breed_strain` | `VARCHAR2(50)` | No | `DEFAULT 'Hy-Line Brown'` | Genetic breed strain of the laying hen. |
| `initial_bw_g` | `NUMBER(6,2)` | No | `CK (ck_hen_init_bw)` | Baseline body weight in grams (> 500g) at week 18 onset of lay. |
| `status` | `VARCHAR2(20)` | No | `DEFAULT 'ACTIVE'`, `CK (ck_hen_status)` | Bird lifecycle state constrained to `ACTIVE`, `CULLED`, `SICK`, or `SOLD`. |

---

### Table 3: `FEED_INTAKE`
* **Purpose**: Tracks weekly mean daily feed consumption (g/day) per dietary regime.
* **Normalization (3NF)**: Intake is measured at the `(diet_id, week_no)` level rather than per individual hen; storing it here prevents repeating `daily_intake_g` across every hen row.
* **Keys**: Surrogate PK `intake_id` (`GENERATED BY DEFAULT ON NULL AS IDENTITY`) plus `UQ (uq_feed_intake_diet_wk)` on `(diet_id, week_no)` to prevent duplicate weekly logs.

| Column | Data Type | Null? | Constraint | Why / Description |
| :--- | :--- | :--- | :--- | :--- |
| `intake_id` | `NUMBER(10)` | No | `PK (pk_feed_intake)` | Surrogate identity key uniquely identifying each feed consumption record. |
| `diet_id` | `NUMBER(4)` | No | `FK (fk_feed_intake_diet)`, `UQ` | References `DIET(diet_id)` (`NO ACTION`); combined with `week_no` as unique business key. |
| `week_no` | `NUMBER(3)` | No | `CK (ck_feed_intake_wk)` | Production week (1–100) during which feed consumption was recorded. |
| `daily_intake_g` | `NUMBER(6,2)` | No | `CK (ck_feed_intake_g)` | Mean daily feed intake per hen in grams (> 0 and <= 300g). |
| `recorded_date` | `DATE` | No | `DEFAULT SYSDATE` | Calendar date the weekly intake measurement was recorded. |

---

### Table 4: `EGG_PRODUCTION`
* **Purpose**: Records weekly egg counts and weekly live body weights for every individual hen over weeks 1–54.
* **Normalization (3NF)**: All attributes depend strictly on the specific bird-week observation `(hen_id, week_no)`; no transitive attributes exist.
* **Keys**: Surrogate PK `production_id` (`IDENTITY`) plus `UQ (uq_egg_prod_hen_wk)` on `(hen_id, week_no)` to enforce one record per hen per week.

| Column | Data Type | Null? | Constraint | Why / Description |
| :--- | :--- | :--- | :--- | :--- |
| `production_id` | `NUMBER(10)` | No | `PK (pk_egg_production)` | Surrogate identity PK for weekly egg yield and body weight observations. |
| `hen_id` | `NUMBER(6)` | No | `FK (fk_egg_prod_hen)`, `UQ` | References `HEN(hen_id)` with `ON DELETE CASCADE`. |
| `week_no` | `NUMBER(3)` | No | `CK (ck_egg_prod_wk)` | Production week number (1–100) matching the laying curve timeline. |
| `eggs_laid` | `NUMBER(2)` | No | `DEFAULT 0`, `CK (ck_egg_prod_eggs)` | Total eggs laid by the hen in that week (0–14, catching impossible values). |
| `body_weight_g` | `NUMBER(6,2)` | Yes | `CK (ck_egg_prod_bw)` | Optional weekly live bird weight in grams (> 500g when measured). |
| `recorded_date` | `DATE` | No | `DEFAULT SYSDATE` | Observation logging date. |

---

### Table 5: `CLUTCH_OBSERVATION`
* **Purpose**: Stores the 9,608 granular individual oviposition events and egg weights from `HyLineBrown_Ind.Clutches.txt`, explicitly handling the 976 damaged/unweighed (`*`) eggs.
* **Normalization (3NF)**: Separated from `EGG_PRODUCTION` (weekly aggregate) because clutch events occur at sub-weekly day intervals (`week_no` + `day_of_week`), eliminating repeating groups within a week.
* **Keys**: Surrogate PK `clutch_obs_id` (`IDENTITY`) because multiple daily observations occur per hen.

| Column | Data Type | Null? | Constraint | Why / Description |
| :--- | :--- | :--- | :--- | :--- |
| `clutch_obs_id` | `NUMBER(10)` | No | `PK (pk_clutch_obs)` | Surrogate identity PK for each individual oviposition event. |
| `hen_id` | `NUMBER(6)` | No | `FK (fk_clutch_obs_hen)` | References `HEN(hen_id)` with `ON DELETE CASCADE`. |
| `week_no` | `NUMBER(3)` | No | `CK (ck_clutch_obs_wk)` | Integer week (0–100) parsed from raw decimal timestamp (e.g., `20` from `20.1`). |
| `day_offset` | `NUMBER(2)` | No | `CK (ck_clutch_obs_day)` | Sub-week day offset (0–9) parsed from raw decimal timestamp (e.g., `1` from `20.1`). |
| `egg_weight_g` | `NUMBER(5,2)` | Yes | `CK (ck_clutch_obs_wt)` | Individual egg weight in grams (> 0 and <= 200), or `NULL` when raw value was `*`. |
| `is_damaged_flag` | `CHAR(1)` | No | `DEFAULT 'N'`, `CK (ck_clutch_obs_dmg)` | `'Y'` when raw weight was `*` (soft-shelled/broken), `'N'` otherwise. |

---

### Table 6: `PRODUCT_INVENTORY`
* **Purpose**: Maintains real-time stock quantities, pricing, and reorder points for commercial farm SKUs (egg trays, culled hens, feed bags).
* **Normalization (3NF)**: Product master attributes (`product_name`, `unit_price_rwf`) are isolated here instead of repeating inside `ORDER_ITEM`, removing transitive dependencies.
* **Keys**: Natural SKU string `product_id` (e.g., `'P-EGG-LG'`) as PK; `product_name` is `UNIQUE`.

| Column | Data Type | Null? | Constraint | Why / Description |
| :--- | :--- | :--- | :--- | :--- |
| `product_id` | `VARCHAR2(20)` | No | `PK (pk_product_inventory)` | Unique SKU identifier for each saleable poultry farm product. |
| `product_name` | `VARCHAR2(100)` | No | `UQ (uq_prod_inv_name)` | Commercial product name, unique to avoid duplicate catalog items. |
| `product_type` | `VARCHAR2(30)` | No | `CK (ck_prod_inv_type)` | Category restricted to `'TABLE_EGG'`, `'CULLED_BIRD'`, `'FEED'`, or `'MANURE'`. |
| `unit_of_measure` | `VARCHAR2(30)` | No | `NOT NULL` | Packaging unit (`Tray (30 eggs)`, `Bag (50 kg)`, `Bird`). |
| `unit_price_rwf` | `NUMBER(10,2)` | No | `CK (ck_prod_inv_price)` | Current unit selling price in Rwandan Francs (> 0). |
| `stock_quantity` | `NUMBER(10)` | No | `DEFAULT 0`, `CK (ck_prod_inv_qty)` | Available stock units (>= 0) enforced at DB level to forbid negative stock. |
| `reorder_level` | `NUMBER(10)` | No | `DEFAULT 50`, `CK (ck_prod_inv_reorder)` | Minimum stock threshold (>= 0) triggering reorder alerts in PL/SQL cursors. |

---

### Table 7: `CUSTOMER`
* **Purpose**: Stores registered commercial buyers (supermarkets, hotels, wholesalers) and walk-in clients.
* **Normalization (3NF)**: Customer contact and district attributes depend strictly on `customer_id`, removing transitive dependencies from `SALES_ORDER`.
* **Keys**: Surrogate/code PK `customer_id`; `phone_number` is `UNIQUE` to prevent duplicate customer accounts.

| Column | Data Type | Null? | Constraint | Why / Description |
| :--- | :--- | :--- | :--- | :--- |
| `customer_id` | `VARCHAR2(20)` | No | `PK (pk_customer)` | Unique customer account code (e.g., `'CUST-001'`). |
| `customer_name` | `VARCHAR2(100)` | No | `NOT NULL` | Registered business or buyer name. |
| `phone_number` | `VARCHAR2(20)` | No | `UQ (uq_customer_phone)` | Unique mobile contact used for Rwandan MoMo verification and order alerts. |
| `email` | `VARCHAR2(100)` | Yes | `UQ (uq_customer_email)` | Optional unique contact email for invoice dispatch. |
| `district` | `VARCHAR2(50)` | No | `NOT NULL` | Rwandan administrative district (`Gasabo`, `Kicukiro`, `Nyarugenge`, etc.). |
| `address_details` | `VARCHAR2(150)` | Yes | `—` | Optional street, market, or sector delivery details. |

---

### Table 8: `SALES_ORDER`
* **Purpose**: Records commercial order headers placed by customers.
* **Normalization (3NF)**: Header details (`order_date`, `customer_id`, `order_status`) depend solely on `order_id`; line items live in `ORDER_ITEM`.
* **Keys**: Surrogate PK `order_id` (`IDENTITY` or sequence-backed `NUMBER(10)`).

| Column | Data Type | Null? | Constraint | Why / Description |
| :--- | :--- | :--- | :--- | :--- |
| `order_id` | `NUMBER(10)` | No | `PK (pk_sales_order)` | Surrogate identity PK uniquely identifying each sales order. |
| `customer_id` | `VARCHAR2(20)` | No | `FK (fk_sales_order_customer)` | References `CUSTOMER(customer_id)` (`NO ACTION` to preserve sales history). |
| `order_date` | `DATE` | No | `DEFAULT SYSDATE` | Timestamp when the order was created. |
| `order_status` | `VARCHAR2(20)` | No | `DEFAULT 'PENDING'`, `CK (ck_sales_order_status)` | Lifecycle status restricted to `'PENDING'`, `'COMPLETED'`, or `'CANCELLED'`. |
| `total_amount_rwf` | `NUMBER(12,2)` | No | `DEFAULT 0`, `CK (ck_sales_order_total)` | Total order amount in RWF (>= 0), maintained by PL/SQL procedures. |
| `created_by` | `VARCHAR2(50)` | No | `DEFAULT USER` | Oracle/app operator username who initiated the transaction. |

---

### Table 9: `ORDER_ITEM`
* **Purpose**: Junction table resolving the many-to-many relationship between `SALES_ORDER` and `PRODUCT_INVENTORY`.
* **Normalization (3NF)**: All attributes (`quantity`, `unit_price_rwf`, `line_total_rwf`) depend on the specific line item `(order_id, product_id)`, removing partial and repeating-group dependencies. Note: `unit_price_rwf` is stored here intentionally as a historical point-in-sale snapshot so future catalog price edits do not alter past invoices.
* **Keys**: Surrogate PK `item_id` (`IDENTITY`) plus `UQ (uq_order_item_ord_prod)` on `(order_id, product_id)`.

| Column | Data Type | Null? | Constraint | Why / Description |
| :--- | :--- | :--- | :--- | :--- |
| `item_id` | `NUMBER(10)` | No | `PK (pk_order_item)` | Surrogate identity PK for each order line item. |
| `order_id` | `NUMBER(10)` | No | `FK (fk_order_item_order)`, `UQ` | References `SALES_ORDER(order_id)` with `ON DELETE CASCADE`. |
| `product_id` | `VARCHAR2(20)` | No | `FK (fk_order_item_product)`, `UQ` | References `PRODUCT_INVENTORY(product_id)` (`NO ACTION`). |
| `quantity` | `NUMBER(10)` | No | `CK (ck_order_item_qty)` | Units ordered (> 0) preventing zero or negative quantity abuse. |
| `unit_price_rwf` | `NUMBER(10,2)` | No | `CK (ck_order_item_price)` | Snapshot unit price at time of sale (> 0). |
| `line_total_rwf` | `NUMBER(12,2)` | No | `CK (ck_order_item_total)` | Line subtotal (`quantity * unit_price_rwf`, > 0). |

---

### Table 10: `PAYMENT`
* **Purpose**: Logs customer payment settlements (partial or full) against sales orders.
* **Normalization (3NF)**: Separated from `SALES_ORDER` to support multiple payments or deferred settlements without repeating columns on the order header.
* **Keys**: Surrogate PK `payment_id` (`IDENTITY`) and `UQ (uq_payment_tx_ref)` on `transaction_ref`.

| Column | Data Type | Null? | Constraint | Why / Description |
| :--- | :--- | :--- | :--- | :--- |
| `payment_id` | `NUMBER(10)` | No | `PK (pk_payment)` | Surrogate identity PK for each financial receipt. |
| `order_id` | `NUMBER(10)` | No | `FK (fk_payment_order)` | References `SALES_ORDER(order_id)` (`NO ACTION`). |
| `payment_date` | `DATE` | No | `DEFAULT SYSDATE` | Settlement timestamp. |
| `amount_paid_rwf` | `NUMBER(12,2)` | No | `CK (ck_payment_amt)` | Amount paid in RWF (> 0). |
| `payment_mode` | `VARCHAR2(20)` | No | `CK (ck_payment_mode)` | Payment channel constrained to `'MOMO'`, `'BANK_TRANSFER'`, or `'CASH'`. |
| `transaction_ref` | `VARCHAR2(60)` | No | `UQ (uq_payment_tx_ref)` | Unique MoMo/Bank receipt number preventing duplicate payment entry. |

---

### Table 11: `APP_CONFIG` & `AUDIT_LOG`
* **`APP_CONFIG`**: Stores configurable business parameters (`config_key` PK, `config_value`, `description`) such as `MAX_MORTALITY_PCT`, `REORDER_ALERT_QTY`, and `STANDARD_TRAY_EGGS` (`30`) so PL/SQL logic avoids hardcoded magic numbers.
* **`AUDIT_LOG`**: Autonomous audit table (`log_id` PK, `table_name`, `operation_type`, `record_id`, `changed_by`, `change_timestamp`, `action_result` (`ALLOWED`/`DENIED`), `old_value`, `new_value`, `reason_msg`) populated by triggers in Phase VI.
