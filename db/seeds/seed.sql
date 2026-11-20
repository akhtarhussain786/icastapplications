-- =============================================================================
-- FoundryERP Seed Data - Complete Menu Hierarchy, Users, Roles & Master Configs
-- =============================================================================

-- 1. Default Company
INSERT INTO companies (id, code, name, gstin, pan, address, city, state, state_code, pincode, phone, email, website)
VALUES (
    'a0000000-0000-0000-0000-000000000001',
    'FOUNDRY-01',
    'Apex Casting & Foundry Solutions Ltd.',
    '27AAACA9999P1Z1',
    'AAACA9999P',
    'Plot No. 42-45, MIDC Industrial Area, Shiroli',
    'Kolhapur',
    'Maharashtra',
    '27',
    '416122',
    '+91 231 2654321',
    'admin@foundryerp.local',
    'https://foundryerp.local'
) ON CONFLICT (code) DO NOTHING;

-- 2. Default Unit
INSERT INTO units (id, company_id, code, name, address, city, state, state_code, pincode, phone, email)
VALUES (
    'b0000000-0000-0000-0000-000000000001',
    'a0000000-0000-0000-0000-000000000001',
    'UNIT-01',
    'Main Foundry & Pouring Division',
    'Plot No. 42, Shiroli MIDC',
    'Kolhapur',
    'Maharashtra',
    '27',
    '416122',
    '+91 231 2654322',
    'unit1@foundryerp.local'
) ON CONFLICT (company_id, code) DO NOTHING;

-- 3. Financial Year
INSERT INTO financial_years (id, company_id, code, name, start_date, end_date, is_closed, is_current)
VALUES (
    'c0000000-0000-0000-0000-000000000001',
    'a0000000-0000-0000-0000-000000000001',
    '26-27',
    'FY 2026-2027',
    '2026-04-01',
    '2027-03-31',
    false,
    true
) ON CONFLICT (company_id, code) DO NOTHING;

