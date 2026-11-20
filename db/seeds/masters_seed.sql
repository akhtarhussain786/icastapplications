-- =============================================================================
-- Comprehensive Master Definitions & Field Configurations for Generic Master Engine
-- =============================================================================

-- Ensure Master Definitions exist for all masters
INSERT INTO master_definitions (master_key, title, table_name, singular_name, category, icon) VALUES
('customer', 'Customer Master', 'customers', 'Customer', 'CORE', 'person'),
('supplier', 'Supplier Master', 'suppliers', 'Supplier', 'CORE', 'local_shipping'),
('pattern', 'Pattern Master', 'patterns', 'Pattern', 'CORE', 'architecture'),
('casting', 'Casting Master', 'castings', 'Casting', 'CORE', 'view_in_ar'),
('purchase_item', 'Purchase Item Master', 'purchase_items', 'Purchase Item', 'CORE', 'category'),
('foundry_return', 'Foundry Returns Master', 'foundry_returns_master', 'Foundry Return', 'CORE', 'recycling'),
('metal', 'Metal Master', 'metals', 'Metal', 'CORE', 'science'),
('charge', 'Charge Master', 'charges', 'Charge', 'CORE', 'attach_money'),
('service_item', 'Service Item Master', 'service_items', 'Service Item', 'CORE', 'home_repair_service'),
('fg_rate', 'FG Rate Master', 'fg_rates', 'FG Rate', 'CORE', 'price_check'),
('rm_rate', 'RM Rate Master', 'rm_rates', 'RM Rate', 'CORE', 'request_quote'),
('core', 'Core Master', 'cores', 'Core', 'CORE', 'grain'),
('assembly', 'Assembly Master', 'assemblies', 'Assembly', 'CORE', 'layers'),
('equipment', 'Equipment Master', 'equipments', 'Equipment', 'MAINTENANCE', 'build'),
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
('route_card', 'Route Card Master', 'route_cards', 'Route Card', 'PRODUCTION', 'card_membership'),
('meter', 'Meter Master', 'meters', 'Meter', 'MAINTENANCE', 'speed'),
('contract', 'Contract Master', 'contracts', 'Contract', 'COMMERCIAL', 'handshake'),
('ledger', 'Ledger Master', 'ledgers', 'Ledger', 'FINANCE', 'menu_book'),
('return_sand', 'Return Sand Master', 'return_sands', 'Return Sand', 'PRODUCTION', 'waves'),
('pattern_check_list', 'Pattern Check List', 'pattern_check_lists', 'Check Item', 'PATTERN', 'checklist'),
('sand_testing_para', 'Sand Testing Para Master', 'sand_testing_para_masters', 'Sand Parameter', 'QC', 'science'),
('state', 'State Master', 'states', 'State', 'GENERAL', 'map'),
('city', 'City Master', 'cities', 'City', 'GENERAL', 'location_city')
ON CONFLICT (master_key) DO UPDATE 
SET title = EXCLUDED.title, table_name = EXCLUDED.table_name, singular_name = EXCLUDED.singular_name, category = EXCLUDED.category;

-- =============================================================================
-- SAMPLE REALISTIC FOUNDRY DATA SEEDING
-- =============================================================================

-- Metals (SG Iron, Gray Iron, Cast Steel)
INSERT INTO metals (company_id, code, name, grade, density, pouring_temp_min, pouring_temp_max, description) VALUES
('a0000000-0000-0000-0000-000000000001', 'SG-400-12', 'Ductile Iron (SG Iron 400/12)', 'EN-GJS-400-12', 7.10, 1380.0, 1420.0, 'High elongation spheroidal graphite cast iron for automotive brackets'),
('a0000000-0000-0000-0000-000000000001', 'SG-500-7', 'Ductile Iron (SG Iron 500/7)', 'EN-GJS-500-7', 7.15, 1370.0, 1410.0, 'Medium tensile ductile iron for crankshafts and transmission housings'),
('a0000000-0000-0000-0000-000000000001', 'CI-FG-260', 'Gray Cast Iron FG 260', 'IS 210 FG 260', 7.20, 1360.0, 1400.0, 'Flake graphite gray iron with excellent vibration damping for machine beds'),
('a0000000-0000-0000-0000-000000000001', 'WCB-STEEL', 'Cast Carbon Steel WCB', 'ASTM A216 WCB', 7.85, 1540.0, 1580.0, 'High temperature cast carbon steel for valve bodies and flanges')
ON CONFLICT (company_id, code) DO NOTHING;

