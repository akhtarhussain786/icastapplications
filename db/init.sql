-- =============================================================================
-- FoundryERP Database Schema - Production Phase 1 & Complete Module Extension
-- =============================================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- =============================================================================
-- 1. ORGANIZATION, AUTH, ROLES & MENU
-- =============================================================================

CREATE TABLE IF NOT EXISTS companies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(30) UNIQUE NOT NULL,
    name VARCHAR(200) NOT NULL,
    gstin VARCHAR(15),
    pan VARCHAR(10),
    address TEXT,
    city VARCHAR(100),
    state VARCHAR(100),
    state_code VARCHAR(2),
    pincode VARCHAR(10),
    phone VARCHAR(30),
    email VARCHAR(120),
    website VARCHAR(150),
    logo_url TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS units (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(30) NOT NULL,
    name VARCHAR(150) NOT NULL,
    address TEXT,
    city VARCHAR(100),
    state VARCHAR(100),
    state_code VARCHAR(2),
    pincode VARCHAR(10),
    phone VARCHAR(30),
    email VARCHAR(120),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_company_unit_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS financial_years (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(20) NOT NULL, -- e.g. '26-27'
    name VARCHAR(100) NOT NULL, -- e.g. 'FY 2026-2027'
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    is_closed BOOLEAN DEFAULT false,
    is_current BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_company_fy_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS departments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(30) NOT NULL,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_dept_company_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS shifts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(30) NOT NULL,
    name VARCHAR(100) NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    is_night_shift BOOLEAN DEFAULT false,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_shift_company_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS holiday_templates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(30) NOT NULL,
    name VARCHAR(100) NOT NULL,
    year INT NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_holiday_tmpl_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS holiday_template_days (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    template_id UUID NOT NULL REFERENCES holiday_templates(id) ON DELETE CASCADE,
    holiday_date DATE NOT NULL,
    name VARCHAR(100) NOT NULL,
    is_optional BOOLEAN DEFAULT false
);

CREATE TABLE IF NOT EXISTS roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    is_system BOOLEAN DEFAULT false,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES companies(id) ON DELETE SET NULL,
    default_unit_id UUID REFERENCES units(id) ON DELETE SET NULL,
    username VARCHAR(60) UNIQUE NOT NULL,
    email VARCHAR(120) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(150) NOT NULL,
    phone VARCHAR(30),
    role_id UUID REFERENCES roles(id) ON DELETE SET NULL,
    is_superadmin BOOLEAN DEFAULT false,
    is_active BOOLEAN DEFAULT true,
    last_login_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS menu_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    parent_id UUID REFERENCES menu_items(id) ON DELETE CASCADE,
    code VARCHAR(80) UNIQUE NOT NULL,
    title VARCHAR(120) NOT NULL,
    icon VARCHAR(60),
    route VARCHAR(150),
    module VARCHAR(60) NOT NULL, -- MASTERS, PATTERN SHOP, MARKETING, PURCHASE, STORES, PLANNING, PRODUCTION, MACHINE SHOP, JOB WORK, SALES, QC, MAINTENANCE, REGISTERS, REPORTS, OPTIONS, DASHBOARD
    sort_order INT DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    is_master BOOLEAN DEFAULT false,
    master_key VARCHAR(80),
    doc_type VARCHAR(60),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS role_permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    role_id UUID NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    menu_item_id UUID NOT NULL REFERENCES menu_items(id) ON DELETE CASCADE,
    can_view BOOLEAN DEFAULT false,
    can_add BOOLEAN DEFAULT false,
    can_edit BOOLEAN DEFAULT false,
    can_delete BOOLEAN DEFAULT false,
    can_print BOOLEAN DEFAULT false,
    can_export BOOLEAN DEFAULT false,
    can_approve BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_role_menu_perm UNIQUE (role_id, menu_item_id)
);

-- =============================================================================
-- 2. NUMBER SERIES & DOCUMENT ENGINE CORE
-- =============================================================================

CREATE TABLE IF NOT EXISTS number_series (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id) ON DELETE CASCADE,
    doc_type VARCHAR(60) NOT NULL, -- 'PO', 'GRN', 'SO', 'INVOICE', 'MELTING', etc.
    prefix VARCHAR(30) NOT NULL,
    suffix VARCHAR(30),
    current_no INT NOT NULL DEFAULT 0,
    padding_length INT NOT NULL DEFAULT 5,
    reset_frequency VARCHAR(20) DEFAULT 'YEARLY', -- 'YEARLY', 'MONTHLY', 'NEVER'
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_num_series UNIQUE (company_id, doc_type, prefix)
);

-- Next Document Number Generation Function
CREATE OR REPLACE FUNCTION next_doc_no(
    p_company_id UUID,
    p_fy_id UUID,
    p_doc_type VARCHAR
) RETURNS VARCHAR AS $$
DECLARE
    v_series RECORD;
    v_fy_code VARCHAR(20) := '';
    v_next_val INT;
    v_formatted_num VARCHAR(100);
BEGIN
    IF p_fy_id IS NOT NULL THEN
        SELECT code INTO v_fy_code FROM financial_years WHERE id = p_fy_id;
    END IF;

    -- Lock the series record to prevent race conditions
    SELECT * INTO v_series 
    FROM number_series
    WHERE company_id = p_company_id AND doc_type = p_doc_type AND is_active = true
    FOR UPDATE;

    IF NOT FOUND THEN
        -- Create default series if none exists
        INSERT INTO number_series (company_id, fy_id, doc_type, prefix, current_no, padding_length)
        VALUES (p_company_id, p_fy_id, p_doc_type, UPPER(p_doc_type), 1, 5)
        RETURNING * INTO v_series;
        v_next_val := 1;
    ELSE
        v_next_val := v_series.current_no + 1;
        UPDATE number_series 
        SET current_no = v_next_val, updated_at = CURRENT_TIMESTAMP
        WHERE id = v_series.id;
    END IF;

    -- Format: PREFIX/00159/26-27 or PREFIX/00159
    v_formatted_num := v_series.prefix || '/' || LPAD(v_next_val::TEXT, v_series.padding_length, '0');
    IF v_fy_code <> '' AND v_fy_code IS NOT NULL THEN
        v_formatted_num := v_formatted_num || '/' || v_fy_code;
    END IF;

    RETURN v_formatted_num;
END;
$$ LANGUAGE plpgsql;

CREATE TABLE IF NOT EXISTS document_attachments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    doc_type VARCHAR(60) NOT NULL,
    doc_id UUID NOT NULL,
    file_name VARCHAR(255) NOT NULL,
    file_path TEXT NOT NULL,
    file_size BIGINT,
    mime_type VARCHAR(100),
    uploaded_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS document_approvals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    doc_type VARCHAR(60) NOT NULL,
    doc_id UUID NOT NULL,
    action VARCHAR(30) NOT NULL, -- 'SUBMIT', 'APPROVE', 'REJECT', 'CANCEL'
    status_from VARCHAR(30),
    status_to VARCHAR(30),
    user_id UUID REFERENCES users(id),
    comments TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================================
-- 3. GENERIC MASTER ENGINE REGISTRY
-- =============================================================================

CREATE TABLE IF NOT EXISTS master_definitions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    master_key VARCHAR(80) UNIQUE NOT NULL,
    title VARCHAR(120) NOT NULL,
    table_name VARCHAR(100) NOT NULL,
    singular_name VARCHAR(80) NOT NULL,
    category VARCHAR(60) DEFAULT 'CORE',
    icon VARCHAR(60),
    is_custom BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS master_field_definitions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    master_id UUID NOT NULL REFERENCES master_definitions(id) ON DELETE CASCADE,
    field_name VARCHAR(80) NOT NULL,
    label VARCHAR(120) NOT NULL,
    data_type VARCHAR(40) NOT NULL, -- 'string', 'number', 'boolean', 'date', 'select', 'lookup', 'textarea'
    is_required BOOLEAN DEFAULT false,
    is_unique BOOLEAN DEFAULT false,
    lookup_master_key VARCHAR(80),
    lookup_display_field VARCHAR(80),
    lookup_value_field VARCHAR(80),
    default_value TEXT,
    select_options JSONB,
    grid_visible BOOLEAN DEFAULT true,
    grid_order INT DEFAULT 0,
    form_order INT DEFAULT 0,
    validation_regex VARCHAR(255),
    is_active BOOLEAN DEFAULT true,
    CONSTRAINT uq_master_field UNIQUE (master_id, field_name)
);

-- =============================================================================
-- 4. TAX ENGINE & STOCK LEDGER
-- =============================================================================