-- 4. Departments
INSERT INTO departments (id, company_id, code, name, description) VALUES
('d0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 'MELT', 'Melting & Pouring', 'Furnace operations and charge preparation'),
('d0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', 'MOLD', 'Molding & Sand Plant', 'Green sand molding and mold line'),
('d0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001', 'CORE', 'Core Shop', 'Cold box and shell core manufacturing'),
('d0000000-0000-0000-0000-000000000004', 'a0000000-0000-0000-0000-000000000001', 'FETT', 'Fettling & Finishing', 'Shot blast, grinding, and inspection'),
('d0000000-0000-0000-0000-000000000005', 'a0000000-0000-0000-0000-000000000001', 'QC', 'Quality Control & Lab', 'Spectro, metallography, and mechanical testing'),
('d0000000-0000-0000-0000-000000000006', 'a0000000-0000-0000-0000-000000000001', 'PATT', 'Pattern Shop', 'Pattern maintenance and storage'),
('d0000000-0000-0000-0000-000000000007', 'a0000000-0000-0000-0000-000000000001', 'STOR', 'Stores & Warehousing', 'Raw materials, scrap, and consumable storage'),
('d0000000-0000-0000-0000-000000000008', 'a0000000-0000-0000-0000-000000000001', 'PURC', 'Purchase', 'Procurement and vendor management'),
('d0000000-0000-0000-0000-000000000009', 'a0000000-0000-0000-0000-000000000001', 'SALE', 'Sales & Marketing', 'Customer orders, dispatch, and billing'),
('d0000000-0000-0000-0000-000000000010', 'a0000000-0000-0000-0000-000000000001', 'MAIN', 'Maintenance', 'Plant electrical and mechanical maintenance')
ON CONFLICT (company_id, code) DO NOTHING;

-- 5. Shifts
INSERT INTO shifts (id, company_id, code, name, start_time, end_time, is_night_shift) VALUES
('e0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 'SHIFT-A', 'Morning Shift', '07:00:00', '15:30:00', false),
('e0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', 'SHIFT-B', 'Evening Shift', '15:30:00', '00:00:00', false),
('e0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001', 'SHIFT-C', 'Night Shift', '00:00:00', '07:00:00', true)
ON CONFLICT (company_id, code) DO NOTHING;

-- 6. GST Tax Templates
INSERT INTO gst_tax_templates (id, company_id, code, name, cgst_rate, sgst_rate, igst_rate, cess_rate) VALUES
('f0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 'GST18', 'GST 18% (Standard)', 9.00, 9.00, 18.00, 0.00),
('f0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', 'GST12', 'GST 12%', 6.00, 6.00, 12.00, 0.00),
('f0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001', 'GST05', 'GST 5%', 2.50, 2.50, 5.00, 0.00),
('f0000000-0000-0000-0000-000000000004', 'a0000000-0000-0000-0000-000000000001', 'GST28', 'GST 28%', 14.00, 14.00, 28.00, 0.00),
('f0000000-0000-0000-0000-000000000005', 'a0000000-0000-0000-0000-000000000001', 'GST00', 'GST 0% (Exempt)', 0.00, 0.00, 0.00, 0.00)
ON CONFLICT DO NOTHING;

-- 7. Roles & Users
-- bcrypt for 'admin123': $2b$10$wT3yY1M0mB5yG0uI7tF82eeu6nI9W1X2.KjJ3hL5uV8iR5e4vR7m6
INSERT INTO roles (id, company_id, code, name, description, is_system) VALUES
('10000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 'SUPER_ADMIN', 'Super Administrator', 'Full system access', true),
('10000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', 'PLANT_MGR', 'Plant Manager', 'Production, planning and plant oversight', false),
('10000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001', 'QC_HEAD', 'Quality Control Head', 'Lab, spectro and test certification', false),
('10000000-0000-0000-0000-000000000004', 'a0000000-0000-0000-0000-000000000001', 'STORE_KEEPER', 'Store Keeper', 'GRN, issues, stock verification', false)
ON CONFLICT DO NOTHING;

INSERT INTO users (id, company_id, default_unit_id, username, email, password_hash, full_name, role_id, is_superadmin)
VALUES (
    '20000000-0000-0000-0000-000000000001',
    'a0000000-0000-0000-0000-000000000001',
    'b0000000-0000-0000-0000-000000000001',
    'admin',
    'admin@foundryerp.local',
    '$2b$10$8W3j1gC.VwYpQfQyZtD5g.5xI81F78gK7oQfK1t0C98mPq1B8E.Ce', -- admin123
    'System Administrator',
    '10000000-0000-0000-0000-000000000001',
    true
) ON CONFLICT (username) DO NOTHING;

-- 8. Number Series Initial Setup
INSERT INTO number_series (company_id, fy_id, doc_type, prefix, current_no, padding_length) VALUES
('a0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'PO', 'PO', 100, 5),
('a0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'INDENT', 'IND', 50, 5),
('a0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'GRN', 'GRN', 200, 5),
('a0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'ISSUE', 'ISS', 150, 5),
('a0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'MELT', 'HEAT', 1001, 4),
('a0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'INVOICE', 'INV', 300, 5),
('a0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'TC', 'TC', 500, 5),
('a0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'DISPATCH', 'DA', 250, 5),
('a0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000001', 'GATEPASS', 'GP', 80, 5)
ON CONFLICT DO NOTHING;

-- 9. Generic Master Definitions
INSERT INTO master_definitions (master_key, title, table_name, singular_name, category, icon) VALUES
('metal', 'Metal Master', 'metals', 'Metal', 'CORE', 'science'),
('furnace', 'Furnace Master', 'furnaces', 'Furnace', 'MAINTENANCE', 'local_fire_department'),
('ladle', 'Ladle Master', 'ladles', 'Ladle', 'PRODUCTION', 'soup_kitchen'),
('moldbox', 'Moldbox Master', 'moldboxes', 'Moldbox', 'PRODUCTION', 'crop_square'),
('moldbox_set', 'Moldbox Set (Flask Master)', 'moldbox_sets', 'Flask Set', 'PRODUCTION', 'view_agenda'),
('element', 'Element Master', 'elements', 'Element', 'QC', 'bubble_chart'),
('rejection_reason', 'Rejection Reason Master', 'rejection_reasons', 'Rejection Reason', 'QC', 'report_problem'),
('sand_type', 'Sand Type Master', 'sand_types', 'Sand Type', 'PRODUCTION', 'grain'),
('additional_process', 'Additional Process Master', 'additional_processes', 'Additional Process', 'PRODUCTION', 'alt_route'),
('chill', 'Chill Master', 'chills', 'Chill', 'PRODUCTION', 'ac_unit'),
('coat', 'Coat Master', 'coats', 'Coat', 'PRODUCTION', 'format_paint'),
('cost_center', 'Cost Center Master', 'cost_centers', 'Cost Center', 'FINANCE', 'account_balance_wallet'),
('packing_type', 'Packing Type Master', 'packing_types', 'Packing Type', 'SALES', 'inventory_2'),
('molding_process', 'Molding Process Master', 'molding_processes', 'Molding Process', 'PRODUCTION', 'precision_manufacturing'),
('moldline', 'Moldline Master', 'moldlines', 'Moldline', 'PRODUCTION', 'view_week'),
('customer_type', 'Customer Type Category', 'customer_type_categories', 'Customer Type', 'MARKETING', 'groups'),
('purchase_item_type', 'Purchase Item Type Category', 'purchase_item_type_categories', 'Purchase Item Type', 'PURCHASE', 'category'),
('route', 'Route Master', 'routes', 'Route', 'PRODUCTION', 'timeline'),
('meter', 'Meter Master', 'meters', 'Meter', 'MAINTENANCE', 'speed')
ON CONFLICT (master_key) DO NOTHING;

-- =============================================================================
-- 10. HIERARCHICAL MENU TREE (ALL REQUIRED MODULES & SCREENS)
-- =============================================================================

-- Top-level Modules
INSERT INTO menu_items (id, parent_id, code, title, icon, route, module, sort_order) VALUES
('30000000-0000-0000-0000-000000000001', NULL, 'MOD_DASHBOARD', 'Dashboard', 'dashboard', '/dashboard', 'DASHBOARD', 1),
('30000000-0000-0000-0000-000000000002', NULL, 'MOD_MASTERS', 'Masters', 'settings_applications', '/masters', 'MASTERS', 2),
('30000000-0000-0000-0000-000000000003', NULL, 'MOD_PATTERN', 'Pattern Shop', 'architecture', '/pattern-shop', 'PATTERN SHOP', 3),
('30000000-0000-0000-0000-000000000004', NULL, 'MOD_MARKETING', 'Marketing', 'storefront', '/marketing', 'MARKETING', 4),
('30000000-0000-0000-0000-000000000005', NULL, 'MOD_PURCHASE', 'Purchase', 'shopping_cart', '/purchase', 'PURCHASE', 5),
('30000000-0000-0000-0000-000000000006', NULL, 'MOD_STORES', 'Stores', 'inventory', '/stores', 'STORES', 6),
('30000000-0000-0000-0000-000000000007', NULL, 'MOD_PLANNING', 'Planning', 'event_note', '/planning', 'PLANNING', 7),
('30000000-0000-0000-0000-000000000008', NULL, 'MOD_PRODUCTION', 'Production', 'precision_manufacturing', '/production', 'PRODUCTION', 8),
('30000000-0000-0000-0000-000000000009', NULL, 'MOD_MACHINE', 'Machine Shop', 'hardware', '/machine-shop', 'MACHINE SHOP', 9),
('30000000-0000-0000-0000-000000000010', NULL, 'MOD_JOBWORK', 'Job Work', 'handyman', '/job-work', 'JOB WORK', 10),
('30000000-0000-0000-0000-000000000011', NULL, 'MOD_SALES', 'Sales', 'point_of_sale', '/sales', 'SALES', 11),
('30000000-0000-0000-0000-000000000012', NULL, 'MOD_QC', 'QC & Lab', 'biotech', '/qc', 'QC', 12),
('30000000-0000-0000-0000-000000000013', NULL, 'MOD_MAINTENANCE', 'Maintenance', 'build', '/maintenance', 'MAINTENANCE', 13),
('30000000-0000-0000-0000-000000000014', NULL, 'MOD_REGISTERS', 'Registers', 'table_view', '/registers', 'REGISTERS', 14),
('30000000-0000-0000-0000-000000000015', NULL, 'MOD_REPORTS', 'Reports', 'assessment', '/reports', 'REPORTS', 15),
('30000000-0000-0000-0000-000000000016', NULL, 'MOD_OPTIONS', 'Options', 'tune', '/options', 'OPTIONS', 16)
ON CONFLICT (code) DO NOTHING;

-- Dashboard Sub-items
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order) VALUES
('30000000-0000-0000-0000-000000000001', 'DASH_EXEC', 'Executive Dashboard', 'analytics', '/dashboard/executive', 'DASHBOARD', 1),
('30000000-0000-0000-0000-000000000001', 'DASH_STORES', 'Store Summary', 'warehouse', '/dashboard/stores', 'DASHBOARD', 2),
('30000000-0000-0000-0000-000000000001', 'DASH_PROD', 'Production Dashboard', 'factory', '/dashboard/production', 'DASHBOARD', 3),
('30000000-0000-0000-0000-000000000001', 'DASH_PURCHASE', 'Purchase Dashboard', 'shopping_bag', '/dashboard/purchase', 'DASHBOARD', 4),
('30000000-0000-0000-0000-000000000001', 'DASH_SALES', 'Sales Dashboard', 'trending_up', '/dashboard/sales', 'DASHBOARD', 5),
('30000000-0000-0000-0000-000000000001', 'DASH_MARKETING', 'Marketing Dashboard', 'campaign', '/dashboard/marketing', 'DASHBOARD', 6),
('30000000-0000-0000-0000-000000000001', 'DASH_EMAILER', 'Emailer Integration', 'email', '/dashboard/emailer', 'DASHBOARD', 7),
('30000000-0000-0000-0000-000000000001', 'DASH_WHATSAPP', 'WhatsApp Gateway', 'chat', '/dashboard/whatsapp', 'DASHBOARD', 8)
ON CONFLICT (code) DO NOTHING;

-- Masters Sub-items (Core, Maintenance, Other)
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order, is_master, master_key) VALUES
('30000000-0000-0000-0000-000000000002', 'MST_CUSTOMER', 'Customer Master', 'person', '/masters/customers', 'MASTERS', 1, true, 'customer'),
('30000000-0000-0000-0000-000000000002', 'MST_SUPPLIER', 'Supplier Master', 'local_shipping', '/masters/suppliers', 'MASTERS', 2, true, 'supplier'),
('30000000-0000-0000-0000-000000000002', 'MST_PATTERN', 'Pattern Master', 'architecture', '/masters/patterns', 'MASTERS', 3, true, 'pattern'),
('30000000-0000-0000-0000-000000000002', 'MST_CASTING', 'Casting Master', 'view_in_ar', '/masters/castings', 'MASTERS', 4, true, 'casting'),
('30000000-0000-0000-0000-000000000002', 'MST_PURCHASE_ITEM', 'Purchase Item Master', 'category', '/masters/purchase-items', 'MASTERS', 5, true, 'purchase_item'),
('30000000-0000-0000-0000-000000000002', 'MST_FOUNDRY_RETURNS', 'Foundry Returns Master', 'recycling', '/masters/foundry-returns', 'MASTERS', 6, true, 'foundry_return'),
('30000000-0000-0000-0000-000000000002', 'MST_METAL', 'Metal Master', 'science', '/masters/metals', 'MASTERS', 7, true, 'metal'),
('30000000-0000-0000-0000-000000000002', 'MST_CHARGE', 'Charge Master', 'attach_money', '/masters/charges', 'MASTERS', 8, true, 'charge'),
('30000000-0000-0000-0000-000000000002', 'MST_SERVICE_ITEM', 'Service Item Master', 'home_repair_service', '/masters/service-items', 'MASTERS', 9, true, 'service_item'),
('30000000-0000-0000-0000-000000000002', 'MST_FG_RATE', 'FG Rate Master', 'price_check', '/masters/fg-rates', 'MASTERS', 10, true, 'fg_rate'),
('30000000-0000-0000-0000-000000000002', 'MST_RM_RATE', 'RM Rate Master', 'request_quote', '/masters/rm-rates', 'MASTERS', 11, true, 'rm_rate'),
('30000000-0000-0000-0000-000000000002', 'MST_CORE', 'Core Master', 'grain', '/masters/cores', 'MASTERS', 12, true, 'core'),
('30000000-0000-0000-0000-000000000002', 'MST_ASSEMBLY', 'Assembly Master', 'layers', '/masters/assemblies', 'MASTERS', 13, true, 'assembly'),
('30000000-0000-0000-0000-000000000002', 'MST_EMPLOYEE', 'Employee Master', 'badge', '/masters/employees', 'MASTERS', 14, true, 'employee'),
('30000000-0000-0000-0000-000000000002', 'MST_FURNACE', 'Furnace Master', 'local_fire_department', '/masters/furnaces', 'MASTERS', 15, true, 'furnace'),
('30000000-0000-0000-0000-000000000002', 'MST_LADLE', 'Ladle Master', 'soup_kitchen', '/masters/ladles', 'MASTERS', 16, true, 'ladle'),
('30000000-0000-0000-0000-000000000002', 'MST_MOLDBOX', 'Moldbox Master', 'crop_square', '/masters/moldboxes', 'MASTERS', 17, true, 'moldbox'),
('30000000-0000-0000-0000-000000000002', 'MST_MOLDBOX_SET', 'Moldbox Set (Flask Master)', 'view_agenda', '/masters/moldbox-sets', 'MASTERS', 18, true, 'moldbox_set'),
('30000000-0000-0000-0000-000000000002', 'MST_ELEMENT', 'Element Master', 'bubble_chart', '/masters/elements', 'MASTERS', 19, true, 'element'),
('30000000-0000-0000-0000-000000000002', 'MST_REJECTION_REASON', 'Rejection Reason Master', 'report_problem', '/masters/rejection-reasons', 'MASTERS', 20, true, 'rejection_reason'),
('30000000-0000-0000-0000-000000000002', 'MST_SAND_TYPE', 'Sand Type Master', 'grain', '/masters/sand-types', 'MASTERS', 21, true, 'sand_type'),
('30000000-0000-0000-0000-000000000002', 'MST_PACKING_TYPE', 'Packing Type Master', 'inventory_2', '/masters/packing-types', 'MASTERS', 22, true, 'packing_type'),
('30000000-0000-0000-0000-000000000002', 'MST_MOLDLINE', 'Moldline Master', 'view_week', '/masters/moldlines', 'MASTERS', 23, true, 'moldline'),
('30000000-0000-0000-0000-000000000002', 'MST_GST_TEMPLATE', 'GST Tax Template', 'percent', '/masters/gst-templates', 'MASTERS', 24, true, 'gst_tax_template')
ON CONFLICT (code) DO NOTHING;

-- Pattern Shop Sub-items
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order, doc_type) VALUES
('30000000-0000-0000-0000-000000000003', 'PATT_PO', 'Pattern PO', 'shopping_basket', '/pattern-shop/po', 'PATTERN SHOP', 1, 'PATT_PO'),
('30000000-0000-0000-0000-000000000003', 'PATT_INSP', 'Pattern Inspection', 'find_in_page', '/pattern-shop/inspection', 'PATTERN SHOP', 2, 'PATT_INSP'),
('30000000-0000-0000-0000-000000000003', 'PATT_REWORK', 'Pattern Rework', 'build_circle', '/pattern-shop/rework', 'PATTERN SHOP', 3, 'PATT_REWORK'),
('30000000-0000-0000-0000-000000000003', 'PATT_RELEASE', 'Pattern Release', 'output', '/pattern-shop/release', 'PATTERN SHOP', 4, 'PATT_RELEASE'),
('30000000-0000-0000-0000-000000000003', 'PATT_RETURN', 'Pattern Return', 'input', '/pattern-shop/return', 'PATTERN SHOP', 5, 'PATT_RETURN'),
('30000000-0000-0000-0000-000000000003', 'PATT_GATEPASS', 'Pattern Gatepass', 'departure_board', '/pattern-shop/gatepass', 'PATTERN SHOP', 6, 'PATT_GP'),
('30000000-0000-0000-0000-000000000003', 'PATT_DIM_INSP', 'Pattern Dim Insp Entry', 'straighten', '/pattern-shop/dim-insp', 'PATTERN SHOP', 7, 'PATT_DIM'),
('30000000-0000-0000-0000-000000000003', 'PATT_RESET', 'Tool Life Reset', 'restore', '/pattern-shop/tool-life-reset', 'PATTERN SHOP', 8, 'PATT_RESET')
ON CONFLICT (code) DO NOTHING;

-- Marketing Sub-items
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order, doc_type) VALUES
('30000000-0000-0000-0000-000000000004', 'MKT_INQUIRY', 'Inquiry', 'contact_support', '/marketing/inquiry', 'MARKETING', 1, 'INQUIRY'),
('30000000-0000-0000-0000-000000000004', 'MKT_COSTING', 'Cost Estimation', 'calculate', '/marketing/cost-estimation', 'MARKETING', 2, 'COST_EST'),
('30000000-0000-0000-0000-000000000004', 'MKT_QUOTATION', 'Quotation', 'request_quote', '/marketing/quotation', 'MARKETING', 3, 'QUOTATION'),
('30000000-0000-0000-0000-000000000004', 'MKT_ORDER', 'Customer Order', 'assignment', '/marketing/customer-order', 'MARKETING', 4, 'CUST_ORDER'),
('30000000-0000-0000-0000-000000000004', 'MKT_MAT_ORDER', 'Material Order', 'local_mall', '/marketing/material-order', 'MARKETING', 5, 'MAT_ORDER')
ON CONFLICT (code) DO NOTHING;

-- Purchase Sub-items
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order, doc_type) VALUES
('30000000-0000-0000-0000-000000000005', 'PUR_RFQ_MAP', 'RFQ Item Mapping', 'link', '/purchase/rfq-mapping', 'PURCHASE', 1, 'RFQ_MAP'),
('30000000-0000-0000-0000-000000000005', 'PUR_RFQ', 'RFQ Entry', 'forward_to_inbox', '/purchase/rfq-entry', 'PURCHASE', 2, 'RFQ'),
('30000000-0000-0000-0000-000000000005', 'PUR_QUOTE_ENTRY', 'Quotation Entry', 'receipt_long', '/purchase/quotation-entry', 'PURCHASE', 3, 'PUR_QUOTE'),
('30000000-0000-0000-0000-000000000005', 'PUR_QUOTE_CMP', 'Quotation Compare', 'compare_arrows', '/purchase/quotation-compare', 'PURCHASE', 4, 'QUOTE_CMP'),
('30000000-0000-0000-0000-000000000005', 'PUR_PO', 'Purchase Order', 'shopping_bag', '/purchase/order', 'PURCHASE', 5, 'PO'),
('30000000-0000-0000-0000-000000000005', 'PUR_SUPP_INV', 'Supplier Invoice Booking', 'receipt', '/purchase/supplier-invoice', 'PURCHASE', 6, 'SUPP_INV'),
('30000000-0000-0000-0000-000000000005', 'PUR_AP', 'Account Payable', 'account_balance', '/purchase/accounts-payable', 'PURCHASE', 7, 'AP'),
('30000000-0000-0000-0000-000000000005', 'PUR_PLAN', 'Purchase Procurement Planning', 'next_plan', '/purchase/procurement-planning', 'PURCHASE', 8, 'PROC_PLAN')
ON CONFLICT (code) DO NOTHING;

-- Stores Sub-items
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order, doc_type) VALUES
('30000000-0000-0000-0000-000000000006', 'STR_INDENT', 'Purchase Indent', 'add_shopping_cart', '/stores/indent', 'STORES', 1, 'INDENT'),
('30000000-0000-0000-0000-000000000006', 'STR_GRN', 'Material Inward - GRN Batchwise', 'move_to_inbox', '/stores/grn', 'STORES', 2, 'GRN'),
('30000000-0000-0000-0000-000000000006', 'STR_CAST_INWARD', 'Casting Inward', 'call_received', '/stores/casting-inward', 'STORES', 3, 'CAST_IN'),
('30000000-0000-0000-0000-000000000006', 'STR_ISSUE', 'Material Issue', 'unarchive', '/stores/material-issue', 'STORES', 4, 'ISSUE'),
('30000000-0000-0000-0000-000000000006', 'STR_GP_OUT', 'Gatepass Out', 'launch', '/stores/gatepass-out', 'STORES', 5, 'GP_OUT'),
('30000000-0000-0000-0000-000000000006', 'STR_GP_IN', 'Gatepass In', 'login', '/stores/gatepass-in', 'STORES', 6, 'GP_IN'),
('30000000-0000-0000-0000-000000000006', 'STR_RM_REJ', 'Raw Material Rejection', 'remove_shopping_cart', '/stores/rm-rejection', 'STORES', 7, 'RM_REJ'),
('30000000-0000-0000-0000-000000000006', 'STR_OP_RM', 'Opening Stock (RM)', 'inventory_2', '/stores/opening-rm', 'STORES', 8, 'OP_RM'),
('30000000-0000-0000-0000-000000000006', 'STR_OP_FG', 'Opening Stock (FG)', 'check_box', '/stores/opening-fg', 'STORES', 9, 'OP_FG'),
('30000000-0000-0000-0000-000000000006', 'STR_OP_PATT', 'Opening Stock (Pattern)', 'architecture', '/stores/opening-pattern', 'STORES', 10, 'OP_PATT'),
('30000000-0000-0000-0000-000000000006', 'STR_OP_CORE', 'Opening Stock (Core)', 'grain', '/stores/opening-core', 'STORES', 11, 'OP_CORE'),
('30000000-0000-0000-0000-000000000006', 'STR_REQ', 'Material Requisition', 'assignment_turned_in', '/stores/requisition', 'STORES', 12, 'MAT_REQ'),
('30000000-0000-0000-0000-000000000006', 'STR_RET', 'Material Return', 'assignment_return', '/stores/return', 'STORES', 13, 'MAT_RET'),
('30000000-0000-0000-0000-000000000006', 'STR_CUST_RET', 'Customer Return Entry', 'replay', '/stores/customer-return', 'STORES', 14, 'CUST_RET'),
('30000000-0000-0000-0000-000000000006', 'STR_INSP_INT', 'Inspection Intimation', 'announcement', '/stores/inspection-intimation', 'STORES', 15, 'INSP_INT'),
('30000000-0000-0000-0000-000000000006', 'STR_GATE_IN', 'Gate In', 'door_sliding', '/stores/gate-in', 'STORES', 16, 'GATE_IN'),
('30000000-0000-0000-0000-000000000006', 'STR_GATE_OUT', 'Gate Out', 'meeting_room', '/stores/gate-out', 'STORES', 17, 'GATE_OUT'),
('30000000-0000-0000-0000-000000000006', 'STR_WH_INWARD', 'Material Inward - Warehouse', 'warehouse', '/stores/warehouse-inward', 'STORES', 18, 'WH_IN'),
('30000000-0000-0000-0000-000000000006', 'STR_CUST_GRN', 'Customer GRN', 'fact_check', '/stores/customer-grn', 'STORES', 19, 'CUST_GRN'),
('30000000-0000-0000-0000-000000000006', 'STR_DISASSEMBLE', 'Disassemble Entry', 'dashboard_customize', '/stores/disassemble', 'STORES', 20, 'DISASSEMBLE'),
('30000000-0000-0000-0000-000000000006', 'STR_ELEM_RECOV', 'Element Recovery', 'auto_fix_high', '/stores/element-recovery', 'STORES', 21, 'ELEM_REC')
ON CONFLICT (code) DO NOTHING;

-- Planning Sub-items
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order, doc_type) VALUES
('30000000-0000-0000-0000-000000000007', 'PLN_MOLD', 'Daily Mold Plan', 'table_chart', '/planning/mold-plan', 'PLANNING', 1, 'MOLD_PLAN'),
('30000000-0000-0000-0000-000000000007', 'PLN_CORE', 'Daily Core Plan', 'calendar_today', '/planning/core-plan', 'PLANNING', 2, 'CORE_PLAN'),
('30000000-0000-0000-0000-000000000007', 'PLN_MELT_POUR', 'Daily Melt and Pour Plan', 'schedule', '/planning/melt-pour-plan', 'PLANNING', 3, 'MELT_PLAN')
ON CONFLICT (code) DO NOTHING;

-- Production Sub-items
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order, doc_type) VALUES
('30000000-0000-0000-0000-000000000008', 'PRD_MOLD', 'Mold Production', 'view_column', '/production/mold', 'PRODUCTION', 1, 'MOLD_PROD'),
('30000000-0000-0000-0000-000000000008', 'PRD_CORE', 'Core Production', 'grain', '/production/core', 'PRODUCTION', 2, 'CORE_PROD'),
('30000000-0000-0000-0000-000000000008', 'PRD_MELTING', 'Melting Entry', 'local_fire_department', '/production/melting', 'PRODUCTION', 3, 'MELT_ENTRY'),
('30000000-0000-0000-0000-000000000008', 'PRD_POURING', 'Pouring Entry', 'soup_kitchen', '/production/pouring', 'PRODUCTION', 4, 'POUR_ENTRY'),
('30000000-0000-0000-0000-000000000008', 'PRD_CHEM', 'Chemical Analysis', 'science', '/production/chemical-analysis', 'PRODUCTION', 5, 'CHEM_ANALYSIS'),
('30000000-0000-0000-0000-000000000008', 'PRD_MECH', 'Mechanical Analysis', 'fitness_center', '/production/mechanical-analysis', 'PRODUCTION', 6, 'MECH_ANALYSIS'),
('30000000-0000-0000-0000-000000000008', 'PRD_MICRO', 'Micro Analysis', 'biotech', '/production/micro-analysis', 'PRODUCTION', 7, 'MICRO_ANALYSIS'),
('30000000-0000-0000-0000-000000000008', 'PRD_MOLD_REJ', 'Molding Rejection Entry', 'cancel', '/production/molding-rejection', 'PRODUCTION', 8, 'MOLD_REJ'),
('30000000-0000-0000-0000-000000000008', 'PRD_CORE_REJ', 'Core Rejection Entry', 'highlight_off', '/production/core-rejection', 'PRODUCTION', 9, 'CORE_REJ'),
('30000000-0000-0000-0000-000000000008', 'PRD_CAST_REJ', 'Casting Rejection Entry', 'error_outline', '/production/casting-rejection', 'PRODUCTION', 10, 'CAST_REJ'),
('30000000-0000-0000-0000-000000000008', 'PRD_SPECTRO', 'Upload Spectro Reading', 'upload_file', '/production/spectro-upload', 'PRODUCTION', 11, 'SPECTRO_UP'),
('30000000-0000-0000-0000-000000000008', 'PRD_POWER', 'Power Consumption Entry', 'bolt', '/production/power-consumption', 'PRODUCTION', 12, 'POWER_ENTRY'),
('30000000-0000-0000-0000-000000000008', 'PRD_HEAT_REASON', 'Heat Reason', 'help_outline', '/production/heat-reason', 'PRODUCTION', 13, 'HEAT_REASON'),
('30000000-0000-0000-0000-000000000008', 'PRD_ASSEMBLY', 'Assembly Production', 'build', '/production/assembly-prod', 'PRODUCTION', 14, 'ASSY_PROD'),
('30000000-0000-0000-0000-000000000008', 'PRD_KNOCKOUT', 'Knock Out', 'touch_app', '/production/knockout', 'PRODUCTION', 15, 'KNOCKOUT'),
('30000000-0000-0000-0000-000000000008', 'PRD_BOLSTER', 'Bolster Machining', 'handyman', '/production/bolster', 'PRODUCTION', 16, 'BOLSTER'),
('30000000-0000-0000-0000-000000000008', 'PRD_FETTLING', 'Fettling', 'cleaning_services', '/production/fettling', 'PRODUCTION', 17, 'FETTLING'),
('30000000-0000-0000-0000-000000000008', 'PRD_INSP', 'Inspection', 'rule', '/production/inspection', 'PRODUCTION', 18, 'PROD_INSP'),
('30000000-0000-0000-0000-000000000008', 'PRD_GAUGING', 'Gauging', 'square_foot', '/production/gauging', 'PRODUCTION', 19, 'GAUGING'),
('30000000-0000-0000-0000-000000000008', 'PRD_SHOT_BLAST', 'Shot Blasting', 'blur_on', '/production/shot-blasting', 'PRODUCTION', 20, 'SHOT_BLAST'),
('30000000-0000-0000-0000-000000000008', 'PRD_SHOT_POST', 'Shot Blast Post', 'done_all', '/production/shot-blast-post', 'PRODUCTION', 21, 'SHOT_POST'),
('30000000-0000-0000-0000-000000000008', 'PRD_HEAT_CLR', 'Heat Clearance', 'verified', '/production/heat-clearance', 'PRODUCTION', 22, 'HEAT_CLR'),
('30000000-0000-0000-0000-000000000008', 'PRD_STAGE_INSP', 'Stage Inspection', 'fact_check', '/production/stage-inspection', 'PRODUCTION', 23, 'STAGE_INSP'),
('30000000-0000-0000-0000-000000000008', 'PRD_MACH_DRILL', 'Machining Drilling', 'filter_tilt_shift', '/production/machining-drilling', 'PRODUCTION', 24, 'MACH_DRILL'),
('30000000-0000-0000-0000-000000000008', 'PRD_LINER_WELD', 'Liner Welding Repair', 'healing', '/production/liner-welding', 'PRODUCTION', 25, 'LINER_WELD'),
('30000000-0000-0000-0000-000000000008', 'PRD_CORRECTION', 'Correction / Dilution', 'tune', '/production/correction-dilution', 'PRODUCTION', 26, 'CORRECTION')
ON CONFLICT (code) DO NOTHING;

-- Machine Shop Sub-items
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order, doc_type) VALUES
('30000000-0000-0000-0000-000000000009', 'MC_REJ', 'Machine Shop Rejection Entry', 'highlight_off', '/machine-shop/rejection', 'MACHINE SHOP', 1, 'MC_REJ'),
('30000000-0000-0000-0000-000000000009', 'MC_SCRAP', 'Machine Shop Scrap Entry', 'recycling', '/machine-shop/scrap', 'MACHINE SHOP', 2, 'MC_SCRAP'),
('30000000-0000-0000-0000-000000000009', 'MC_CALIB', 'Calibration Detail', 'precision_manufacturing', '/machine-shop/calibration', 'MACHINE SHOP', 3, 'MC_CALIB')
ON CONFLICT (code) DO NOTHING;

-- Job Work Sub-items
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order, doc_type) VALUES
('30000000-0000-0000-0000-000000000010', 'JW_RATE', 'Rate Contract for Casting', 'request_quote', '/job-work/rate-contract', 'JOB WORK', 1, 'JW_RATE'),
('30000000-0000-0000-0000-000000000010', 'JW_OUT', 'Job Out for Casting', 'logout', '/job-work/out', 'JOB WORK', 2, 'JW_OUT'),
('30000000-0000-0000-0000-000000000010', 'JW_RET', 'Job Return for Casting', 'login', '/job-work/return', 'JOB WORK', 3, 'JW_RET'),
('30000000-0000-0000-0000-000000000010', 'JW_LOSS', 'Job Loss for Casting', 'report_problem', '/job-work/loss', 'JOB WORK', 4, 'JW_LOSS'),
('30000000-0000-0000-0000-000000000010', 'JW_TRANSFER', 'Jobwork Transfer Entry', 'sync_alt', '/job-work/transfer', 'JOB WORK', 5, 'JW_TRANS'),
('30000000-0000-0000-0000-000000000010', 'JW_REJ', 'Job Work Rejection Entry', 'cancel', '/job-work/rejection', 'JOB WORK', 6, 'JW_REJ'),
('30000000-0000-0000-0000-000000000010', 'JW_ITC_5C', 'Invoice Mapping for ITC 5C', 'receipt', '/job-work/itc-5c', 'JOB WORK', 7, 'ITC_5C')
ON CONFLICT (code) DO NOTHING;

-- Sales Sub-items
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order, doc_type) VALUES
('30000000-0000-0000-0000-000000000011', 'SAL_INV', 'Sales Invoice', 'receipt', '/sales/invoice', 'SALES', 1, 'INVOICE'),
('30000000-0000-0000-0000-000000000011', 'SAL_PACK', 'Packing Details', 'inventory_2', '/sales/packing', 'SALES', 2, 'PACKING'),
('30000000-0000-0000-0000-000000000011', 'SAL_EXPORT', 'Export Details', 'flight_takeoff', '/sales/export', 'SALES', 3, 'EXPORT_DET'),
('30000000-0000-0000-0000-000000000011', 'SAL_ANNEX', 'Annexure Details', 'description', '/sales/annexure', 'SALES', 4, 'ANNEXURE'),
('30000000-0000-0000-0000-000000000011', 'SAL_EXP_VAL', 'Export Value Declaration', 'price_change', '/sales/export-val', 'SALES', 5, 'EXP_VAL'),
('30000000-0000-0000-0000-000000000011', 'SAL_CURRENCY', 'Currency Exchange', 'currency_exchange', '/sales/currency-exchange', 'SALES', 6, 'CURR_EXCH'),
('30000000-0000-0000-0000-000000000011', 'SAL_DISPATCH', 'Dispatch Advice', 'local_shipping', '/sales/dispatch-advice', 'SALES', 7, 'DISPATCH'),
('30000000-0000-0000-0000-000000000011', 'SAL_RECEIPT', 'Payment Receipt', 'payments', '/sales/payment-receipt', 'SALES', 8, 'PAY_RECEIPT'),
('30000000-0000-0000-0000-000000000011', 'SAL_STK_TRANS', 'Stock Transfer', 'compare_arrows', '/sales/stock-transfer', 'SALES', 9, 'STK_TRANS')
ON CONFLICT (code) DO NOTHING;

-- QC Sub-items
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order, doc_type) VALUES
('30000000-0000-0000-0000-000000000012', 'QC_TC', 'Test Certificate', 'verified_user', '/qc/test-certificate', 'QC', 1, 'TC'),
('30000000-0000-0000-0000-000000000012', 'QC_INW_REJ', 'Inward Rejection', 'cancel', '/qc/inward-rejection', 'QC', 2, 'QC_INW_REJ'),
('30000000-0000-0000-0000-000000000012', 'QC_REJ_TO_RM', 'Convert Rejection to RM', 'recycling', '/qc/rejection-to-rm', 'QC', 3, 'REJ_TO_RM'),
('30000000-0000-0000-0000-000000000012', 'QC_SCRAP_INSP', 'Scrap and Ferroalloy Inspection', 'analytics', '/qc/scrap-inspection', 'QC', 4, 'SCRAP_INSP'),
('30000000-0000-0000-0000-000000000012', 'QC_SAND_INSP', 'Incoming Sand Inspection', 'grain', '/qc/sand-inspection', 'QC', 5, 'SAND_INSP'),
('30000000-0000-0000-0000-000000000012', 'QC_OTHER_INSP', 'Other Material Inspection', 'check_circle', '/qc/other-inspection', 'QC', 6, 'OTHER_INSP'),
('30000000-0000-0000-0000-000000000012', 'QC_RAC', 'RAC Entry', 'groups', '/qc/rac-entry', 'QC', 7, 'RAC'),
('30000000-0000-0000-0000-000000000012', 'QC_CAST_DIM', 'Casting Dim Insp Entry', 'straighten', '/qc/dim-inspection', 'QC', 8, 'CAST_DIM'),
('30000000-0000-0000-0000-000000000012', 'QC_SAND_TEST', 'Sand Testing', 'science', '/qc/sand-testing', 'QC', 9, 'SAND_TEST'),
('30000000-0000-0000-0000-000000000012', 'QC_DM_INSP', 'DM Inspection Entry', 'biotech', '/qc/dm-inspection', 'QC', 10, 'DM_INSP')
ON CONFLICT (code) DO NOTHING;