-- Furnaces
INSERT INTO furnaces (company_id, code, name, furnace_type, capacity_kg, power_rating_kw, lining_life_heats) VALUES
('a0000000-0000-0000-0000-000000000001', 'FURN-01', 'Inductotherm Medium Frequency #1', 'INDUCTION', 1500.0, 1000.0, 180),
('a0000000-0000-0000-0000-000000000001', 'FURN-02', 'Inductotherm Medium Frequency #2', 'INDUCTION', 1000.0, 750.0, 150)
ON CONFLICT (company_id, code) DO NOTHING;

-- Ladles
INSERT INTO ladles (company_id, code, name, ladle_type, capacity_kg, lining_life_heats) VALUES
('a0000000-0000-0000-0000-000000000001', 'LADLE-01', 'Bottom Pouring Treatment Ladle 1.5T', 'BOTTOM_POUR', 1500.0, 90),
('a0000000-0000-0000-0000-000000000001', 'LADLE-02', 'Lip Pouring Transfer Ladle 1.0T', 'LIP_POUR', 1000.0, 80)
ON CONFLICT (company_id, code) DO NOTHING;

-- Elements
INSERT INTO elements (company_id, code, name, chemical_symbol) VALUES
('a0000000-0000-0000-0000-000000000001', 'C', 'Carbon', 'C'),
('a0000000-0000-0000-0000-000000000001', 'Si', 'Silicon', 'Si'),
('a0000000-0000-0000-0000-000000000001', 'Mn', 'Manganese', 'Mn'),
('a0000000-0000-0000-0000-000000000001', 'P', 'Phosphorus', 'P'),
('a0000000-0000-0000-0000-000000000001', 'S', 'Sulphur', 'S'),
('a0000000-0000-0000-0000-000000000001', 'Cr', 'Chromium', 'Cr'),
('a0000000-0000-0000-0000-000000000001', 'Ni', 'Nickel', 'Ni'),
('a0000000-0000-0000-0000-000000000001', 'Mo', 'Molybdenum', 'Mo'),
('a0000000-0000-0000-0000-000000000001', 'Mg', 'Magnesium', 'Mg')
ON CONFLICT (company_id, code) DO NOTHING;

-- Rejection Reasons
INSERT INTO rejection_reasons (company_id, code, name, category, description) VALUES
('a0000000-0000-0000-0000-000000000001', 'REJ-SHRINK', 'Shrinkage Cavity', 'POURING', 'Localized shrinkage porosity due to inadequate risering'),
('a0000000-0000-0000-0000-000000000001', 'REJ-GAS', 'Gas Porosity / Blow Holes', 'POURING', 'Subsurface gas entrapment from damp sand or binder breakdown'),
('a0000000-0000-0000-0000-000000000001', 'REJ-SAND-INC', 'Sand Inclusion', 'MOLDING', 'Sand erosion or loose particles washed into cavity'),
('a0000000-0000-0000-0000-000000000001', 'REJ-MISRUN', 'Misrun / Cold Shut', 'POURING', 'Metal solidified before filling cavity due to low pouring temp'),
('a0000000-0000-0000-0000-000000000001', 'REJ-SHIFT', 'Mold Shift / Cross Joint', 'MOLDING', 'Mismatch between cope and drag flask alignment'),
('a0000000-0000-0000-0000-000000000001', 'REJ-NOD-LOW', 'Low Nodularity (<80%)', 'QC', 'Insufficient residual Mg treatment in ductile iron')
ON CONFLICT (company_id, code) DO NOTHING;

-- Sand Types
INSERT INTO sand_types (company_id, code, name, grain_fineness_gfn) VALUES
('a0000000-0000-0000-0000-000000000001', 'SILICA-55', 'Silica Sand GFN 50-55', 52.5),
('a0000000-0000-0000-0000-000000000001', 'SILICA-65', 'High Purity Silica Sand GFN 60-65', 63.0),
('a0000000-0000-0000-0000-000000000001', 'CHROMITE-45', 'Chromite Sand Grade A', 45.0)
ON CONFLICT (company_id, code) DO NOTHING;

