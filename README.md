# FoundryERP - Enterprise Foundry & Casting Management System

FoundryERP is a modular, high-density Windows desktop ERP tailored specifically for ferrous and non-ferrous foundries, casting plants, machine shops, and metal fabrication enterprises.

---

## 1. System Architecture & Tech Stack

```
FoundryERP Architecture
├── Client: Flutter Windows Desktop (x64)
│   ├── State: Riverpod 2.x
│   ├── UI: Dense ERP Layout (Label-Left, Tabbed Workspaces, Ctrl+F Quick Navigation)
│   ├── Grid & Charts: Data grids, fl_chart, pdf & excel generators
│   └── Networking: Dio with automatic JWT bearer injection & refresh
├── API: NestJS (TypeScript)
│   ├── Database ORM: TypeORM with PostgreSQL 16
│   ├── Security: JWT access + refresh tokens, bcrypt password hashing
│   ├── Engines: Numbering, Generic Master, Tax, Stock Ledger, Document Engines
│   └── API Docs: Swagger / OpenAPI 3.0 at `/api/docs`
└── Database: PostgreSQL 16
    ├── Atomic Transactions: All inventory and financial postings run in DB transactions
    ├── Universal Document Numbering: Stored procedure `next_doc_no()`
    └── Complete Audit Trail: User, company, timestamp, and revision history on all tables
```

---

## 2. Directory Structure

```
d:/IcastERP/
├── api/                        # NestJS Backend API Service
│   ├── src/
│   │   ├── common/             # Guards, decorators, DTOs, filters
│   │   ├── database/           # TypeORM Postgres connection module
│   │   └── modules/            # 16 domain feature modules
│   ├── package.json
│   └── tsconfig.json
├── app/                        # Flutter Desktop Client Application
│   ├── lib/
│   │   ├── core/               # Theme, colors, network client, storage
│   │   ├── models/             # Master and document state models
│   │   ├── providers/          # Riverpod state providers
│   │   └── views/              # Shell, masters, documents, dashboards
│   └── pubspec.yaml
├── db/                         # PostgreSQL Initialization & Seed Scripts
│   ├── docker-compose.yml      # Local Postgres 16 container definition
│   ├── init.sql                # Complete schema DDL
│   └── seeds/                  # Baseline seed data, menus, GST templates, masters
└── installer/                  # Inno Setup Windows installer script
```

---

## 3. Quickstart Guide

### Step 1: Start PostgreSQL
```powershell
cd d:\IcastERP\db
docker-compose up -d
```
The database will start on `localhost:5432` with user `postgres` and database `foundry_erp`. Initial schemas and seeds are automatically applied from `init.sql` and `seeds/`.

### Step 2: Start the NestJS Backend API
```powershell
cd d:\IcastERP\api
npm install
npm run start:dev
```
The API starts at `http://localhost:3000`. Swagger documentation is available at `http://localhost:3000/api/docs`.

### Step 3: Run the Flutter Windows Desktop Client
```powershell
cd d:\IcastERP\app
flutter pub get
flutter run -d windows
```

---

## 4. Default Login Credentials

| Role | Username | Password | Context |
| :--- | :--- | :--- | :--- |
| **System Administrator** | `admin` | `admin123` | Apex Casting Solutions Ltd. / UNIT-01 / FY 26-27 |
| **QC & Lab Head** | `qc_head` | `admin123` | Apex Casting Solutions Ltd. / UNIT-01 / FY 26-27 |

---

## 5. Extensibility: Adding Features via Configuration

### How to Add a New Master (Zero UI Code Required)
The Generic Master Engine renders any standard entity dynamically from metadata. To create a new master:
1. Define the table in PostgreSQL:
   ```sql
   CREATE TABLE custom_masters (
       id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
       company_id UUID NOT NULL REFERENCES companies(id),
       code VARCHAR(50) NOT NULL,
       name VARCHAR(150) NOT NULL,
       is_active BOOLEAN DEFAULT true,
       created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
   );
   ```
2. Register the master definition in `generic_master_definitions`:
   ```sql
   INSERT INTO generic_master_definitions (master_key, master_name, table_name, display_columns, form_fields)
   VALUES (
       'custom_master',
       'Custom Master Title',
       'custom_masters',
       '[{"key":"code","label":"Code"},{"key":"name","label":"Name"}]'::jsonb,
       '[{"key":"code","label":"Code","type":"text","required":true},{"key":"name","label":"Name","type":"text","required":true}]'::jsonb
   );
   ```
3. Add a menu record referencing `master_key = 'custom_master'`. The desktop client automatically renders the full grid, search, filter, and label-left editing dialog without writing a single line of Flutter code.

### How to Add a Document & Register
1. Register the document type code in `document_types` (e.g. `DOC_NEW`).
2. Add a numbering series rule in `number_series` (e.g. prefix `NEW/26-27/`).
3. Add the menu entry with `docType = 'DOC_NEW'`. The client renders the document form and register with search, status filters, and Excel/PDF export out of the box.

### How to Add an MIS Report
1. Register report metadata in `report_masters` with category and SQL query identifier.
2. Add an endpoint in `ReportsController` returning the aggregated dataset.
3. Access the report from the Reports Dashboard with automatic Excel export.

---

## 6. End-to-End Business Flow Summary

1. **Procure-to-Pay (P2P):**
   `Purchase Indent` → `RFQ` → `Quotation Compare` → `Purchase Order` → `Batchwise GRN` → `Stock Ledger Inward` → `Supplier Invoice` → `Accounts Payable`.
2. **Order-to-Cash (O2C):**
   `Customer Inquiry` → `Cost Estimation` → `Quotation` → `Customer Order` → `Daily Production Plan` → `Melting & Pouring` → `Heat Clearance` → `Fettling & Machining` → `QC Test Certificate` → `Dispatch Advice` → `GST Tax Invoice` (with simulated IRN hash & E-Way Bill) → `Payment Receipt`.
3. **Internal Circular Recycling:**
   Casting and stage rejections feed directly into `Convert Rejection to RM`, creating in-house foundry returns (runners and risers) credited back to the stock ledger to be recharged into the furnace for the next heat.