-- Maintenance Sub-items
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order, doc_type) VALUES
('30000000-0000-0000-0000-000000000013', 'MNT_EQUIP', 'Equipment Master', 'build', '/maintenance/equipment', 'MAINTENANCE', 1, 'EQUIP'),
('30000000-0000-0000-0000-000000000013', 'MNT_BREAKDOWN', 'Breakdown Entry', 'warning', '/maintenance/breakdown', 'MAINTENANCE', 2, 'BREAKDOWN'),
('30000000-0000-0000-0000-000000000013', 'MNT_PM', 'Preventive Maintenance Schedule', 'event_repeat', '/maintenance/pm-schedule', 'MAINTENANCE', 3, 'PM_SCHED'),
('30000000-0000-0000-0000-000000000013', 'MNT_SPARE', 'Spare Issue', 'handyman', '/maintenance/spare-issue', 'MAINTENANCE', 4, 'SPARE_ISSUE')
ON CONFLICT (code) DO NOTHING;

-- Registers Sub-items
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order) VALUES
('30000000-0000-0000-0000-000000000014', 'REG_PO', 'PO Register', 'list_alt', '/registers/po', 'REGISTERS', 1),
('30000000-0000-0000-0000-000000000014', 'REG_GRN', 'GRN Register', 'view_list', '/registers/grn', 'REGISTERS', 2),
('30000000-0000-0000-0000-000000000014', 'REG_ISSUE', 'Issue Register', 'format_list_bulleted', '/registers/issue', 'REGISTERS', 3),
('30000000-0000-0000-0000-000000000014', 'REG_MELT', 'Melting Register', 'local_fire_department', '/registers/melting', 'REGISTERS', 4),
('30000000-0000-0000-0000-000000000014', 'REG_PROD', 'Production Register', 'factory', '/registers/production', 'REGISTERS', 5),
('30000000-0000-0000-0000-000000000014', 'REG_REJ', 'Rejection Register', 'report_problem', '/registers/rejection', 'REGISTERS', 6),
('30000000-0000-0000-0000-000000000014', 'REG_INV', 'Sales Invoice Register', 'receipt', '/registers/invoice', 'REGISTERS', 7),
('30000000-0000-0000-0000-000000000014', 'REG_TC', 'TC Register', 'verified', '/registers/tc', 'REGISTERS', 8),
('30000000-0000-0000-0000-000000000014', 'REG_STOCK', 'Stock Ledger Register', 'account_balance_wallet', '/registers/stock-ledger', 'REGISTERS', 9)
ON CONFLICT (code) DO NOTHING;