-- Customers
INSERT INTO customers (company_id, code, name, customer_type, gstin, state, state_code, city, credit_days, credit_limit) VALUES
('a0000000-0000-0000-0000-000000000001', 'CUST-001', 'Bharat Forge & Heavy Engineering Ltd.', 'OEM', '27AABCB1234F1Z0', 'Maharashtra', '27', 'Pune', 45, 5000000),
('a0000000-0000-0000-0000-000000000001', 'CUST-002', 'Mahindra Auto Components Division', 'OEM', '27AAACM5678M1Z2', 'Maharashtra', '27', 'Nashik', 30, 3500000),
('a0000000-0000-0000-0000-000000000001', 'CUST-003', 'Kirloskar Oil Engines Transmission Plant', 'TIER_1', '27AAACK9012K1Z5', 'Maharashtra', '27', 'Kolhapur', 30, 2000000),
('a0000000-0000-0000-0000-000000000001', 'CUST-004', 'Gujarat Valve & Pumps Corporation', 'EXPORT', '24AAACG3456G1Z9', 'Gujarat', '24', 'Ahmedabad', 60, 4000000)
ON CONFLICT (company_id, code) DO NOTHING;

-- Suppliers
INSERT INTO suppliers (company_id, code, name, supplier_type, gstin, state, state_code, city, credit_days) VALUES
('a0000000-0000-0000-0000-000000000001', 'SUPP-001', 'Tata Steel Industrial Raw Materials', 'MANUFACTURER', '27AAACT0001T1Z4', 'Maharashtra', '27', 'Mumbai', 30),
('a0000000-0000-0000-0000-000000000001', 'SUPP-002', 'Hindalco Ferro Alloys & Inoculants', 'MANUFACTURER', '23AAACH2222H1Z1', 'Madhya Pradesh', '23', 'Bhopal', 45),
('a0000000-0000-0000-0000-000000000001', 'SUPP-003', 'Western Scrap & Metal Merchants', 'TRADER', '27AAACW8888W1Z3', 'Maharashtra', '27', 'Kolhapur', 15),
('a0000000-0000-0000-0000-000000000001', 'SUPP-004', 'Kolkata Bentonite & Chemicals Corp.', 'TRADER', '19AAACK7777K1Z8', 'West Bengal', '19', 'Kolkata', 30)
ON CONFLICT (company_id, code) DO NOTHING;

-- Purchase Items
INSERT INTO purchase_items (company_id, code, name, category, item_type, uom, hsn_code, min_order_qty, standard_rate) VALUES
('a0000000-0000-0000-0000-000000000001', 'RM-SCRAP-01', 'Heavy Melting Steel Scrap (HMS 1)', 'Raw Material', 'RM', 'KG', '7204', 1000.0, 42.50),
('a0000000-0000-0000-0000-000000000001', 'RM-PIG-IRON', 'Low Carbon Foundry Pig Iron', 'Raw Material', 'RM', 'KG', '7201', 5000.0, 48.00),
('a0000000-0000-0000-0000-000000000001', 'FA-FE-SI-75', 'Ferro Silicon 75%', 'Ferro Alloy', 'RM', 'KG', '7202', 500.0, 135.00),
('a0000000-0000-0000-0000-000000000001', 'FA-FE-MN', 'Ferro Manganese High Carbon', 'Ferro Alloy', 'RM', 'KG', '7202', 500.0, 98.00),
('a0000000-0000-0000-0000-000000000001', 'FA-FE-SI-MG', 'FeSiMg Nodulizer (Mg 5-6%)', 'Inoculant', 'RM', 'KG', '7202', 200.0, 195.00),
('a0000000-0000-0000-0000-000000000001', 'CHEM-BENTONITE', 'Activated Sodium Bentonite Powder', 'Chemical', 'Consumable', 'KG', '2508', 1000.0, 8.50),
('a0000000-0000-0000-0000-000000000001', 'CHEM-COAL-DUST', 'High Lustrous Carbon Coal Dust', 'Chemical', 'Consumable', 'KG', '2701', 500.0, 12.00)
ON CONFLICT (company_id, code) DO NOTHING;

