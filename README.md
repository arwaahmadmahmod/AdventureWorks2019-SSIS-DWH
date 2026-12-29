# AdventureWorks2019 SSIS Data Warehouse

End-to-end SSIS ETL and dimensional data warehouse built on **SQL Server 2019 / AdventureWorks2019**, following the *Project-File-ADVENTUREWORKS-2019* specification.

The warehouse consolidates two sources:

- **AdventureWorks2019 OLTP** (`Sales`, `Production`, `HR`, `Person`) — loaded through a mirror landing layer.
- **Retail CSV files** (`Mashbir.csv`, `Mega.csv`, `Retailers.csv`) — loaded from a landing folder and archived after each run.

All schema objects live in **`SSIS_DB` (`dbo`)**. `SSISDB` is used only as the SSIS Catalog.

---

## Repository structure

```text
.
├── README.md
├── .gitignore
├── 04_SQL/
│   ├── 01_create_mrr_tables.sql        # TransferTable + 7 mrr* tables
│   ├── 02_create_stg_tables.sql        # 7 stg* tables
│   ├── 03_create_dim_tables.sql        # 6 Dim* tables (keys, FKs, CHECK)
│   ├── 04_create_fact_tables.sql       # 2 Fact* tables (keys, FKs)
│   └── 05_create_agent_jobs.sql        # 8 SQL Agent jobs, chaining, schedule
├── 05_SSIS/PRODPROJ_SSIS_DB/
│   ├── PRODPROJ_SSIS_DB.slnx
│   ├── PRODPROJ_SSIS_DB.dtproj
│   ├── PRODPROJ_SSIS_DB.database
│   ├── Project.params
│   ├── CM_AdventureWorks2019.conmgr
│   ├── CM_SSIS_DB.conmgr
│   └── *.dtsx                          # 17 SSIS packages
└── 02_CSV_Input/
    ├── Mashbir.csv                     # sample retail orders
    ├── Mega.csv                        # sample retail orders
    └── Retailers.csv                   # sample retailers
```

> The 208 MB `AdventureWorks2019.bak` database backup and the Arabic guide are intentionally **not** included in this repository. Restore AdventureWorks2019 from your own copy before deploying.

---

## Architecture

```text
  AdventureWorks2019 (OLTP)                     02_CSV_Input (*.csv)
             │                                            │
             │  mrrOrders, mrrDimTables                   │  mrrRetailFiles
             ▼                                            ▼
      ┌────────────────────  mrr* (mirror landing)  ────────────────────┐
      │  No PK/FK, truncated at the start of each package run           │
      │  mrrOrders mrrEmployees mrrCustomers mrrProducts                │
      │  mrrStores mrrRetailers mrrRetailOrders                          │
      └────────────────────────────┬────────────────────────────────────┘
                                   │  stg* packages (cleanse / conform / derive)
                                   ▼
      ┌────────────────────  stg* (staging)  ───────────────────────────┐
      │  stgCustomers stgEmployees stgProducts stgRetailers stgStores   │
      │  stgOrders stgRetailOrders                                      │
      └────────────────────────────┬────────────────────────────────────┘
                                   │  Dim* / Fact* packages
                                   ▼
      ┌────────────────────  DWH (dbo)  ────────────────────────────────┐
      │  Dimensions: DimCustomers, DimEmployees, DimProducts,           │
      │              DimRetailers, DimStores, DimProductsHistory (SCD2) │
      │  Facts:       FactOrders, FactRetailOrders                      │
      └─────────────────────────────────────────────────────────────────┘

  Every mrr / stg / Dim table block logs start time and row count
  into dbo.TransferTable (PackageName, TableName, Start_Date, End_Date, [Count]).
```

### Table inventory (23 tables in `SSIS_DB.dbo`)

| Layer | Tables |
| --- | --- |
| Audit (1) | `TransferTable` |
| Mirror / landing `mrr*` (7) | `mrrOrders`, `mrrEmployees`, `mrrCustomers`, `mrrProducts`, `mrrStores`, `mrrRetailers`, `mrrRetailOrders` |
| Staging `stg*` (7) | `stgOrders`, `stgRetailOrders`, `stgEmployees`, `stgCustomers`, `stgProducts`, `stgStores`, `stgRetailers` |
| Dimensions `Dim*` (6) | `DimCustomers`, `DimEmployees`, `DimProducts`, `DimProductsHistory`, `DimRetailers`, `DimStores` |
| Facts `Fact*` (2) | `FactOrders`, `FactRetailOrders` |

---

## SSIS packages (17)

All packages are in `/SSISDB/BI33/PRODPROJ_SSIS_DB` after deployment.