CREATE TABLE IF NOT EXISTS gst_tax_templates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(120) NOT NULL,
    cgst_rate NUMERIC(6,2) DEFAULT 0,
    sgst_rate NUMERIC(6,2) DEFAULT 0,
    igst_rate NUMERIC(6,2) DEFAULT 0,
    cess_rate NUMERIC(6,2) DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS hsn_code_gst_template_mappings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES companies(id) ON DELETE CASCADE,
    hsn_code VARCHAR(20) NOT NULL,
    description TEXT,
    gst_tax_template_id UUID REFERENCES gst_tax_templates(id),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS stock_ledger (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    posting_date TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    item_id UUID NOT NULL,
    item_code VARCHAR(80) NOT NULL,
    item_name VARCHAR(200),
    stock_type VARCHAR(40) NOT NULL, -- 'RM', 'FG', 'Pattern', 'Core', 'Consumable', 'Scrap'
    location_id UUID,
    location_name VARCHAR(100),
    batch_heat_no VARCHAR(100),
    qty_in NUMERIC(15,4) DEFAULT 0,
    qty_out NUMERIC(15,4) DEFAULT 0,
    uom VARCHAR(30) DEFAULT 'NOS',
    rate NUMERIC(15,4) DEFAULT 0,
    amount NUMERIC(15,4) DEFAULT 0,
    source_doc_type VARCHAR(60) NOT NULL,
    source_doc_id UUID NOT NULL,
    source_doc_no VARCHAR(100) NOT NULL,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_stock_ledger_item ON stock_ledger(company_id, item_id);
CREATE INDEX IF NOT EXISTS idx_stock_ledger_batch ON stock_ledger(company_id, batch_heat_no);
CREATE INDEX IF NOT EXISTS idx_stock_ledger_date ON stock_ledger(company_id, posting_date);

-- =============================================================================
-- 5. MASTER TABLES
-- =============================================================================

CREATE TABLE IF NOT EXISTS states (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(10) UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    state_code VARCHAR(2) NOT NULL,
    country VARCHAR(60) DEFAULT 'India',
    is_active BOOLEAN DEFAULT true
);

CREATE TABLE IF NOT EXISTS cities (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    state_id UUID REFERENCES states(id),
    code VARCHAR(30) NOT NULL,
    name VARCHAR(100) NOT NULL,
    is_active BOOLEAN DEFAULT true
);

CREATE TABLE IF NOT EXISTS customers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(200) NOT NULL,
    customer_type VARCHAR(50) DEFAULT 'STANDARD',
    gstin VARCHAR(15),
    pan VARCHAR(10),
    contact_person VARCHAR(100),
    phone VARCHAR(30),
    email VARCHAR(120),
    billing_address TEXT,
    shipping_address TEXT,
    state VARCHAR(100),
    state_code VARCHAR(2),
    city VARCHAR(100),
    pincode VARCHAR(10),
    credit_days INT DEFAULT 30,
    credit_limit NUMERIC(15,2) DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_customer_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS suppliers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(200) NOT NULL,
    supplier_type VARCHAR(50) DEFAULT 'STANDARD',
    gstin VARCHAR(15),
    pan VARCHAR(10),
    contact_person VARCHAR(100),
    phone VARCHAR(30),
    email VARCHAR(120),
    address TEXT,
    state VARCHAR(100),
    state_code VARCHAR(2),
    city VARCHAR(100),
    pincode VARCHAR(10),
    credit_days INT DEFAULT 30,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_supplier_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS metals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    grade VARCHAR(80),
    density NUMERIC(10,4),
    pouring_temp_min NUMERIC(8,2),
    pouring_temp_max NUMERIC(8,2),
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_metal_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS patterns (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    customer_id UUID REFERENCES customers(id),
    material VARCHAR(80), -- Wood, Aluminum, CI, etc.
    cavity_count INT DEFAULT 1,
    box_size VARCHAR(100),
    moldbox_id UUID,
    shrinkage NUMERIC(5,2),
    status VARCHAR(40) DEFAULT 'ACTIVE', -- ACTIVE, IN_MAINTENANCE, RETIRED
    total_life_cycles INT DEFAULT 50000,
    current_life_cycles INT DEFAULT 0,
    location VARCHAR(100),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_pattern_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS castings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(200) NOT NULL,
    customer_id UUID REFERENCES customers(id),
    pattern_id UUID REFERENCES patterns(id),
    metal_id UUID REFERENCES metals(id),
    drawing_no VARCHAR(100),
    revision_no VARCHAR(20),
    net_weight NUMERIC(12,4) NOT NULL DEFAULT 0,
    gross_weight NUMERIC(12,4) NOT NULL DEFAULT 0,
    yield_pct NUMERIC(6,2),
    hsn_code VARCHAR(20),
    gst_template_id UUID REFERENCES gst_tax_templates(id),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_casting_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS purchase_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(200) NOT NULL,
    category VARCHAR(60), -- Raw Material, Ferro Alloy, Inoculant, Sand, Chemical, Refractory, Consumable, Spare
    item_type VARCHAR(40) DEFAULT 'RM',
    uom VARCHAR(30) DEFAULT 'KG',
    hsn_code VARCHAR(20),
    gst_template_id UUID REFERENCES gst_tax_templates(id),
    min_order_qty NUMERIC(12,2) DEFAULT 1,
    reorder_level NUMERIC(12,2) DEFAULT 0,
    standard_rate NUMERIC(15,4) DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_purchase_item_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS foundry_returns_master (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    return_type VARCHAR(60), -- Runner Riser, Rejected Casting, Slag, Floor Scrap
    metal_id UUID REFERENCES metals(id),
    scrap_rate NUMERIC(15,4) DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_foundry_returns_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS charges (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    charge_type VARCHAR(50), -- FREIGHT, PACKING, FORWARDING, MISC
    hsn_code VARCHAR(20),
    default_pct NUMERIC(6,2) DEFAULT 0,
    default_amount NUMERIC(15,2) DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_charge_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS service_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    sac_code VARCHAR(20),
    default_rate NUMERIC(15,4) DEFAULT 0,
    gst_template_id UUID REFERENCES gst_tax_templates(id),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_service_item_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS fg_rates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    casting_id UUID NOT NULL REFERENCES castings(id) ON DELETE CASCADE,
    customer_id UUID REFERENCES customers(id),
    rate_per_kg NUMERIC(15,4) DEFAULT 0,
    rate_per_piece NUMERIC(15,4) DEFAULT 0,
    effective_from DATE NOT NULL,
    effective_to DATE,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS rm_rates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    purchase_item_id UUID NOT NULL REFERENCES purchase_items(id) ON DELETE CASCADE,
    supplier_id UUID REFERENCES suppliers(id),
    rate NUMERIC(15,4) NOT NULL,
    effective_from DATE NOT NULL,
    effective_to DATE,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS cores (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    casting_id UUID REFERENCES castings(id),
    core_box_no VARCHAR(80),
    sand_type VARCHAR(80),
    resin_pct NUMERIC(5,2),
    weight NUMERIC(10,4) DEFAULT 0,
    binder_type VARCHAR(80),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_core_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS assemblies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(200) NOT NULL,
    drawing_no VARCHAR(100),
    total_weight NUMERIC(12,4) DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_assembly_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS employees (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100),
    email VARCHAR(120),
    phone VARCHAR(30),
    designation VARCHAR(100),
    payroll_type VARCHAR(60) DEFAULT 'Company', -- 'Company', 'Contractor', 'Employee of contractor'
    contractor_name VARCHAR(150),
    joining_date DATE,
    payrun_dept_id UUID REFERENCES departments(id),
    shift_id UUID REFERENCES shifts(id),
    holiday_template_id UUID REFERENCES holiday_templates(id),
    address TEXT,
    pan VARCHAR(10),
    aadhaar VARCHAR(20),
    bank_account_no VARCHAR(50),
    bank_ifsc VARCHAR(20),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_employee_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS employee_departments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    department_id UUID NOT NULL REFERENCES departments(id) ON DELETE CASCADE,
    CONSTRAINT uq_emp_dept UNIQUE (employee_id, department_id)
);

-- Equipment and Maintenance Masters
CREATE TABLE IF NOT EXISTS equipments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    category VARCHAR(80),
    location VARCHAR(100),
    serial_no VARCHAR(100),
    model_no VARCHAR(100),
    capacity VARCHAR(100),
    installation_date DATE,
    status VARCHAR(40) DEFAULT 'OPERATIONAL', -- 'OPERATIONAL', 'BREAKDOWN', 'MAINTENANCE'
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_equipment_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS furnaces (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    furnace_type VARCHAR(80) DEFAULT 'INDUCTION',
    capacity_kg NUMERIC(10,2) NOT NULL,
    power_rating_kw NUMERIC(10,2),
    lining_life_heats INT DEFAULT 150,
    current_heats_on_lining INT DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_furnace_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS ladles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    ladle_type VARCHAR(60) DEFAULT 'BOTTOM_POUR',
    capacity_kg NUMERIC(10,2) NOT NULL,
    lining_life_heats INT DEFAULT 80,
    current_heats_on_lining INT DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_ladle_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS moldboxes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    length_mm NUMERIC(10,2),
    width_mm NUMERIC(10,2),
    height_mm NUMERIC(10,2),
    moldbox_type VARCHAR(50), -- 'COPE', 'DRAG', 'INTERMEDIATE'
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_moldbox_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS moldbox_sets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    cope_id UUID REFERENCES moldboxes(id),
    drag_id UUID REFERENCES moldboxes(id),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_moldbox_set_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS elements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(20) NOT NULL, -- 'C', 'Si', 'Mn', 'P', 'S', 'Cr', 'Ni', 'Mo', 'Mg'
    name VARCHAR(80) NOT NULL,
    chemical_symbol VARCHAR(10) NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_element_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS rejection_reasons (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    category VARCHAR(60), -- MOLDING, CORE, MELTING, FETTLING, MACHINING
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_rejection_reason_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS sand_types (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    grain_fineness_gfn NUMERIC(8,2),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_sand_type_code UNIQUE (company_id, code)
);

CREATE TABLE IF NOT EXISTS additional_processes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    charge_per_kg NUMERIC(10,2) DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS casting_dim_para_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    casting_id UUID REFERENCES castings(id),
    parameter_name VARCHAR(100) NOT NULL,
    nominal_dim NUMERIC(10,3),
    min_dim NUMERIC(10,3),
    max_dim NUMERIC(10,3),
    unit VARCHAR(20) DEFAULT 'mm',
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS casting_moldbox_masters (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    casting_id UUID REFERENCES castings(id),
    moldbox_set_id UUID REFERENCES moldbox_sets(id),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS casting_route_mappings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    casting_id UUID REFERENCES castings(id),
    step_no INT NOT NULL,
    process_name VARCHAR(100) NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS casting_wise_processes_charges (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    casting_id UUID REFERENCES castings(id),
    process_name VARCHAR(100) NOT NULL,
    charge_per_kg NUMERIC(10,2) DEFAULT 0,
    charge_per_piece NUMERIC(10,2) DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS chills (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    material VARCHAR(80),
    size_desc VARCHAR(100),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS coats (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    coat_type VARCHAR(80),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS company_mappings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    external_system VARCHAR(80),
    external_code VARCHAR(80),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS consumable_item_usages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    purchase_item_id UUID REFERENCES purchase_items(id),
    standard_usage_rate NUMERIC(12,4),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS contracts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    title VARCHAR(150) NOT NULL,
    party_type VARCHAR(30), -- CUSTOMER or SUPPLIER
    party_id UUID,
    start_date DATE,
    end_date DATE,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS cost_centers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS cost_center_item_mappings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    cost_center_id UUID REFERENCES cost_centers(id),
    item_id UUID,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS costing_calculation_categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    formula TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS costing_category_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    category_id UUID REFERENCES costing_calculation_categories(id),
    name VARCHAR(150) NOT NULL,
    rate_factor NUMERIC(10,4) DEFAULT 1,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS customer_casting_hsn_tax_mappings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id UUID REFERENCES customers(id),
    casting_id UUID REFERENCES castings(id),
    hsn_code VARCHAR(20),
    gst_template_id UUID REFERENCES gst_tax_templates(id),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS customer_type_categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS item_casting_mappings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    purchase_item_id UUID REFERENCES purchase_items(id),
    casting_id UUID REFERENCES castings(id),
    ratio NUMERIC(10,4) DEFAULT 1,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS ledgers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    group_name VARCHAR(100),
    opening_balance NUMERIC(15,2) DEFAULT 0,
    current_balance NUMERIC(15,2) DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS material_inspection_mappings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    item_id UUID,
    parameter_name VARCHAR(100) NOT NULL,
    spec_min NUMERIC(10,3),
    spec_max NUMERIC(10,3),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS meters (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    meter_type VARCHAR(60), -- POWER, GAS, WATER
    location VARCHAR(100),
    initial_reading NUMERIC(12,2) DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS molding_processes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS moldlines (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    capacity_molds_per_hr INT DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS packing_types (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS pattern_check_lists (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    check_item VARCHAR(200) NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS process_wise_casting_costs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    casting_id UUID REFERENCES castings(id),
    process_id UUID,
    cost_per_kg NUMERIC(10,2) DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS production_processes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    seq_order INT DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS purchase_item_type_categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS report_masters (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(60) NOT NULL,
    title VARCHAR(150) NOT NULL,
    category VARCHAR(60) NOT NULL, -- 'STOCK', 'PURCHASE', 'SALES', 'PRODUCTION', 'QC', 'FINANCE'
    query_sql TEXT,
    filters_config JSONB,
    columns_config JSONB,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS return_sands (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    moisture_pct NUMERIC(5,2),
    active_clay_pct NUMERIC(5,2),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS routes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS route_cards (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    casting_id UUID REFERENCES castings(id),
    route_id UUID REFERENCES routes(id),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS sand_testing_para_masters (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(150) NOT NULL,
    uom VARCHAR(30),
    standard_min NUMERIC(10,3),
    standard_max NUMERIC(10,3),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================================
-- 6. PURCHASE MODULE
-- =============================================================================

CREATE TABLE IF NOT EXISTS purchase_indents (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    indent_no VARCHAR(100) NOT NULL,
    indent_date DATE NOT NULL DEFAULT CURRENT_DATE,
    department_id UUID REFERENCES departments(id),
    requester_id UUID REFERENCES users(id),
    required_date DATE,
    priority VARCHAR(20) DEFAULT 'MEDIUM', -- 'LOW', 'MEDIUM', 'HIGH', 'URGENT'
    status VARCHAR(30) DEFAULT 'DRAFT', -- 'DRAFT', 'APPROVED', 'PARTIAL', 'CLOSED', 'CANCELLED'
    remarks TEXT,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_indent_no UNIQUE (company_id, indent_no)
);

CREATE TABLE IF NOT EXISTS purchase_indent_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    indent_id UUID NOT NULL REFERENCES purchase_indents(id) ON DELETE CASCADE,
    item_id UUID NOT NULL REFERENCES purchase_items(id),
    required_qty NUMERIC(15,4) NOT NULL,
    approved_qty NUMERIC(15,4) DEFAULT 0,
    po_qty NUMERIC(15,4) DEFAULT 0,
    uom VARCHAR(30),
    required_by_date DATE,
    remarks TEXT
);

CREATE TABLE IF NOT EXISTS rfq_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    rfq_no VARCHAR(100) NOT NULL,
    rfq_date DATE NOT NULL DEFAULT CURRENT_DATE,
    due_date DATE,
    status VARCHAR(30) DEFAULT 'DRAFT',
    remarks TEXT,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_rfq_no UNIQUE (company_id, rfq_no)
);

CREATE TABLE IF NOT EXISTS rfq_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    rfq_id UUID NOT NULL REFERENCES rfq_entries(id) ON DELETE CASCADE,
    item_id UUID NOT NULL REFERENCES purchase_items(id),
    qty NUMERIC(15,4) NOT NULL,
    uom VARCHAR(30),
    specifications TEXT
);

CREATE TABLE IF NOT EXISTS quotation_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    quotation_no VARCHAR(100) NOT NULL,
    quotation_date DATE NOT NULL DEFAULT CURRENT_DATE,
    rfq_id UUID REFERENCES rfq_entries(id),
    supplier_id UUID NOT NULL REFERENCES suppliers(id),
    supplier_quote_ref VARCHAR(100),
    supplier_quote_date DATE,
    payment_terms VARCHAR(150),
    delivery_terms VARCHAR(150),
    status VARCHAR(30) DEFAULT 'DRAFT',
    total_amount NUMERIC(15,2) DEFAULT 0,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_supplier_quotation_no UNIQUE (company_id, quotation_no)
);

CREATE TABLE IF NOT EXISTS quotation_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    quotation_id UUID NOT NULL REFERENCES quotation_entries(id) ON DELETE CASCADE,
    item_id UUID NOT NULL REFERENCES purchase_items(id),
    qty NUMERIC(15,4) NOT NULL,
    rate NUMERIC(15,4) NOT NULL,
    discount_pct NUMERIC(6,2) DEFAULT 0,
    gst_template_id UUID REFERENCES gst_tax_templates(id),
    amount NUMERIC(15,2) NOT NULL,
    lead_time_days INT DEFAULT 7
);

CREATE TABLE IF NOT EXISTS quotation_compares (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    rfq_id UUID REFERENCES rfq_entries(id),
    compare_no VARCHAR(100) NOT NULL,
    compare_date DATE NOT NULL DEFAULT CURRENT_DATE,
    selected_supplier_id UUID REFERENCES suppliers(id),
    selection_reason TEXT,
    status VARCHAR(30) DEFAULT 'DRAFT',
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS purchase_orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    po_no VARCHAR(100) NOT NULL,
    po_date DATE NOT NULL DEFAULT CURRENT_DATE,
    po_type VARCHAR(60) NOT NULL DEFAULT 'Purchase Order-N', -- 'Purchase Order-N', 'Service', 'Casting Purchase', 'Job Order', 'Pattern Order'
    entry_no VARCHAR(100),
    supplier_id UUID NOT NULL REFERENCES suppliers(id),
    supplier_address TEXT,
    delivery_unit_id UUID REFERENCES units(id),
    ref_doc_no VARCHAR(100),
    payment_terms VARCHAR(150),
    delivery_terms VARCHAR(150),
    status VARCHAR(30) DEFAULT 'DRAFT', -- 'DRAFT', 'APPROVED', 'PARTIAL', 'CLOSED', 'CANCELLED'
    total_qty NUMERIC(15,4) DEFAULT 0,
    subtotal_amount NUMERIC(15,2) DEFAULT 0,
    tax_amount NUMERIC(15,2) DEFAULT 0,
    other_charges NUMERIC(15,2) DEFAULT 0,
    total_amount NUMERIC(15,2) DEFAULT 0,
    remarks TEXT,
    approved_by UUID REFERENCES users(id),
    approved_at TIMESTAMP WITH TIME ZONE,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_po_no UNIQUE (company_id, po_no)
);

CREATE TABLE IF NOT EXISTS po_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    po_id UUID NOT NULL REFERENCES purchase_orders(id) ON DELETE CASCADE,
    indent_item_id UUID REFERENCES purchase_indent_items(id),
    item_id UUID NOT NULL REFERENCES purchase_items(id),
    item_code VARCHAR(80),
    item_name VARCHAR(200),
    uom VARCHAR(30) DEFAULT 'KG',
    qty NUMERIC(15,4) NOT NULL,
    received_qty NUMERIC(15,4) DEFAULT 0,
    rate NUMERIC(15,4) NOT NULL,
    discount_pct NUMERIC(6,2) DEFAULT 0,
    delivery_date DATE,
    tolerance_pct NUMERIC(6,2) DEFAULT 0,
    tc_required BOOLEAN DEFAULT false,
    hsn_code VARCHAR(20),
    gst_template_id UUID REFERENCES gst_tax_templates(id),
    cgst_rate NUMERIC(6,2) DEFAULT 0,
    sgst_rate NUMERIC(6,2) DEFAULT 0,
    igst_rate NUMERIC(6,2) DEFAULT 0,
    cgst_amount NUMERIC(15,2) DEFAULT 0,
    sgst_amount NUMERIC(15,2) DEFAULT 0,
    igst_amount NUMERIC(15,2) DEFAULT 0,
    amount NUMERIC(15,2) NOT NULL,
    description TEXT
);

CREATE TABLE IF NOT EXISTS po_service_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    po_id UUID NOT NULL REFERENCES purchase_orders(id) ON DELETE CASCADE,
    service_item_id UUID REFERENCES service_items(id),
    qty NUMERIC(15,4) DEFAULT 1,
    rate NUMERIC(15,4) NOT NULL,
    amount NUMERIC(15,2) NOT NULL,
    gst_template_id UUID REFERENCES gst_tax_templates(id),
    remarks TEXT
);

CREATE TABLE IF NOT EXISTS supplier_invoice_bookings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    booking_no VARCHAR(100) NOT NULL,
    booking_date DATE NOT NULL DEFAULT CURRENT_DATE,
    supplier_id UUID NOT NULL REFERENCES suppliers(id),
    supplier_invoice_no VARCHAR(100) NOT NULL,
    supplier_invoice_date DATE NOT NULL,
    po_id UUID REFERENCES purchase_orders(id),
    grn_id UUID,
    subtotal NUMERIC(15,2) DEFAULT 0,
    tax_amount NUMERIC(15,2) DEFAULT 0,
    total_amount NUMERIC(15,2) DEFAULT 0,
    paid_amount NUMERIC(15,2) DEFAULT 0,
    status VARCHAR(30) DEFAULT 'DRAFT', -- 'DRAFT', 'APPROVED', 'PAID', 'CANCELLED'
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_supp_inv_booking UNIQUE (company_id, booking_no)
);

CREATE TABLE IF NOT EXISTS accounts_payable (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    supplier_id UUID NOT NULL REFERENCES suppliers(id),
    invoice_booking_id UUID REFERENCES supplier_invoice_bookings(id),
    due_date DATE,
    amount NUMERIC(15,2) NOT NULL,
    paid_amount NUMERIC(15,2) DEFAULT 0,
    balance_amount NUMERIC(15,2) NOT NULL,
    status VARCHAR(30) DEFAULT 'PENDING', -- 'PENDING', 'PARTIAL', 'CLEARED'
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS purchase_procurement_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    plan_no VARCHAR(100) NOT NULL,
    plan_date DATE NOT NULL DEFAULT CURRENT_DATE,
    item_id UUID REFERENCES purchase_items(id),
    required_qty NUMERIC(15,4) NOT NULL,
    projected_date DATE,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================================
-- 7. STORES MODULE
-- =============================================================================

CREATE TABLE IF NOT EXISTS material_inward_grn (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    grn_no VARCHAR(100) NOT NULL,
    grn_date DATE NOT NULL DEFAULT CURRENT_DATE,
    po_id UUID REFERENCES purchase_orders(id),
    supplier_id UUID NOT NULL REFERENCES suppliers(id),
    challan_no VARCHAR(100),
    challan_date DATE,
    vehicle_no VARCHAR(50),
    transporter VARCHAR(100),
    status VARCHAR(30) DEFAULT 'DRAFT', -- 'DRAFT', 'APPROVED', 'QC_PENDING', 'ACCEPTED', 'REJECTED'
    remarks TEXT,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_grn_no UNIQUE (company_id, grn_no)
);

CREATE TABLE IF NOT EXISTS grn_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    grn_id UUID NOT NULL REFERENCES material_inward_grn(id) ON DELETE CASCADE,
    po_item_id UUID REFERENCES po_items(id),
    item_id UUID NOT NULL REFERENCES purchase_items(id),
    batch_heat_no VARCHAR(100),
    received_qty NUMERIC(15,4) NOT NULL,
    accepted_qty NUMERIC(15,4) DEFAULT 0,
    rejected_qty NUMERIC(15,4) DEFAULT 0,
    uom VARCHAR(30) DEFAULT 'KG',
    rate NUMERIC(15,4) DEFAULT 0,
    location_id UUID,
    remarks TEXT
);

CREATE TABLE IF NOT EXISTS casting_inwards (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    inward_no VARCHAR(100) NOT NULL,
    inward_date DATE NOT NULL DEFAULT CURRENT_DATE,
    casting_id UUID REFERENCES castings(id),
    qty NUMERIC(15,4) NOT NULL,
    weight_kg NUMERIC(15,4) DEFAULT 0,
    supplier_id UUID REFERENCES suppliers(id),
    status VARCHAR(30) DEFAULT 'DRAFT',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS material_issues (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    issue_no VARCHAR(100) NOT NULL,
    issue_date DATE NOT NULL DEFAULT CURRENT_DATE,
    department_id UUID REFERENCES departments(id),
    cost_center_id UUID REFERENCES cost_centers(id),
    issue_type VARCHAR(50) DEFAULT 'PRODUCTION', -- 'PRODUCTION', 'MAINTENANCE', 'JOBWORK'
    heat_no VARCHAR(100),
    status VARCHAR(30) DEFAULT 'DRAFT',
    remarks TEXT,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_issue_no UNIQUE (company_id, issue_no)
);

CREATE TABLE IF NOT EXISTS material_issue_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    issue_id UUID NOT NULL REFERENCES material_issues(id) ON DELETE CASCADE,
    item_id UUID NOT NULL REFERENCES purchase_items(id),
    batch_heat_no VARCHAR(100),
    qty NUMERIC(15,4) NOT NULL,
    uom VARCHAR(30) DEFAULT 'KG',
    rate NUMERIC(15,4) DEFAULT 0,
    amount NUMERIC(15,2) DEFAULT 0
);

CREATE TABLE IF NOT EXISTS gatepass_outs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    gatepass_no VARCHAR(100) NOT NULL,
    gatepass_date DATE NOT NULL DEFAULT CURRENT_DATE,
    gatepass_type VARCHAR(40) DEFAULT 'RETURNABLE', -- 'RETURNABLE', 'NON_RETURNABLE'
    party_type VARCHAR(40), -- 'SUPPLIER', 'CUSTOMER', 'JOBWORK'
    party_name VARCHAR(150),
    vehicle_no VARCHAR(50),
    purpose TEXT,
    status VARCHAR(30) DEFAULT 'DRAFT',
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_gatepass_out_no UNIQUE (company_id, gatepass_no)
);

CREATE TABLE IF NOT EXISTS gatepass_ins (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    gatepass_in_no VARCHAR(100) NOT NULL,
    gatepass_in_date DATE NOT NULL DEFAULT CURRENT_DATE,
    gatepass_out_id UUID REFERENCES gatepass_outs(id),
    received_from VARCHAR(150),
    status VARCHAR(30) DEFAULT 'DRAFT',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS rm_rejections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    rejection_no VARCHAR(100) NOT NULL,
    rejection_date DATE NOT NULL DEFAULT CURRENT_DATE,
    grn_id UUID REFERENCES material_inward_grn(id),
    item_id UUID REFERENCES purchase_items(id),
    qty NUMERIC(15,4) NOT NULL,
    reason_id UUID REFERENCES rejection_reasons(id),
    status VARCHAR(30) DEFAULT 'DRAFT',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS opening_stocks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    stock_type VARCHAR(40) NOT NULL, -- 'RM', 'FG', 'Pattern', 'Core'
    item_id UUID NOT NULL,
    batch_heat_no VARCHAR(100),
    qty NUMERIC(15,4) NOT NULL,
    rate NUMERIC(15,4) DEFAULT 0,
    amount NUMERIC(15,2) DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS material_requisitions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    req_no VARCHAR(100) NOT NULL,
    req_date DATE NOT NULL DEFAULT CURRENT_DATE,
    department_id UUID REFERENCES departments(id),
    status VARCHAR(30) DEFAULT 'DRAFT',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS material_returns (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    return_no VARCHAR(100) NOT NULL,
    return_date DATE NOT NULL DEFAULT CURRENT_DATE,
    item_id UUID REFERENCES purchase_items(id),
    qty NUMERIC(15,4) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS customer_returns (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    return_no VARCHAR(100) NOT NULL,
    customer_id UUID REFERENCES customers(id),
    casting_id UUID REFERENCES castings(id),
    qty NUMERIC(15,4) NOT NULL,
    reason TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS inspection_intimations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    intimation_no VARCHAR(100) NOT NULL,
    grn_id UUID REFERENCES material_inward_grn(id),
    status VARCHAR(30) DEFAULT 'PENDING',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS gate_ins (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    entry_no VARCHAR(100) NOT NULL,
    vehicle_no VARCHAR(50),
    party_name VARCHAR(150),
    material_desc TEXT,
    entry_time TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS gate_outs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    exit_no VARCHAR(100) NOT NULL,
    gate_in_id UUID REFERENCES gate_ins(id),
    exit_time TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS warehouse_inwards (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    inward_no VARCHAR(100) NOT NULL,
    warehouse_name VARCHAR(100),
    item_id UUID,
    qty NUMERIC(15,4),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS customer_grns (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    customer_grn_no VARCHAR(100) NOT NULL,
    customer_id UUID REFERENCES customers(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS disassemble_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    entry_no VARCHAR(100) NOT NULL,
    assembly_id UUID REFERENCES assemblies(id),
    qty INT DEFAULT 1,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS element_recoveries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    recovery_no VARCHAR(100) NOT NULL,
    scrap_item_id UUID,
    element_id UUID REFERENCES elements(id),
    recovered_pct NUMERIC(6,2),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================================
-- 8. MARKETING & PATTERN SHOP
-- =============================================================================

CREATE TABLE IF NOT EXISTS inquiries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    inquiry_no VARCHAR(100) NOT NULL,
    inquiry_date DATE NOT NULL DEFAULT CURRENT_DATE,
    customer_id UUID NOT NULL REFERENCES customers(id),
    part_name VARCHAR(150),
    annual_volume INT,
    drawing_file TEXT,
    status VARCHAR(30) DEFAULT 'RECEIVED', -- RECEIVED, ESTIMATING, QUOTED, WON, LOST
    remarks TEXT,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_inquiry_no UNIQUE (company_id, inquiry_no)
);

CREATE TABLE IF NOT EXISTS cost_estimations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    inquiry_id UUID REFERENCES inquiries(id),
    casting_id UUID REFERENCES castings(id),
    estimation_no VARCHAR(100) NOT NULL,
    estimation_date DATE NOT NULL DEFAULT CURRENT_DATE,
    metal_cost_per_kg NUMERIC(10,2) DEFAULT 0,
    melting_cost_per_kg NUMERIC(10,2) DEFAULT 0,
    molding_cost_per_kg NUMERIC(10,2) DEFAULT 0,
    core_cost_per_kg NUMERIC(10,2) DEFAULT 0,
    fettling_cost_per_kg NUMERIC(10,2) DEFAULT 0,
    machining_cost_per_piece NUMERIC(10,2) DEFAULT 0,
    overhead_pct NUMERIC(5,2) DEFAULT 10,
    profit_pct NUMERIC(5,2) DEFAULT 15,
    net_cost_per_piece NUMERIC(12,2) DEFAULT 0,
    final_quoted_rate NUMERIC(12,2) DEFAULT 0,
    status VARCHAR(30) DEFAULT 'DRAFT',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS quotations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    quotation_no VARCHAR(100) NOT NULL,
    quotation_date DATE NOT NULL DEFAULT CURRENT_DATE,
    customer_id UUID NOT NULL REFERENCES customers(id),
    inquiry_id UUID REFERENCES inquiries(id),
    validity_date DATE,
    payment_terms VARCHAR(150),
    delivery_terms VARCHAR(150),
    total_amount NUMERIC(15,2) DEFAULT 0,
    status VARCHAR(30) DEFAULT 'DRAFT',
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_quotation_no UNIQUE (company_id, quotation_no)
);

CREATE TABLE IF NOT EXISTS customer_orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    order_no VARCHAR(100) NOT NULL,
    order_date DATE NOT NULL DEFAULT CURRENT_DATE,
    customer_id UUID NOT NULL REFERENCES customers(id),
    customer_po_no VARCHAR(100) NOT NULL,
    customer_po_date DATE,
    delivery_date DATE,
    total_qty NUMERIC(15,4) DEFAULT 0,
    total_amount NUMERIC(15,2) DEFAULT 0,
    status VARCHAR(30) DEFAULT 'DRAFT', -- DRAFT, APPROVED, IN_PRODUCTION, DISPATCHED, CLOSED
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_cust_order_no UNIQUE (company_id, order_no)
);

CREATE TABLE IF NOT EXISTS customer_order_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID NOT NULL REFERENCES customer_orders(id) ON DELETE CASCADE,
    casting_id UUID NOT NULL REFERENCES castings(id),
    ordered_qty NUMERIC(15,4) NOT NULL,
    dispatched_qty NUMERIC(15,4) DEFAULT 0,
    rate NUMERIC(15,4) NOT NULL,
    amount NUMERIC(15,2) NOT NULL,
    delivery_date DATE
);

CREATE TABLE IF NOT EXISTS material_orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    order_no VARCHAR(100) NOT NULL,
    order_date DATE NOT NULL DEFAULT CURRENT_DATE,
    item_id UUID REFERENCES purchase_items(id),
    qty NUMERIC(15,4) NOT NULL,
    status VARCHAR(30) DEFAULT 'DRAFT',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Pattern Shop
CREATE TABLE IF NOT EXISTS pattern_pos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    po_no VARCHAR(100) NOT NULL,
    po_date DATE NOT NULL DEFAULT CURRENT_DATE,
    pattern_id UUID REFERENCES patterns(id),
    maker_supplier_id UUID REFERENCES suppliers(id),
    cost NUMERIC(12,2) DEFAULT 0,
    status VARCHAR(30) DEFAULT 'DRAFT',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS pattern_inspections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    insp_no VARCHAR(100) NOT NULL,
    insp_date DATE NOT NULL DEFAULT CURRENT_DATE,
    pattern_id UUID REFERENCES patterns(id),
    inspector_id UUID REFERENCES users(id),
    visual_condition VARCHAR(100),
    dimensions_ok BOOLEAN DEFAULT true,
    shrinkage_ok BOOLEAN DEFAULT true,
    status VARCHAR(30) DEFAULT 'APPROVED',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS pattern_reworks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    rework_no VARCHAR(100) NOT NULL,
    pattern_id UUID REFERENCES patterns(id),
    reason TEXT,
    cost NUMERIC(12,2) DEFAULT 0,
    status VARCHAR(30) DEFAULT 'PENDING',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS pattern_releases (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    release_no VARCHAR(100) NOT NULL,
    pattern_id UUID REFERENCES patterns(id),
    molding_line_id UUID REFERENCES moldlines(id),
    released_by UUID REFERENCES users(id),
    released_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS pattern_returns (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    return_no VARCHAR(100) NOT NULL,
    pattern_id UUID REFERENCES patterns(id),
    return_date DATE NOT NULL DEFAULT CURRENT_DATE,
    molds_produced INT DEFAULT 0,
    condition_on_return VARCHAR(100),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS pattern_gatepasses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    gatepass_no VARCHAR(100) NOT NULL,
    pattern_id UUID REFERENCES patterns(id),
    recipient_name VARCHAR(150),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS pattern_dim_insp_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    pattern_id UUID REFERENCES patterns(id),
    parameter_name VARCHAR(100),
    measured_value NUMERIC(10,3),
    result VARCHAR(30) DEFAULT 'OK',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS tool_life_resets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    pattern_id UUID REFERENCES patterns(id),
    reset_reason TEXT,
    reset_date DATE NOT NULL DEFAULT CURRENT_DATE,
    new_life_cycles INT DEFAULT 50000,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================================
-- 9. PLANNING & PRODUCTION
-- =============================================================================

CREATE TABLE IF NOT EXISTS daily_mold_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    plan_no VARCHAR(100) NOT NULL,
    plan_date DATE NOT NULL DEFAULT CURRENT_DATE,
    shift_id UUID REFERENCES shifts(id),
    moldline_id UUID REFERENCES moldlines(id),
    status VARCHAR(30) DEFAULT 'DRAFT',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS daily_mold_plan_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    plan_id UUID NOT NULL REFERENCES daily_mold_plans(id) ON DELETE CASCADE,
    casting_id UUID NOT NULL REFERENCES castings(id),
    pattern_id UUID REFERENCES patterns(id),
    planned_molds INT NOT NULL,
    actual_molds INT DEFAULT 0
);

CREATE TABLE IF NOT EXISTS daily_core_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    plan_no VARCHAR(100) NOT NULL,
    plan_date DATE NOT NULL DEFAULT CURRENT_DATE,
    shift_id UUID REFERENCES shifts(id),
    status VARCHAR(30) DEFAULT 'DRAFT',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS daily_melt_pour_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    plan_no VARCHAR(100) NOT NULL,
    plan_date DATE NOT NULL DEFAULT CURRENT_DATE,
    furnace_id UUID REFERENCES furnaces(id),
    metal_id UUID REFERENCES metals(id),
    planned_heats INT DEFAULT 1,
    planned_tonnage NUMERIC(10,2) DEFAULT 0,
    status VARCHAR(30) DEFAULT 'DRAFT',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS mold_productions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    prod_no VARCHAR(100) NOT NULL,
    prod_date DATE NOT NULL DEFAULT CURRENT_DATE,
    shift_id UUID REFERENCES shifts(id),
    moldline_id UUID REFERENCES moldlines(id),
    casting_id UUID REFERENCES castings(id),
    pattern_id UUID REFERENCES patterns(id),
    molds_made INT NOT NULL DEFAULT 0,
    molds_rejected INT DEFAULT 0,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS core_productions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    prod_no VARCHAR(100) NOT NULL,
    prod_date DATE NOT NULL DEFAULT CURRENT_DATE,
    shift_id UUID REFERENCES shifts(id),
    core_id UUID REFERENCES cores(id),
    qty_made INT NOT NULL DEFAULT 0,
    qty_rejected INT DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS melting_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    heat_no VARCHAR(100) NOT NULL,
    melt_date DATE NOT NULL DEFAULT CURRENT_DATE,
    shift_id UUID REFERENCES shifts(id),
    furnace_id UUID NOT NULL REFERENCES furnaces(id),
    metal_id UUID NOT NULL REFERENCES metals(id),
    tap_temperature NUMERIC(8,2),
    start_time TIMESTAMP WITH TIME ZONE,
    tap_time TIMESTAMP WITH TIME ZONE,
    total_charge_weight_kg NUMERIC(12,2) NOT NULL DEFAULT 0,
    liquid_metal_weight_kg NUMERIC(12,2) NOT NULL DEFAULT 0,
    power_start_kwh NUMERIC(12,2),
    power_end_kwh NUMERIC(12,2),
    power_consumed_kwh NUMERIC(12,2),
    operator_id UUID REFERENCES employees(id),
    status VARCHAR(30) DEFAULT 'MELTED', -- MELTED, POURED, APPROVED, REJECTED
    remarks TEXT,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_heat_no UNIQUE (company_id, heat_no)
);

CREATE TABLE IF NOT EXISTS melting_charge_mix (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    melting_id UUID NOT NULL REFERENCES melting_entries(id) ON DELETE CASCADE,
    item_id UUID NOT NULL, -- purchase_items or foundry_returns_master
    item_type VARCHAR(40) NOT NULL, -- 'RM', 'RETURNS'
    weight_kg NUMERIC(12,2) NOT NULL,
    rate_per_kg NUMERIC(10,2) DEFAULT 0
);

CREATE TABLE IF NOT EXISTS pouring_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    melting_id UUID NOT NULL REFERENCES melting_entries(id) ON DELETE CASCADE,
    ladle_id UUID REFERENCES ladles(id),
    pouring_no VARCHAR(100) NOT NULL,
    pouring_date DATE NOT NULL DEFAULT CURRENT_DATE,
    pouring_temp NUMERIC(8,2),
    casting_id UUID REFERENCES castings(id),
    mold_count INT DEFAULT 0,
    poured_weight_kg NUMERIC(12,2) DEFAULT 0,
    inoculation_details TEXT,
    operator_id UUID REFERENCES employees(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS chemical_analyses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    melting_id UUID REFERENCES melting_entries(id) ON DELETE CASCADE,
    heat_no VARCHAR(100) NOT NULL,
    sample_type VARCHAR(40) DEFAULT 'FINAL', -- 'PRE_MELT', 'BATH', 'FINAL'
    c_pct NUMERIC(6,3),
    si_pct NUMERIC(6,3),
    mn_pct NUMERIC(6,3),
    p_pct NUMERIC(6,3),
    s_pct NUMERIC(6,3),
    cr_pct NUMERIC(6,3),
    ni_pct NUMERIC(6,3),
    mo_pct NUMERIC(6,3),
    cu_pct NUMERIC(6,3),
    mg_pct NUMERIC(6,3),
    ce_pct NUMERIC(6,3), -- carbon equivalent
    spectro_file_ref TEXT,
    status VARCHAR(30) DEFAULT 'PASSED', -- PASSED, FAILED, DILUTED
    tested_by UUID REFERENCES users(id),
    tested_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS mechanical_analyses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    melting_id UUID REFERENCES melting_entries(id) ON DELETE CASCADE,
    heat_no VARCHAR(100) NOT NULL,
    tensile_strength_mpa NUMERIC(8,2),
    yield_strength_mpa NUMERIC(8,2),
    elongation_pct NUMERIC(6,2),
    hardness_bhn NUMERIC(6,2),
    impact_energy_joules NUMERIC(6,2),
    status VARCHAR(30) DEFAULT 'PASSED',
    tested_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS micro_analyses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    heat_no VARCHAR(100) NOT NULL,
    nodularity_pct NUMERIC(5,2),
    nodule_count_sq_mm INT,
    pearlite_pct NUMERIC(5,2),
    ferrite_pct NUMERIC(5,2),
    carbide_pct NUMERIC(5,2),
    matrix_structure VARCHAR(100),
    image_url TEXT,
    status VARCHAR(30) DEFAULT 'PASSED',
    tested_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS molding_rejections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    rejection_no VARCHAR(100) NOT NULL,
    mold_prod_id UUID REFERENCES mold_productions(id),
    rejection_reason_id UUID REFERENCES rejection_reasons(id),
    qty INT NOT NULL DEFAULT 1,
    remarks TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS core_rejections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    rejection_no VARCHAR(100) NOT NULL,
    core_prod_id UUID REFERENCES core_productions(id),
    rejection_reason_id UUID REFERENCES rejection_reasons(id),
    qty INT NOT NULL DEFAULT 1,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS casting_rejections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    rejection_no VARCHAR(100) NOT NULL,
    heat_no VARCHAR(100),
    casting_id UUID REFERENCES castings(id),
    rejection_stage VARCHAR(60), -- 'MOLDING', 'POURING', 'FETTLING', 'SHOTBLAST', 'QC', 'MACHINE_SHOP'
    rejection_reason_id UUID REFERENCES rejection_reasons(id),
    qty INT NOT NULL DEFAULT 1,
    weight_kg NUMERIC(10,2) DEFAULT 0,
    is_converted_to_returns BOOLEAN DEFAULT false,
    returns_master_id UUID REFERENCES foundry_returns_master(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS spectro_readings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    import_no VARCHAR(100) NOT NULL,
    file_name VARCHAR(150),
    heat_no VARCHAR(100),
    raw_data JSONB,
    imported_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS power_consumptions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    meter_id UUID REFERENCES meters(id),
    entry_date DATE NOT NULL DEFAULT CURRENT_DATE,
    start_reading NUMERIC(12,2),
    end_reading NUMERIC(12,2),
    units_kwh NUMERIC(12,2),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS heat_reasons (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    heat_no VARCHAR(100) NOT NULL,
    reason_id UUID REFERENCES rejection_reasons(id),
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS assembly_productions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    prod_no VARCHAR(100) NOT NULL,
    assembly_id UUID REFERENCES assemblies(id),
    qty INT DEFAULT 1,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS knock_outs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    entry_no VARCHAR(100) NOT NULL,
    heat_no VARCHAR(100),
    casting_id UUID REFERENCES castings(id),
    pieces_knocked_out INT DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS bolster_machinings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    entry_no VARCHAR(100) NOT NULL,
    casting_id UUID REFERENCES castings(id),
    qty INT DEFAULT 1,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS fettlings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    entry_no VARCHAR(100) NOT NULL,
    heat_no VARCHAR(100),
    casting_id UUID REFERENCES castings(id),
    fettled_qty INT DEFAULT 0,
    weight_kg NUMERIC(10,2) DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS inspections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    insp_no VARCHAR(100) NOT NULL,
    casting_id UUID REFERENCES castings(id),
    heat_no VARCHAR(100),
    inspected_qty INT DEFAULT 0,
    passed_qty INT DEFAULT 0,
    rejected_qty INT DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS gaugings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    entry_no VARCHAR(100) NOT NULL,
    casting_id UUID REFERENCES castings(id),
    checked_qty INT DEFAULT 0,
    passed_qty INT DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS shot_blastings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    entry_no VARCHAR(100) NOT NULL,
    casting_id UUID REFERENCES castings(id),
    pieces_blasted INT DEFAULT 0,
    shot_grade VARCHAR(50),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS shot_blast_posts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    entry_no VARCHAR(100) NOT NULL,
    casting_id UUID REFERENCES castings(id),
    qty INT DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS heat_clearances (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    heat_no VARCHAR(100) NOT NULL,
    chemical_passed BOOLEAN DEFAULT true,
    mechanical_passed BOOLEAN DEFAULT true,
    micro_passed BOOLEAN DEFAULT true,
    is_cleared BOOLEAN DEFAULT true,
    cleared_by UUID REFERENCES users(id),
    cleared_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS stage_inspections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    stage_name VARCHAR(100),
    casting_id UUID REFERENCES castings(id),
    heat_no VARCHAR(100),
    inspected_qty INT,
    passed_qty INT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS machining_drillings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    entry_no VARCHAR(100) NOT NULL,
    casting_id UUID REFERENCES castings(id),
    qty INT DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS liner_welding_repairs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    entry_no VARCHAR(100) NOT NULL,
    casting_id UUID REFERENCES castings(id),
    welder_id UUID REFERENCES employees(id),
    qty INT DEFAULT 1,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS correction_dilutions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    heat_no VARCHAR(100) NOT NULL,
    element_id UUID REFERENCES elements(id),
    addition_item_id UUID REFERENCES purchase_items(id),
    added_weight_kg NUMERIC(10,2) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================================
-- 10. MACHINE SHOP & JOB WORK
-- =============================================================================

CREATE TABLE IF NOT EXISTS machine_shop_rejections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    rejection_no VARCHAR(100) NOT NULL,
    casting_id UUID REFERENCES castings(id),
    rejected_qty INT DEFAULT 1,
    reason_id UUID REFERENCES rejection_reasons(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS machine_shop_scraps (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    entry_no VARCHAR(100) NOT NULL,
    metal_id UUID REFERENCES metals(id),
    scrap_weight_kg NUMERIC(10,2) DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS calibration_details (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    equipment_id UUID REFERENCES equipments(id),
    calib_date DATE NOT NULL,
    due_date DATE NOT NULL,
    certificate_no VARCHAR(100),
    agency_name VARCHAR(150),
    status VARCHAR(30) DEFAULT 'VALID',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS rate_contracts_casting (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    contract_no VARCHAR(100) NOT NULL,
    supplier_id UUID REFERENCES suppliers(id),
    casting_id UUID REFERENCES castings(id),
    jobwork_process VARCHAR(100),
    rate_per_kg NUMERIC(10,2) DEFAULT 0,
    rate_per_piece NUMERIC(10,2) DEFAULT 0,
    start_date DATE,
    end_date DATE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS job_outs_casting (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    dc_no VARCHAR(100) NOT NULL, -- Delivery Challan
    dc_date DATE NOT NULL DEFAULT CURRENT_DATE,
    supplier_id UUID NOT NULL REFERENCES suppliers(id), -- Job worker
    casting_id UUID NOT NULL REFERENCES castings(id),
    heat_no VARCHAR(100),
    sent_qty INT NOT NULL,
    sent_weight_kg NUMERIC(10,2) NOT NULL,
    process_required VARCHAR(100),
    expected_return_date DATE,
    status VARCHAR(30) DEFAULT 'SENT', -- SENT, PARTIALLY_RECEIVED, COMPLETED
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS job_returns_casting (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    job_out_id UUID REFERENCES job_outs_casting(id),
    return_dc_no VARCHAR(100) NOT NULL,
    return_date DATE NOT NULL DEFAULT CURRENT_DATE,
    received_qty INT NOT NULL,
    received_weight_kg NUMERIC(10,2) NOT NULL,
    scrap_returned_kg NUMERIC(10,2) DEFAULT 0,
    status VARCHAR(30) DEFAULT 'RECEIVED',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS job_losses_casting (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    job_out_id UUID REFERENCES job_outs_casting(id),
    lost_qty INT DEFAULT 0,
    lost_weight_kg NUMERIC(10,2) DEFAULT 0,
    reason TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS jobwork_transfer_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    transfer_no VARCHAR(100) NOT NULL,
    from_worker_id UUID REFERENCES suppliers(id),
    to_worker_id UUID REFERENCES suppliers(id),
    casting_id UUID REFERENCES castings(id),
    qty INT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS job_work_rejection_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    job_out_id UUID REFERENCES job_outs_casting(id),
    rejected_qty INT NOT NULL,
    reason_id UUID REFERENCES rejection_reasons(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS invoice_mappings_itc_5c (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    itc_ref_no VARCHAR(100) NOT NULL,
    job_out_id UUID REFERENCES job_outs_casting(id),
    job_return_id UUID REFERENCES job_returns_casting(id),
    itc_status VARCHAR(40) DEFAULT 'RECONCILED',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================================
-- 11. SALES & DISPATCH MODULE
-- =============================================================================

CREATE TABLE IF NOT EXISTS dispatch_advices (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    advice_no VARCHAR(100) NOT NULL,
    advice_date DATE NOT NULL DEFAULT CURRENT_DATE,
    order_id UUID REFERENCES customer_orders(id),
    customer_id UUID NOT NULL REFERENCES customers(id),
    status VARCHAR(30) DEFAULT 'DRAFT', -- DRAFT, PACKED, INVOICED
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_dispatch_advice_no UNIQUE (company_id, advice_no)
);

CREATE TABLE IF NOT EXISTS dispatch_advice_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    dispatch_advice_id UUID NOT NULL REFERENCES dispatch_advices(id) ON DELETE CASCADE,
    casting_id UUID NOT NULL REFERENCES castings(id),
    qty INT NOT NULL,
    weight_kg NUMERIC(10,2) DEFAULT 0,
    heat_no VARCHAR(100)
);

CREATE TABLE IF NOT EXISTS sales_invoices (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    fy_id UUID REFERENCES financial_years(id),
    invoice_no VARCHAR(100) NOT NULL,
    invoice_date DATE NOT NULL DEFAULT CURRENT_DATE,
    invoice_type VARCHAR(40) DEFAULT 'TAX_INVOICE', -- TAX_INVOICE, EXPORT_INVOICE, JOBWORK_INVOICE
    order_id UUID REFERENCES customer_orders(id),
    dispatch_advice_id UUID REFERENCES dispatch_advices(id),
    customer_id UUID NOT NULL REFERENCES customers(id),
    customer_address TEXT,
    customer_gstin VARCHAR(15),
    place_of_supply VARCHAR(100),
    state_code VARCHAR(2),
    is_interstate BOOLEAN DEFAULT false,
    irn_hash VARCHAR(100), -- E-Invoice IRN
    ack_no VARCHAR(50),
    ack_date TIMESTAMP WITH TIME ZONE,
    eway_bill_no VARCHAR(50),
    eway_bill_date TIMESTAMP WITH TIME ZONE,
    currency VARCHAR(10) DEFAULT 'INR',
    exchange_rate NUMERIC(10,4) DEFAULT 1.0,
    subtotal NUMERIC(15,2) DEFAULT 0,
    cgst_amount NUMERIC(15,2) DEFAULT 0,
    sgst_amount NUMERIC(15,2) DEFAULT 0,
    igst_amount NUMERIC(15,2) DEFAULT 0,
    total_tax NUMERIC(15,2) DEFAULT 0,
    freight_charges NUMERIC(15,2) DEFAULT 0,
    packing_charges NUMERIC(15,2) DEFAULT 0,
    round_off NUMERIC(8,2) DEFAULT 0,
    total_amount NUMERIC(15,2) DEFAULT 0,
    paid_amount NUMERIC(15,2) DEFAULT 0,
    status VARCHAR(30) DEFAULT 'DRAFT', -- DRAFT, APPROVED, SENT, PAID, CANCELLED
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_sales_inv_no UNIQUE (company_id, invoice_no)
);

CREATE TABLE IF NOT EXISTS sales_invoice_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sales_invoice_id UUID NOT NULL REFERENCES sales_invoices(id) ON DELETE CASCADE,
    casting_id UUID REFERENCES castings(id),
    item_description VARCHAR(200),
    hsn_code VARCHAR(20),
    qty NUMERIC(15,4) NOT NULL,
    weight_kg NUMERIC(12,4) DEFAULT 0,
    uom VARCHAR(30) DEFAULT 'NOS',
    rate NUMERIC(15,4) NOT NULL,
    rate_basis VARCHAR(20) DEFAULT 'PER_PIECE', -- 'PER_PIECE', 'PER_KG'
    amount NUMERIC(15,2) NOT NULL,
    gst_template_id UUID REFERENCES gst_tax_templates(id),
    cgst_rate NUMERIC(6,2) DEFAULT 0,
    sgst_rate NUMERIC(6,2) DEFAULT 0,
    igst_rate NUMERIC(6,2) DEFAULT 0,
    cgst_amount NUMERIC(15,2) DEFAULT 0,
    sgst_amount NUMERIC(15,2) DEFAULT 0,
    igst_amount NUMERIC(15,2) DEFAULT 0
);

CREATE TABLE IF NOT EXISTS packing_details (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    packing_no VARCHAR(100) NOT NULL,
    sales_invoice_id UUID REFERENCES sales_invoices(id),
    packing_type_id UUID REFERENCES packing_types(id),
    total_packages INT DEFAULT 1,
    gross_weight_kg NUMERIC(10,2),
    net_weight_kg NUMERIC(10,2),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS export_details (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sales_invoice_id UUID REFERENCES sales_invoices(id) ON DELETE CASCADE,
    port_of_loading VARCHAR(100),
    port_of_discharge VARCHAR(100),
    country_of_destination VARCHAR(100),
    shipping_bill_no VARCHAR(80),
    shipping_bill_date DATE,
    container_no VARCHAR(100)
);

CREATE TABLE IF NOT EXISTS annexure_details (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sales_invoice_id UUID REFERENCES sales_invoices(id) ON DELETE CASCADE,
    annexure_type VARCHAR(60),
    details TEXT
);

CREATE TABLE IF NOT EXISTS export_value_declarations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sales_invoice_id UUID REFERENCES sales_invoices(id) ON DELETE CASCADE,
    fob_value NUMERIC(15,2),
    freight_val NUMERIC(15,2),
    insurance_val NUMERIC(15,2),
    cif_value NUMERIC(15,2)
);

CREATE TABLE IF NOT EXISTS currency_exchanges (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    currency_code VARCHAR(10) NOT NULL,
    exchange_rate NUMERIC(10,4) NOT NULL,
    effective_date DATE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS payment_receipts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    receipt_no VARCHAR(100) NOT NULL,
    receipt_date DATE NOT NULL DEFAULT CURRENT_DATE,
    customer_id UUID REFERENCES customers(id),
    sales_invoice_id UUID REFERENCES sales_invoices(id),
    amount NUMERIC(15,2) NOT NULL,
    mode_of_payment VARCHAR(50) DEFAULT 'NEFT', -- CASH, CHEQUE, NEFT, RTGS
    reference_no VARCHAR(100),
    status VARCHAR(30) DEFAULT 'CLEARED',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS stock_transfers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    transfer_no VARCHAR(100) NOT NULL,
    transfer_date DATE NOT NULL DEFAULT CURRENT_DATE,
    from_unit_id UUID REFERENCES units(id),
    to_unit_id UUID REFERENCES units(id),
    item_id UUID,
    qty NUMERIC(15,4),
    status VARCHAR(30) DEFAULT 'COMPLETED',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================================
-- 12. QUALITY CONTROL (QC) MODULE
-- =============================================================================

CREATE TABLE IF NOT EXISTS test_certificates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    tc_no VARCHAR(100) NOT NULL,
    tc_date DATE NOT NULL DEFAULT CURRENT_DATE,
    sales_invoice_id UUID REFERENCES sales_invoices(id),
    casting_id UUID REFERENCES castings(id),
    customer_id UUID REFERENCES customers(id),
    heat_no VARCHAR(100) NOT NULL,
    chem_analysis_id UUID REFERENCES chemical_analyses(id),
    mech_analysis_id UUID REFERENCES mechanical_analyses(id),
    micro_analysis_id UUID REFERENCES micro_analyses(id),
    heat_treatment_details TEXT,
    remarks TEXT,
    certified_by UUID REFERENCES users(id),
    status VARCHAR(30) DEFAULT 'ISSUED',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_tc_no UNIQUE (company_id, tc_no)
);

CREATE TABLE IF NOT EXISTS inward_rejections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    rejection_no VARCHAR(100) NOT NULL,
    grn_id UUID REFERENCES material_inward_grn(id),
    item_id UUID REFERENCES purchase_items(id),
    rejected_qty NUMERIC(15,4),
    reason TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS convert_rejections_to_rm (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    conversion_no VARCHAR(100) NOT NULL,
    conversion_date DATE NOT NULL DEFAULT CURRENT_DATE,
    casting_rejection_id UUID REFERENCES casting_rejections(id),
    casting_id UUID REFERENCES castings(id),
    qty INT NOT NULL,
    weight_kg NUMERIC(12,2) NOT NULL,
    target_returns_item_id UUID REFERENCES foundry_returns_master(id),
    status VARCHAR(30) DEFAULT 'COMPLETED',
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS scrap_and_ferroalloy_inspections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    insp_no VARCHAR(100) NOT NULL,
    grn_id UUID REFERENCES material_inward_grn(id),
    item_id UUID REFERENCES purchase_items(id),
    sampling_weight_kg NUMERIC(10,2),
    contaminant_pct NUMERIC(5,2),
    status VARCHAR(30) DEFAULT 'ACCEPTED',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS incoming_sand_inspections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    insp_no VARCHAR(100) NOT NULL,
    grn_id UUID REFERENCES material_inward_grn(id),
    gfn NUMERIC(6,2),
    moisture_pct NUMERIC(5,2),
    clay_content_pct NUMERIC(5,2),
    status VARCHAR(30) DEFAULT 'ACCEPTED',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS other_material_inspections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    insp_no VARCHAR(100) NOT NULL,
    item_id UUID REFERENCES purchase_items(id),
    result_status VARCHAR(30) DEFAULT 'PASSED',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS rac_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    rac_no VARCHAR(100) NOT NULL, -- Rejection Analysis Committee
    heat_no VARCHAR(100),
    root_cause TEXT,
    corrective_action TEXT,
    preventive_action TEXT,
    status VARCHAR(30) DEFAULT 'OPEN',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS casting_dim_inspections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    insp_no VARCHAR(100) NOT NULL,
    casting_id UUID REFERENCES castings(id),
    heat_no VARCHAR(100),
    result_status VARCHAR(30) DEFAULT 'OK',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS sand_testings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    test_no VARCHAR(100) NOT NULL,
    test_date DATE NOT NULL DEFAULT CURRENT_DATE,
    sand_type_id UUID REFERENCES sand_types(id),
    green_compressive_strength NUMERIC(8,2),
    moisture_pct NUMERIC(6,2),
    permeability_no NUMERIC(8,2),
    compactability_pct NUMERIC(6,2),
    status VARCHAR(30) DEFAULT 'PASSED',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS dm_inspections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    entry_no VARCHAR(100) NOT NULL,
    casting_id UUID REFERENCES castings(id),
    checked_status VARCHAR(30) DEFAULT 'OK',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================================
-- 13. MAINTENANCE MODULE
-- =============================================================================

CREATE TABLE IF NOT EXISTS breakdown_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    unit_id UUID NOT NULL REFERENCES units(id) ON DELETE CASCADE,
    breakdown_no VARCHAR(100) NOT NULL,
    equipment_id UUID NOT NULL REFERENCES equipments(id),
    breakdown_start TIMESTAMP WITH TIME ZONE NOT NULL,
    breakdown_end TIMESTAMP WITH TIME ZONE,
    breakdown_reason TEXT,
    action_taken TEXT,
    downtime_minutes INT DEFAULT 0,
    cost NUMERIC(12,2) DEFAULT 0,
    status VARCHAR(30) DEFAULT 'OPEN', -- OPEN, IN_PROGRESS, RESOLVED, CLOSED
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_breakdown_no UNIQUE (company_id, breakdown_no)
);

CREATE TABLE IF NOT EXISTS pm_schedules (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    equipment_id UUID NOT NULL REFERENCES equipments(id),
    schedule_title VARCHAR(150) NOT NULL,
    frequency VARCHAR(40) DEFAULT 'MONTHLY', -- DAILY, WEEKLY, MONTHLY, QUARTERLY, YEARLY
    last_done_date DATE,
    next_due_date DATE NOT NULL,
    checklist TEXT,
    status VARCHAR(30) DEFAULT 'SCHEDULED',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS spare_issues (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    breakdown_id UUID REFERENCES breakdown_entries(id),
    equipment_id UUID REFERENCES equipments(id),
    spare_item_id UUID REFERENCES purchase_items(id),
    qty NUMERIC(10,2) NOT NULL,
    issued_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================================
-- 14. AUDIT & PRINT TEMPLATES
-- =============================================================================

CREATE TABLE IF NOT EXISTS audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID,
    user_id UUID,
    action VARCHAR(50) NOT NULL, -- CREATE, UPDATE, DELETE, APPROVE, PRINT
    entity_name VARCHAR(100) NOT NULL,
    entity_id UUID,
    changes JSONB,
    ip_address VARCHAR(50),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS print_templates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES companies(id) ON DELETE CASCADE,
    doc_type VARCHAR(60) NOT NULL,
    template_name VARCHAR(100) NOT NULL,
    header_html TEXT,
    body_html TEXT,
    footer_html TEXT,
    css_styles TEXT,
    is_default BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================================
-- 15. STOCK SUMMARY VIEW
-- =============================================================================

CREATE OR REPLACE VIEW view_current_stock AS
SELECT 
    s.company_id,
    s.unit_id,
    s.item_id,
    s.item_code,
    s.item_name,
    s.stock_type,
    s.batch_heat_no,
    s.uom,
    SUM(s.qty_in) AS total_in,
    SUM(s.qty_out) AS total_out,
    SUM(s.qty_in - s.qty_out) AS current_balance,
    CASE 
        WHEN SUM(s.qty_in) > 0 THEN ROUND(SUM(s.amount) / NULLIF(SUM(s.qty_in), 0), 4) 
        ELSE 0 
    END AS avg_rate
FROM stock_ledger s
GROUP BY 
    s.company_id, 
    s.unit_id, 
    s.item_id, 
    s.item_code, 
    s.item_name, 
    s.stock_type, 
    s.batch_heat_no, 
    s.uom;