-- Foundry Returns Master
INSERT INTO foundry_returns_master (company_id, code, name, return_type, scrap_rate) VALUES
('a0000000-0000-0000-0000-000000000001', 'RET-RR-SG', 'SG Iron Runner & Risers', 'Runner Riser', 38.00),
('a0000000-0000-0000-0000-000000000001', 'RET-RR-CI', 'Gray Cast Iron Runner & Risers', 'Runner Riser', 34.00),
('a0000000-0000-0000-0000-000000000001', 'RET-REJ-CAST', 'Rejected Casting Scrap (Clean)', 'Rejected Casting', 39.50),
('a0000000-0000-0000-0000-000000000001', 'RET-SLAG-MET', 'Reclaimed Metal from Slag / Skull', 'Floor Scrap', 28.00)
ON CONFLICT (company_id, code) DO NOTHING;

-- Patterns
INSERT INTO patterns (company_id, code, name, material, cavity_count, box_size, total_life_cycles, current_life_cycles, location) VALUES
('a0000000-0000-0000-0000-000000000001', 'PAT-BRKT-01', 'Steering Bracket Pattern Set', 'Aluminum', 4, '600x500x200', 60000, 12450, 'Rack-A-01'),
('a0000000-0000-0000-0000-000000000001', 'PAT-HSG-02', 'Gearbox Housing Shell Pattern', 'Cast Iron', 2, '800x700x350', 100000, 34200, 'Rack-B-04'),
('a0000000-0000-0000-0000-000000000001', 'PAT-FLANGE-03', 'High Pressure Pipe Flange 6 Inch', 'Wood', 2, '500x500x150', 15000, 4800, 'Rack-C-02')
ON CONFLICT (company_id, code) DO NOTHING;

-- Castings
INSERT INTO castings (company_id, code, name, drawing_no, revision_no, net_weight, gross_weight, yield_pct, hsn_code) VALUES
('a0000000-0000-0000-0000-000000000001', 'CAST-BRKT-01', 'Front Steering Bracket SG400', 'DWG-BF-8821', 'R3', 14.50, 21.00, 69.05, '7325'),
('a0000000-0000-0000-0000-000000000001', 'CAST-HSG-02', 'Transmission Housing CI FG260', 'DWG-MH-4402', 'R1', 48.20, 72.00, 66.94, '7325'),
('a0000000-0000-0000-0000-000000000001', 'CAST-FLG-03', '6 Inch ANSI 300 Flange WCB', 'DWG-GV-1109', 'R0', 22.00, 31.50, 69.84, '7307')
ON CONFLICT (company_id, code) DO NOTHING;

-- Moldlines
INSERT INTO moldlines (company_id, code, name, capacity_molds_per_hr) VALUES
('a0000000-0000-0000-0000-000000000001', 'LINE-DISA-01', 'DISA Match 130 High Pressure Line', 120),
('a0000000-0000-0000-0000-000000000001', 'LINE-JOLT-02', 'Simultaneous Jolt Squeeze Line', 45)
ON CONFLICT (company_id, code) DO NOTHING;

-- Packing Types
INSERT INTO packing_types (company_id, code, name, description) VALUES
('a0000000-0000-0000-0000-000000000001', 'PACK-PALLET', 'Wooden Heat-Treated Euro Pallet with Strapping', 'ISPM-15 certified for export'),
('a0000000-0000-0000-0000-000000000001', 'PACK-BIN', 'Steel Stacking Gitterbox / Wire Mesh Bin', 'Returnable customer container'),
('a0000000-0000-0000-0000-000000000001', 'PACK-CORRUGATED', 'Heavy Duty 7-Ply Corrugated Box on Skid', 'Domestic protective carton')
ON CONFLICT (company_id, code) DO NOTHING;

-- Cost Centers
INSERT INTO cost_centers (company_id, code, name) VALUES
('a0000000-0000-0000-0000-000000000001', 'CC-MELTING', 'Melting & Alloying Cost Center'),
('a0000000-0000-0000-0000-000000000001', 'CC-MOLDING', 'Molding & Sand Preparation'),
('a0000000-0000-0000-0000-000000000001', 'CC-FETTLING', 'Fettling, Shotblast & Grinding'),
('a0000000-0000-0000-0000-000000000001', 'CC-MACHINING', 'Proof Machining & CNC Drilling')
ON CONFLICT (company_id, code) DO NOTHING;