| # | Package | Layer | Responsibility |
| --- | --- | --- | --- |
| 1 | `mrrOrders.dtsx` | mrr | Incremental load of `Sales.SalesOrderHeader` joined to `SalesOrderDetail`, excluding orders already in `FactOrders`; keeps `SalesOrderDetailID` for deduplication |
| 2 | `mrrDimTables.dtsx` | mrr | Loads `mrrEmployees`, `mrrCustomers`, `mrrProducts`, `mrrStores` from OLTP with incremental `ModifiedDate` filters |
| 3 | `mrrRetailFiles.dtsx` | mrr | Flat-file load of `Mashbir.csv`, `Mega.csv`, `Retailers.csv` into `mrrRetailOrders` and `mrrRetailers`, then moves each source file to `Archive` |
| 4 | `stgCustomers.dtsx` | stg | Truncate + conform customer / address data into `stgCustomers` |
| 5 | `DimCustomers.dtsx` | dim | Insert new customers, update changed attributes, soft-preserve historical rows |
| 6 | `stgEmployees.dtsx` | stg | Truncate + derive `isEngineer` from `Job_Title` |
| 7 | `DimEmployees.dtsx` | dim | Upsert employees, deactivate departed employees (`isActive = 0`) |
| 8 | `stgProducts.dtsx` | stg | Truncate + conform product / subcategory / category |
| 9 | `DimProducts.dtsx` | dim | Upsert current product version; expire changed versions in `DimProductsHistory` (SCD Type 2); deactivate deleted products |
| 10 | `stgRetailers.dtsx` | stg | Truncate + conform retailers from `mrrRetailers` |
| 11 | `DimRetailers.dtsx` | dim | Upsert retailers, soft-delete inactive ones |
| 12 | `stgStores.dtsx` | stg | Truncate + merge `mrrStores` and `mrrRetailers`, assigning `isRetailer` and owner (`Emp_id` / `RetailerID`) |
| 13 | `DimStores.dtsx` | dim | Upsert stores with FK integrity and `isActive` flag (never physical `DELETE`) |
| 14 | `stgOrders.dtsx` | stg | Truncate + map `mrrOrders` to `stgOrders` |
| 15 | `FactOrders.dtsx` | fact | Append-only insert into `FactOrders`; computes `Total` in a Derived Column |
| 16 | `stgRetailOrders.dtsx` | stg | Truncate + parse CSV `dd/MM/yyyy` `InsertDate` into a `DATE` |
| 17 | `FactRetailOrders.dtsx` | fact | Lookup against `FactRetailOrders` with **No Match** redirect; append-only insert; computes `Total` in a Derived Column |

---

## Key design decisions

- **`mrr*` is a raw mirror:** no primary or foreign keys; each package truncates its own `mrr*` tables before loading, so re-runs never duplicate landing rows.
- **Incremental extraction:** OLTP `mrr*` loads filter on `ModifiedDate` greater than `ISNULL((SELECT MAX(UpdateDate) FROM ...), '1900-01-01')` where applicable.
- **`DimProducts.UpdateDate` = source `ModifiedDate`** (not `GETDATE()`), so the incremental `mrrProducts` watermark stays in sync across runs.
- **SCD Type 2 for products:** `DimProductsHistory` has composite PK `(productID, Insert_Date)`; `End_Date IS NULL` identifies the current version.
- **Deleted-product guard:** `DimProducts` wraps its "Handle Deleted Products" step in `IF EXISTS (SELECT 1 FROM dbo.stgProducts)` so a weekly run with an empty staging table cannot deactivate all products.
- **No physical deletes on dimensions:** `DimStores` is referenced by `FK_FactRetailOrders_Store`, so retired rows are marked `isActive = 0`.
- **Single-owner stores:** `DimStores` FKs to `DimEmployees` and `DimRetailers`; `CK_DimStores_OneOwner` enforces `(isRetailer = 0 AND Emp_id IS NOT NULL)` or `(isRetailer = 1 AND RetailerID IS NOT NULL)`.
- **Fact `Total`:** computed in SSIS Derived Column, not in staging:
  `Total = (DT_CY)(Qty * Price * (1 - Discount) * 1.17)` (17% VAT included).
- **Append-only facts:** `mrrOrders` excludes orders already in `FactOrders` and `FactRetailOrders.dtsx` uses a Lookup **No Match** path; fact packages never `TRUNCATE` the destination.
- **CSV date parsing:** `InsertDate` arrives as `dd/MM/yyyy` text and is converted with
  `(DT_DBDATE)(SUBSTRING(InsertDate,7,4) + "-" + SUBSTRING(InsertDate,4,2) + "-" + SUBSTRING(InsertDate,1,2))`.
- **Run audit:** every `mrr*`, `stg*`, and `Dim*` load block uses `Set TableName` → `Get StartDate` → `Log` into `TransferTable` with four parameters: `0 System::PackageName NVARCHAR`, `1 User::TableName NVARCHAR`, `2 User::StartDate DATE`, `3 User::RowCount LONG`.

---

## Deployment

