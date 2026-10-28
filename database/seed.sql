-- Seed Data for Site Manager

-- Users
INSERT INTO users (id, phone, name, role, language) VALUES
('user_contractor_1', '+919876543210', 'Vikram Malhotra', 'contractor', 'hinglish'),
('user_supervisor_1', '+919812345678', 'Ramesh Kumar', 'supervisor', 'hinglish'),
('user_supervisor_2', '+919823456789', 'Suresh Patel', 'supervisor', 'hinglish'),
('user_client_1', '+919834567890', 'Anil Sharma', 'client', 'hinglish')
ON CONFLICT (id) DO NOTHING;

-- Sites
INSERT INTO sites (id, contractor_id, name, type, address, latitude, longitude, geofence_radius, budget, start_date, target_date, status) VALUES
('site_1', 'user_contractor_1', 'Green Villa (Site A)', 'residential', 'Plot 42, Sector 15, Gurugram, Haryana', 28.4595, 77.0266, 150, 4500000.00, '2026-01-10', '2026-12-20', 'active'),
('site_2', 'user_contractor_1', 'Galaxy Heights (Site B)', 'commercial', 'Survey 88, Whitefield, Bengaluru, Karnataka', 12.9698, 77.7499, 200, 12500000.00, '2026-02-01', '2027-06-30', 'active'),
('site_3', 'user_contractor_1', 'Sharma Residence', 'renovation', 'B-12, Model Town, Delhi', 28.7041, 77.1925, 150, 1800000.00, '2026-03-01', '2026-08-15', 'active')
ON CONFLICT (id) DO NOTHING;

-- Site Supervisor Assignments
INSERT INTO site_supervisors (site_id, supervisor_id) VALUES
('site_1', 'user_supervisor_1'),
('site_2', 'user_supervisor_1'),
('site_3', 'user_supervisor_2')
ON CONFLICT (site_id, supervisor_id) DO NOTHING;

-- Labour Attendance
INSERT INTO labour_attendance (id, site_id, date, trade, count, wage_rate, supervisor_id, synced) VALUES
('lab_1', 'site_1', CURRENT_DATE, 'mistri', 6, 900.00, 'user_supervisor_1', true),
('lab_2', 'site_1', CURRENT_DATE, 'helper', 4, 550.00, 'user_supervisor_1', true),
('lab_3', 'site_1', CURRENT_DATE, 'electrician', 2, 850.00, 'user_supervisor_1', true),
('lab_4', 'site_2', CURRENT_DATE, 'mason', 10, 950.00, 'user_supervisor_1', true),
('lab_5', 'site_2', CURRENT_DATE, 'helper', 12, 550.00, 'user_supervisor_1', true)
ON CONFLICT (id) DO NOTHING;

-- Materials
INSERT INTO materials (id, site_id, date, item, quantity, unit, action, cost, supplier, supervisor_id, synced) VALUES
('mat_1', 'site_1', CURRENT_DATE, 'cement', 20, 'bag', 'received', 7600.00, 'UltraTech Depot', 'user_supervisor_1', true),
('mat_2', 'site_1', CURRENT_DATE, 'sand', 1, 'truck', 'received', 14500.00, 'Balaji Traders', 'user_supervisor_1', true),
('mat_3', 'site_1', CURRENT_DATE, 'steel', 500, 'kg', 'used', 32000.00, 'Tata Tiscon', 'user_supervisor_1', true),
('mat_4', 'site_2', CURRENT_DATE, 'bricks', 3000, 'piece', 'received', 27000.00, 'Red Brick Kiln', 'user_supervisor_1', true)
ON CONFLICT (id) DO NOTHING;

-- Expenses
INSERT INTO expenses (id, site_id, date, category, payee, amount, description, supervisor_id, synced) VALUES
('exp_1', 'site_1', CURRENT_DATE, 'labour', 'Raju (Chai & Snacks)', 800.00, 'Worker refreshments and local tea', 'user_supervisor_1', true),
('exp_2', 'site_1', CURRENT_DATE, 'equipment', 'Diesel for Generator', 2000.00, '25 Litres diesel', 'user_supervisor_1', true),
('exp_3', 'site_2', CURRENT_DATE, 'transport', 'Tractor Trolley Freight', 1500.00, 'Sand unloading trip', 'user_supervisor_1', true)
ON CONFLICT (id) DO NOTHING;