-- Reports Sub-items
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order) VALUES
('30000000-0000-0000-0000-000000000015', 'RPT_STOCK', 'Stock Balance & Valuation', 'inventory_2', '/reports/stock', 'REPORTS', 1),
('30000000-0000-0000-0000-000000000015', 'RPT_PURCHASE', 'Purchase & Inward Summary', 'shopping_cart', '/reports/purchase', 'REPORTS', 2),
('30000000-0000-0000-0000-000000000015', 'RPT_SALES', 'Sales & Dispatch Summary', 'point_of_sale', '/reports/sales', 'REPORTS', 3),
('30000000-0000-0000-0000-000000000015', 'RPT_PROD', 'Heat-Wise Production & Yield', 'precision_manufacturing', '/reports/production', 'REPORTS', 4),
('30000000-0000-0000-0000-000000000015', 'RPT_REJ', 'Rejection Analysis (Pareto)', 'pie_chart', '/reports/rejection', 'REPORTS', 5),
('30000000-0000-0000-0000-000000000015', 'RPT_HEAT', 'Heat History & Traceability', 'timeline', '/reports/heat-traceability', 'REPORTS', 6),
('30000000-0000-0000-0000-000000000015', 'RPT_PROFIT', 'Casting Profitability Report', 'trending_up', '/reports/casting-profitability', 'REPORTS', 7),
('30000000-0000-0000-0000-000000000015', 'RPT_GST', 'GST Summary (GSTR-1 & 3B)', 'account_balance', '/reports/gst', 'REPORTS', 8),
('30000000-0000-0000-0000-000000000015', 'RPT_LEDGER', 'Party Ledger & Outstanding', 'request_quote', '/reports/ledger-outstanding', 'REPORTS', 9)
ON CONFLICT (code) DO NOTHING;