1. **Restore** `AdventureWorks2019` on the target SQL Server instance.
2. **Create the warehouse schema** by executing `04_SQL/01_create_mrr_tables.sql` through `04_SQL/04_create_fact_tables.sql` in order in SSMS (one-time DDL; SSIS only moves data).
3. **Open** `05_SSIS/PRODPROJ_SSIS_DB/PRODPROJ_SSIS_DB.slnx` in Visual Studio with SQL Server Integration Services Projects installed.
4. **Verify connection managers:**
   - `CM_AdventureWorks2019` → source OLTP server / `AdventureWorks2019`
   - `CM_SSIS_DB` → target server / `SSIS_DB`
   - Flat-file connection paths in `mrrRetailFiles.dtsx` → your local `02_CSV_Input` folder
5. **Deploy** the project to the SSIS Catalog as `/SSISDB/BI33/PRODPROJ_SSIS_DB` (or update `@CatalogFolder` in `05_create_agent_jobs.sql` to match your folder).
6. **Grant Modify** on `02_CSV_Input` to the SQL Server Agent service account, because `mrrRetailFiles` moves processed CSVs to `02_CSV_Input\Archive`.
7. **Create the jobs** by running `04_SQL/05_create_agent_jobs.sql` in SSMS. It is re-runnable: it drops and recreates only the 8 project jobs.

---

## SQL Agent scheduling

Only `MrrLoadingJob` has a schedule; the other seven jobs are started sequentially via `sp_start_job` in the final step of the previous job. This prevents overlapping packages.

| Order | Job | Steps | Next job started |
| --- | --- | --- | --- |
| 1 | `MrrLoadingJob` | `mrrOrders` → `mrrDimTables` → `mrrRetailFiles` | `Cus_Stg2DimJob` |
| 2 | `Cus_Stg2DimJob` | `stgCustomers` → `DimCustomers` | `Emp_Stg2DimJob` |
| 3 | `Emp_Stg2DimJob` | `stgEmployees` → `DimEmployees` | `Prd_Stg2DimJob` |
| 4 | `Prd_Stg2DimJob` | `stgProducts` → `DimProducts` | `Rtl_Stg2DimJob` |
| 5 | `Rtl_Stg2DimJob` | `stgRetailers` → `DimRetailers` | `Str_Stg2DimJob` |
| 6 | `Str_Stg2DimJob` | `stgStores` → `DimStores` | `FactOrders_Stg2DWHJob` |
| 7 | `FactOrders_Stg2DWHJob` | `stgOrders` → `FactOrders` | `FactRetailOrders_Stg2DWHJob` |
| 8 | `FactRetailOrders_Stg2DWHJob` | `stgRetailOrders` → `FactRetailOrders` | *(end of chain)* |

**Schedule:** `Weekly_Sunday_0400` — every Sunday at 04:00 (`freq_type = 8`, `freq_interval = 1`, `active_start_time = 160000`).

> `mrrRetailFiles` archives the three CSVs on every run. To re-run the chain, copy `Mashbir.csv`, `Mega.csv`, and `Retailers.csv` back into `02_CSV_Input` first.

---

## Verification

Check loaded row counts:

```sql
USE SSIS_DB;
GO
SELECT 'DimCustomers' AS TableName, COUNT(*) AS Rows FROM dbo.DimCustomers
UNION ALL SELECT 'DimEmployees',      COUNT(*) FROM dbo.DimEmployees
UNION ALL SELECT 'DimProducts',       COUNT(*) FROM dbo.DimProducts
UNION ALL SELECT 'DimProductsHistory',COUNT(*) FROM dbo.DimProductsHistory
UNION ALL SELECT 'DimRetailers',      COUNT(*) FROM dbo.DimRetailers
UNION ALL SELECT 'DimStores',         COUNT(*) FROM dbo.DimStores
UNION ALL SELECT 'FactOrders',        COUNT(*) FROM dbo.FactOrders
UNION ALL SELECT 'FactRetailOrders',  COUNT(*) FROM dbo.FactRetailOrders;
```

Check package run audit trail:

```sql
SELECT TOP (50) PackageName, TableName, Start_Date, End_Date, [Count]
FROM SSIS_DB.dbo.TransferTable
ORDER BY Start_Date DESC;
```

Check SQL Agent job outcomes:

```sql
USE msdb;
GO
SELECT j.name AS JobName,
       h.run_date,
       h.run_time,
       CASE h.run_status WHEN 1 THEN 'Succeeded'
                         WHEN 0 THEN 'Failed'
                         ELSE 'Other' END AS Status,
       h.message
FROM dbo.sysjobhistory h
JOIN dbo.sysjobs j ON j.job_id = h.job_id
WHERE j.name LIKE '%Job'
  AND h.step_id = 0
ORDER BY h.run_date DESC, h.run_time DESC;
```

Check deployed packages in the SSIS Catalog:

```sql
USE SSISDB;
GO
SELECT p.name AS PackageName
FROM catalog.folders f
JOIN catalog.projects pr ON pr.folder_id = f.folder_id
JOIN catalog.packages p ON p.project_id = pr.project_id
WHERE f.name = N'BI33' AND pr.name = N'PRODPROJ_SSIS_DB'
ORDER BY p.name;
```