-- Subcontractors
INSERT INTO subcontractors (id, name, trade, phone, site_id, contract_amount, paid_amount) VALUES
('sub_1', 'Sunil Plumber', 'Plumbing & Sanitary', '+919711223344', 'site_1', 120000.00, 45000.00),
('sub_2', 'Manoj Electricals', 'Electrical Wiring', '+919722334455', 'site_1', 150000.00, 60000.00),
('sub_3', 'Kamal Glass & Fabrication', 'Aluminium & Glass', '+919733445566', 'site_2', 350000.00, 100000.00)
ON CONFLICT (id) DO NOTHING;

-- Subcontractor Tasks
INSERT INTO subcontractor_tasks (id, subcontractor_id, site_id, date, task_description, status, supervisor_id, synced) VALUES
('task_1', 'sub_1', 'site_1', CURRENT_DATE, '1st Floor master bathroom pipe laying complete', 'completed', 'user_supervisor_1', true),
('task_2', 'sub_2', 'site_1', CURRENT_DATE, 'Conduit fitting on living room ceiling in progress', 'in_progress', 'user_supervisor_1', true)
ON CONFLICT (id) DO NOTHING;

-- Progress Updates
INSERT INTO progress_updates (id, site_id, date, milestone, description, percentage, supervisor_id, synced) VALUES
('prog_1', 'site_1', CURRENT_DATE, 'column', 'Ground floor column casting and shuttering 80% done', 42, 'user_supervisor_1', true),
('prog_2', 'site_2', CURRENT_DATE, 'slab', '2nd floor slab curing completed', 65, 'user_supervisor_1', true)
ON CONFLICT (id) DO NOTHING;

-- Drawings
INSERT INTO drawings (id, site_id, name, version, file_url, uploaded_by) VALUES
('drw_1', 'site_1', 'Structural Column Layout v2', 'v2', 'https://images.unsplash.com/photo-1503387762-592deb58ef4e?auto=format&fit=crop&w=800&q=80', 'user_contractor_1'),
('drw_2', 'site_1', 'Electrical Conduit Diagram v1', 'v1', 'https://images.unsplash.com/photo-1541888946425-d0fbb186c5f7?auto=format&fit=crop&w=800&q=80', 'user_contractor_1'),
('drw_3', 'site_2', 'HVAC Duct & Ceiling Section v3', 'v3', 'https://images.unsplash.com/photo-1581094794329-c8112a89af12?auto=format&fit=crop&w=800&q=80', 'user_contractor_1')
ON CONFLICT (id) DO NOTHING;

-- Customer Requirements
INSERT INTO customer_requirements (id, site_id, client_id, requirement, budget, deadline, status) VALUES
('req_1', 'site_1', 'user_client_1', 'Client ko modular kitchen chahiye with Hafele fittings', 200000.00, '2026-09-30', 'in_progress'),
('req_2', 'site_1', 'user_client_1', 'Italian marble flooring in drawing room', 180000.00, '2026-10-15', 'pending')
ON CONFLICT (id) DO NOTHING;

-- Payments
INSERT INTO payments (id, site_id, type, party, amount, date, description, supervisor_id, synced) VALUES
('pay_1', 'site_1', 'received', 'Sharma ji (Client installment 2)', 50000.00, CURRENT_DATE, 'Slab completion milestone payment', 'user_supervisor_1', true),
('pay_2', 'site_1', 'paid', 'Sunil Plumber (Advance)', 10000.00, CURRENT_DATE, 'Material purchase advance', 'user_supervisor_1', true)
ON CONFLICT (id) DO NOTHING;

-- Alerts
INSERT INTO alerts (id, site_id, type, message, severity, is_read) VALUES
('alt_1', 'site_1', 'budget', 'Material spend crossed 45% of allocated phase budget', 'medium', false),
('alt_2', 'site_1', 'progress', 'Column casting pending 2 days past scheduled sprint target', 'low', false),
('alt_3', 'site_2', 'safety', 'Safety netting installation due on 3rd floor scaffolding', 'high', false)
ON CONFLICT (id) DO NOTHING;

-- Chat Messages
INSERT INTO chat_messages (id, site_id, sender_id, message_type, content, ai_processed, synced) VALUES
('msg_1', 'site_1', 'user_supervisor_1', 'audio', 'Aaj 6 mistri, 4 helper aaye. 20 bag cement aaya aur Raju ko 800 diya chai nashta ke liye.', true, true),
('msg_2', 'site_1', 'user_contractor_1', 'system', '✅ Logged for Green Villa (Site A):
• 6 Mistri attendance
• 4 Helper attendance
• 20 bags cement received
• ₹800 paid to Raju

Anything else?', true, true)
ON CONFLICT (id) DO NOTHING;