-- Options Sub-items
INSERT INTO menu_items (parent_id, code, title, icon, route, module, sort_order) VALUES
('30000000-0000-0000-0000-000000000016', 'OPT_USERS', 'User Management', 'manage_accounts', '/options/users', 'OPTIONS', 1),
('30000000-0000-0000-0000-000000000016', 'OPT_ROLES', 'Role & Permission Editor', 'admin_panel_settings', '/options/roles', 'OPTIONS', 2),
('30000000-0000-0000-0000-000000000016', 'OPT_COMPANY', 'Company & FY Settings', 'business', '/options/company', 'OPTIONS', 3),
('30000000-0000-0000-0000-000000000016', 'OPT_SERIES', 'Number Series Settings', 'format_list_numbered', '/options/number-series', 'OPTIONS', 4),
('30000000-0000-0000-0000-000000000016', 'OPT_PRINT', 'Print Template Settings', 'print', '/options/print-templates', 'OPTIONS', 5),
('30000000-0000-0000-0000-000000000016', 'OPT_BACKUP', 'Database Backup & Restore', 'backup', '/options/backup', 'OPTIONS', 6)
ON CONFLICT (code) DO NOTHING;

-- =============================================================================
-- 11. GRANT ALL PERMISSIONS TO SUPER_ADMIN ROLE
-- =============================================================================

INSERT INTO role_permissions (role_id, menu_item_id, can_view, can_add, can_edit, can_delete, can_print, can_export, can_approve)
SELECT 
    '10000000-0000-0000-0000-000000000001',
    m.id,
    true, true, true, true, true, true, true
FROM menu_items m
ON CONFLICT (role_id, menu_item_id) DO UPDATE 
SET can_view = true, can_add = true, can_edit = true, can_delete = true, can_print = true, can_export = true, can_approve = true;
