/**
 * Site Manager - Node.js Express REST API
 * Handles all 10 core construction management functions, offline sync batch processing,
 * and proxying to the Python AI service.
 */

const express = require('express');
const cors = require('cors');
const multer = require('multer');
const http = require('http');

const app = express();
const PORT = process.env.PORT || 3000;
const AI_SERVICE_URL = process.env.AI_SERVICE_URL || 'http://localhost:8000';

app.use(cors());
app.use(express.json({ limit: '20mb' }));
app.use(express.urlencoded({ extended: true, limit: '20mb' }));

const upload = multer({ storage: multer.memoryStorage() });

// In-Memory Data Store (Initialized with realistic construction seed data)
const db = {
  users: [
    { id: 'user_contractor_1', phone: '+919876543210', name: 'Vikram Malhotra', role: 'contractor', language: 'hinglish' },
    { id: 'user_supervisor_1', phone: '+919812345678', name: 'Ramesh Kumar', role: 'supervisor', language: 'hinglish' },
    { id: 'user_supervisor_2', phone: '+919823456789', name: 'Suresh Patel', role: 'supervisor', language: 'hinglish' },
    { id: 'user_client_1', phone: '+919834567890', name: 'Anil Sharma', role: 'client', language: 'hinglish' }
  ],
  sites: [
    {
      id: 'site_1',
      contractor_id: 'user_contractor_1',
      name: 'Green Villa (Site A)',
      type: 'residential',
      address: 'Plot 42, Sector 15, Gurugram, Haryana',
      latitude: 28.4595,
      longitude: 77.0266,
      geofence_radius: 150,
      budget: 4500000,
      start_date: '2026-01-10',
      target_date: '2026-12-20',
      status: 'active'
    },
    {
      id: 'site_2',
      contractor_id: 'user_contractor_1',
      name: 'Galaxy Heights (Site B)',
      type: 'commercial',
      address: 'Survey 88, Whitefield, Bengaluru, Karnataka',
      latitude: 12.9698,
      longitude: 77.7499,
      geofence_radius: 200,
      budget: 12500000,
      start_date: '2026-02-01',
      target_date: '2027-06-30',
      status: 'active'
    },
    {
      id: 'site_3',
      contractor_id: 'user_contractor_1',
      name: 'Sharma Residence',
      type: 'renovation',
      address: 'B-12, Model Town, Delhi',
      latitude: 28.7041,
      longitude: 77.1925,
      geofence_radius: 150,
      budget: 1800000,
      start_date: '2026-03-01',
      target_date: '2026-08-15',
      status: 'active'
    }
  ],
  site_supervisors: [
    { site_id: 'site_1', supervisor_id: 'user_supervisor_1' },
    { site_id: 'site_2', supervisor_id: 'user_supervisor_1' },
    { site_id: 'site_3', supervisor_id: 'user_supervisor_2' }
  ],
  labour: [
    { id: 'lab_1', site_id: 'site_1', date: new Date().toISOString().split('T')[0], trade: 'mistri', count: 6, wage_rate: 900, supervisor_id: 'user_supervisor_1', synced: true },
    { id: 'lab_2', site_id: 'site_1', date: new Date().toISOString().split('T')[0], trade: 'helper', count: 4, wage_rate: 550, supervisor_id: 'user_supervisor_1', synced: true },
    { id: 'lab_3', site_id: 'site_2', date: new Date().toISOString().split('T')[0], trade: 'mason', count: 10, wage_rate: 950, supervisor_id: 'user_supervisor_1', synced: true },
    { id: 'lab_4', site_id: 'site_2', date: new Date().toISOString().split('T')[0], trade: 'helper', count: 12, wage_rate: 550, supervisor_id: 'user_supervisor_1', synced: true }
  ],
  materials: [
    { id: 'mat_1', site_id: 'site_1', date: new Date().toISOString().split('T')[0], item: 'cement', quantity: 20, unit: 'bag', action: 'received', cost: 7600, supplier: 'UltraTech Depot', supervisor_id: 'user_supervisor_1', synced: true },
    { id: 'mat_2', site_id: 'site_1', date: new Date().toISOString().split('T')[0], item: 'sand', quantity: 1, unit: 'truck', action: 'received', cost: 14500, supplier: 'Balaji Traders', supervisor_id: 'user_supervisor_1', synced: true },
    { id: 'mat_3', site_id: 'site_1', date: new Date().toISOString().split('T')[0], item: 'steel', quantity: 500, unit: 'kg', action: 'used', cost: 32000, supplier: 'Tata Tiscon', supervisor_id: 'user_supervisor_1', synced: true },
    { id: 'mat_4', site_id: 'site_2', date: new Date().toISOString().split('T')[0], item: 'bricks', quantity: 3000, unit: 'piece', action: 'received', cost: 27000, supplier: 'Red Brick Kiln', supervisor_id: 'user_supervisor_1', synced: true }
  ],
  expenses: [
    { id: 'exp_1', site_id: 'site_1', date: new Date().toISOString().split('T')[0], category: 'labour', payee: 'Raju (Chai & Snacks)', amount: 800, description: 'Worker refreshments', supervisor_id: 'user_supervisor_1', synced: true },
    { id: 'exp_2', site_id: 'site_1', date: new Date().toISOString().split('T')[0], category: 'equipment', payee: 'Diesel for Generator', amount: 2000, description: '25L diesel', supervisor_id: 'user_supervisor_1', synced: true },
    { id: 'exp_3', site_id: 'site_2', date: new Date().toISOString().split('T')[0], category: 'transport', payee: 'Tractor Trolley Freight', amount: 1500, description: 'Sand unloading', supervisor_id: 'user_supervisor_1', synced: true }
  ],
  subcontractors: [
    { id: 'sub_1', name: 'Sunil Plumber', trade: 'Plumbing & Sanitary', phone: '+919711223344', site_id: 'site_1', contract_amount: 120000, paid_amount: 45000 },
    { id: 'sub_2', name: 'Manoj Electricals', trade: 'Electrical Wiring', phone: '+919722334455', site_id: 'site_1', contract_amount: 150000, paid_amount: 60000 },
    { id: 'sub_3', name: 'Kamal Glass & Fab', trade: 'Aluminium & Glass', phone: '+919733445566', site_id: 'site_2', contract_amount: 350000, paid_amount: 100000 }
  ],
  subcontractor_tasks: [
    { id: 'task_1', subcontractor_id: 'sub_1', site_id: 'site_1', date: new Date().toISOString().split('T')[0], task_description: '1st Floor master bathroom pipe laying complete', status: 'completed', supervisor_id: 'user_supervisor_1', synced: true },
    { id: 'task_2', subcontractor_id: 'sub_2', site_id: 'site_1', date: new Date().toISOString().split('T')[0], task_description: 'Conduit fitting on living room ceiling', status: 'in_progress', supervisor_id: 'user_supervisor_1', synced: true }
  ],
  progress: [
    { id: 'prog_1', site_id: 'site_1', date: new Date().toISOString().split('T')[0], milestone: 'column', description: 'Ground floor column casting 80% complete', photo_url: 'https://images.unsplash.com/photo-1541888946425-d0fbb186c5f7?auto=format&fit=crop&w=600&q=80', percentage: 42, supervisor_id: 'user_supervisor_1', synced: true },
    { id: 'prog_2', site_id: 'site_2', date: new Date().toISOString().split('T')[0], milestone: 'slab', description: '2nd floor slab curing completed', photo_url: 'https://images.unsplash.com/photo-1503387762-592deb58ef4e?auto=format&fit=crop&w=600&q=80', percentage: 65, supervisor_id: 'user_supervisor_1', synced: true }
  ],
  drawings: [
    { id: 'drw_1', site_id: 'site_1', name: 'Column Layout & Foundation', version: 'v2', file_url: 'https://images.unsplash.com/photo-1503387762-592deb58ef4e?auto=format&fit=crop&w=800&q=80', uploaded_by: 'user_contractor_1', uploaded_at: new Date().toISOString() },
    { id: 'drw_2', site_id: 'site_1', name: 'Electrical & Plumbing Layout', version: 'v1', file_url: 'https://images.unsplash.com/photo-1541888946425-d0fbb186c5f7?auto=format&fit=crop&w=800&q=80', uploaded_by: 'user_contractor_1', uploaded_at: new Date().toISOString() },
    { id: 'drw_3', site_id: 'site_2', name: 'HVAC Duct & Ceiling Section', version: 'v3', file_url: 'https://images.unsplash.com/photo-1581094794329-c8112a89af12?auto=format&fit=crop&w=800&q=80', uploaded_by: 'user_contractor_1', uploaded_at: new Date().toISOString() }
  ],
  requirements: [
    { id: 'req_1', site_id: 'site_1', client_id: 'user_client_1', requirement: 'Client ko modular kitchen chahiye with Hafele fittings', budget: 200000, deadline: '2026-11-30', status: 'in_progress' },
    { id: 'req_2', site_id: 'site_1', client_id: 'user_client_1', requirement: 'Italian marble flooring in drawing room', budget: 180000, deadline: '2026-12-15', status: 'pending' }
  ],
  payments: [
    { id: 'pay_1', site_id: 'site_1', type: 'received', party: 'Sharma ji (Client)', amount: 50000, date: new Date().toISOString().split('T')[0], description: 'Slab completion advance', supervisor_id: 'user_supervisor_1', synced: true },
    { id: 'pay_2', site_id: 'site_1', type: 'paid', party: 'Sunil Plumber', amount: 10000, date: new Date().toISOString().split('T')[0], description: 'Plumbing materials advance', supervisor_id: 'user_supervisor_1', synced: true }
  ],
  alerts: [
    { id: 'alt_1', site_id: 'site_1', type: 'budget', message: 'Material spend crossed 45% of allocated phase budget', severity: 'medium', is_read: false },
    { id: 'alt_2', site_id: 'site_1', type: 'progress', message: 'Column casting target due tomorrow', severity: 'low', is_read: false }
  ],
  chat_messages: [
    { id: 'msg_1', site_id: 'site_1', sender_id: 'user_supervisor_1', message_type: 'audio', content: 'Aaj 6 mistri, 4 helper aaye. 20 bag cement aaya aur Raju ko 800 diya.', ai_processed: true, synced: true, created_at: new Date().toISOString() },
    { id: 'msg_2', site_id: 'site_1', sender_id: 'user_contractor_1', message_type: 'system', content: '✅ Logged for Green Villa (Site A):\n• 6 Mistri attendance\n• 4 Helper attendance\n• 20 bags cement received\n• ₹800 paid to Raju\n\nAnything else?', ai_processed: true, synced: true, created_at: new Date().toISOString() }
  ],
  workers: [
    { id: 'worker_1', name: 'Rajesh Sharma', phone: '+919811223344', assigned_site_id: 'site_1', skill_category: 'mistri', wage_rate: 900, standard_working_hours: 8, has_smartphone: true },
    { id: 'worker_2', name: 'Sunil Verma', phone: '+919822334455', assigned_site_id: 'site_1', skill_category: 'helper', wage_rate: 600, standard_working_hours: 8, has_smartphone: true },
    { id: 'worker_3', name: 'Manoj Kumar', phone: '+919833445566', assigned_site_id: 'site_1', skill_category: 'mason', wage_rate: 850, standard_working_hours: 8, has_smartphone: true },
    { id: 'worker_4', name: 'Ramesh Yadav', phone: '+919844556677', assigned_site_id: 'site_1', skill_category: 'bar_bender', wage_rate: 800, standard_working_hours: 8, has_smartphone: false },
    { id: 'worker_5', name: 'Dinesh Patil', phone: '+919855667788', assigned_site_id: 'site_1', skill_category: 'carpenter', wage_rate: 850, standard_working_hours: 8, has_smartphone: true }
  ],
  worker_attendance: [
    { id: 'att_1', worker_id: 'worker_1', worker_name: 'Rajesh Sharma', site_id: 'site_1', date: new Date().toISOString().split('T')[0], check_in_time: '09:00 AM', check_out_time: '06:00 PM', net_working_hours: 8, status: 'Present', verification_method: 'gps_geofence' }
  ],
  tankers: [
    { id: 'tanker_1', site_id: 'site_1', supplier_name: 'Om Sai Water Suppliers', vehicle_number: 'MH-14-BW-4521', expected_litres: 10000, confirmed_litres: 7500, discrepancy_litres: 2500, route_deviation_detected: true, status: 'Potential Discrepancy', created_at: new Date().toISOString() }
  ],
  discrepancies: [
    { id: 'disc_1', site_id: 'site_1', item: 'water_tanker', title: 'Water Delivery Discrepancy Detected', description: 'Expected quantity: 10,000L. Confirmed: 7,500L. Difference: 2,500L. Driver stop deviation detected outside site. Please verify delivery record.', severity: 'high', status: 'Requires Verification', created_at: new Date().toISOString() }
  ],
  work_done_today: [
    {
      id: 'wdt_1',
      site_id: 'site_1',
      date: new Date().toISOString().split('T')[0],
      time: '04:30 PM',
      image_url: 'https://images.unsplash.com/photo-1541888946425-d0fbb186c5f7?auto=format&fit=crop&w=600&q=80',
      activity: 'Ground Floor Slab Reinforcement & Shuttering',
      completion_percent: 42,
      visible_materials: ['TMT 500D Steel', 'M25 Concrete', 'Shuttering Plywood'],
      quality_score: 'Excellent (94%)',
      simple_summary: 'Slab reinforcement steel tied according to structural drawings. Shuttering checked and aligned.',
      supervisor_notes: 'Casting planned for tomorrow 9 AM with 6 masons.',
      verified: true,
      created_at: new Date().toISOString()
    }
  ]
};

// Helper: Compute site health (🟢 green | 🟡 yellow | 🔴 red)
function getSiteHealth(siteId) {
  const alerts = db.alerts.filter(a => a.site_id === siteId && !a.is_read);
  const hasCritical = alerts.some(a => a.severity === 'high' || a.severity === 'critical');
  const hasMedium = alerts.some(a => a.severity === 'medium');
  if (hasCritical) return 'red';
  if (hasMedium) return 'yellow';
  return 'green';
}

// Helper: Calculate today's spend for a site
function getTodaySpend(siteId) {
  const today = new Date().toISOString().split('T')[0];
  const matCost = db.materials
    .filter(m => m.site_id === siteId && m.date === today)
    .reduce((sum, m) => sum + (Number(m.cost) || 0), 0);
  const expCost = db.expenses
    .filter(e => e.site_id === siteId && e.date === today)
    .reduce((sum, e) => sum + (Number(e.amount) || 0), 0);
  const labCost = db.labour
    .filter(l => l.site_id === siteId && l.date === today)
    .reduce((sum, l) => sum + ((Number(l.count) || 0) * (Number(l.wage_rate) || 600)), 0);
  return matCost + expCost + labCost;
}

// ----------------------------------------------------
// 1. AUTHENTICATION (Phone OTP)
// ----------------------------------------------------
app.post('/auth/send-otp', (req, res) => {
  const { phone } = req.body;
  if (!phone) return res.status(400).json({ error: 'Phone number required' });
  console.log(`[AUTH] Sent OTP 123456 to ${phone}`);
  return res.json({
    success: true,
    message: `6-digit OTP sent to ${phone}`,
    mock_otp: '123456' // Convenient for testing
  });
});

app.post('/auth/verify-otp', (req, res) => {
  const { phone, otp, role } = req.body;
  if (!phone) return res.status(400).json({ error: 'Phone number required' });
  
  // Accept standard 123456 or any 6-digit OTP for testing
  let user = db.users.find(u => u.phone === phone);
  if (!user) {
    user = {
      id: `user_${Date.now()}`,
      phone,
      name: role === 'contractor' ? 'Contractor Admin' : 'Site Supervisor',
      role: role || 'supervisor',
      language: 'hinglish'
    };
    db.users.push(user);
    if (user.role === 'supervisor') {
      db.site_supervisors.push({ site_id: 'site_1', supervisor_id: user.id });
    }
  }
  return res.json({
    success: true,
    token: `token_${user.id}_${Date.now()}`,
    user
  });
});

// ----------------------------------------------------
// 2. SITES CRUD & STATS
// ----------------------------------------------------
app.get('/sites', (req, res) => {
  const { supervisor_id, contractor_id } = req.query;
  let result = db.sites;

  if (supervisor_id) {
    const assignedIds = db.site_supervisors
      .filter(s => s.supervisor_id === supervisor_id)
      .map(s => s.site_id);
    result = db.sites.filter(s => assignedIds.includes(s.id));
  } else if (contractor_id) {
    result = db.sites.filter(s => s.contractor_id === contractor_id);
  }

  // Enrich with health, today's spend, workers, progress
  const today = new Date().toISOString().split('T')[0];
  const enriched = result.map(s => {
    const latestProg = db.progress
      .filter(p => p.site_id === s.id)
      .sort((a, b) => (b.percentage || 0) - (a.percentage || 0))[0];
    const totalWorkers = db.labour
      .filter(l => l.site_id === s.id && l.date === today)
      .reduce((sum, l) => sum + (l.count || 0), 0);
    const todaySpend = getTodaySpend(s.id);
    const health = getSiteHealth(s.id);

    return {
      ...s,
      health,
      progress_percentage: latestProg ? latestProg.percentage : 25,
      today_spend: todaySpend,
      today_workers: totalWorkers,
      unresolved_alerts: db.alerts.filter(a => a.site_id === s.id && !a.is_read).length
    };
  });

  return res.json(enriched);
});

app.post('/sites', (req, res) => {
  const { name, type, address, latitude, longitude, geofence_radius, budget, start_date, target_date, contractor_id } = req.body;
  if (!name || !address) return res.status(400).json({ error: 'Name and address required' });

  const newSite = {
    id: `site_${Date.now()}`,
    contractor_id: contractor_id || 'user_contractor_1',
    name,
    type: type || 'residential',
    address,
    latitude: Number(latitude) || 28.4595,
    longitude: Number(longitude) || 77.0266,
    geofence_radius: Number(geofence_radius) || 150,
    budget: Number(budget) || 1000000,
    start_date: start_date || new Date().toISOString().split('T')[0],
    target_date: target_date || '2026-12-31',
    status: 'active'
  };
  db.sites.push(newSite);
  return res.status(201).json(newSite);
});

app.get('/sites/:id', (req, res) => {
  const site = db.sites.find(s => s.id === req.params.id);
  if (!site) return res.status(400).json({ error: 'Site not found' });
  const health = getSiteHealth(site.id);
  const todaySpend = getTodaySpend(site.id);
  const latestProg = db.progress
    .filter(p => p.site_id === site.id)
    .sort((a, b) => (b.percentage || 0) - (a.percentage || 0))[0];

  return res.json({
    ...site,
    health,
    today_spend: todaySpend,
    progress_percentage: latestProg ? latestProg.percentage : 30
  });
});

app.put('/sites/:id', (req, res) => {
  const idx = db.sites.findIndex(s => s.id === req.params.id);
  if (idx === -1) return res.status(404).json({ error: 'Site not found' });
  db.sites[idx] = { ...db.sites[idx], ...req.body };
  return res.json(db.sites[idx]);
});

app.delete('/sites/:id', (req, res) => {
  const idx = db.sites.findIndex(s => s.id === req.params.id);
  if (idx === -1) return res.status(404).json({ error: 'Site not found' });
  db.sites.splice(idx, 1);
  return res.json({ success: true, message: 'Site deleted' });
});

// ----------------------------------------------------
// 3. LABOUR ATTENDANCE
// ----------------------------------------------------
app.get('/sites/:id/labour', (req, res) => {
  const list = db.labour.filter(l => l.site_id === req.params.id);
  return res.json(list);
});

app.post('/sites/:id/labour', (req, res) => {
  const { trade, count, wage_rate, supervisor_id, date } = req.body;
  const record = {
    id: `lab_${Date.now()}`,
    site_id: req.params.id,
    date: date || new Date().toISOString().split('T')[0],
    trade: trade || 'helper',
    count: Number(count) || 1,
    wage_rate: Number(wage_rate) || (trade === 'mistri' ? 900 : 550),
    supervisor_id: supervisor_id || 'user_supervisor_1',
    synced: true,
    created_at: new Date().toISOString()
  };
  db.labour.push(record);
  return res.status(201).json(record);
});

// ----------------------------------------------------
// 4. MATERIALS LEDGER
// ----------------------------------------------------
app.get('/sites/:id/materials', (req, res) => {
  const list = db.materials.filter(m => m.site_id === req.params.id);
  return res.json(list);
});

app.post('/sites/:id/materials', (req, res) => {
  const { item, quantity, unit, action, cost, supplier, supervisor_id } = req.body;
  const record = {
    id: `mat_${Date.now()}`,
    site_id: req.params.id,
    date: new Date().toISOString().split('T')[0],
    item: item || 'cement',
    quantity: Number(quantity) || 1,
    unit: unit || 'bag',
    action: action || 'received',
    cost: Number(cost) || (item === 'cement' ? Number(quantity) * 380 : 0),
    supplier: supplier || 'Local Depot',
    supervisor_id: supervisor_id || 'user_supervisor_1',
    synced: true,
    created_at: new Date().toISOString()
  };
  db.materials.push(record);

  // Trigger alert if high material expense
  if (record.cost > 25000) {
    db.alerts.push({
      id: `alt_${Date.now()}`,
      site_id: req.params.id,
      type: 'budget',
      message: `High material purchase: ₹${record.cost} for ${record.quantity} ${record.unit} ${record.item}`,
      severity: 'medium',
      is_read: false
    });
  }

  return res.status(201).json(record);
});

// ----------------------------------------------------
// 5. EXPENSES
// ----------------------------------------------------
app.get('/sites/:id/expenses', (req, res) => {
  const list = db.expenses.filter(e => e.site_id === req.params.id);
  return res.json(list);
});

app.post('/sites/:id/expenses', (req, res) => {
  const { category, payee, amount, description, supervisor_id } = req.body;
  const record = {
    id: `exp_${Date.now()}`,
    site_id: req.params.id,
    date: new Date().toISOString().split('T')[0],
    category: category || 'misc',
    payee: payee || 'Payee',
    amount: Number(amount) || 0,
    description: description || '',
    supervisor_id: supervisor_id || 'user_supervisor_1',
    synced: true,
    created_at: new Date().toISOString()
  };
  db.expenses.push(record);
  return res.status(201).json(record);
});

// ----------------------------------------------------
// 6. PROGRESS UPDATES
// ----------------------------------------------------
app.get('/sites/:id/progress', (req, res) => {
  const list = db.progress.filter(p => p.site_id === req.params.id);
  return res.json(list);
});

app.post('/sites/:id/progress', (req, res) => {
  const { milestone, description, photo_url, percentage, supervisor_id } = req.body;
  const record = {
    id: `prog_${Date.now()}`,
    site_id: req.params.id,
    date: new Date().toISOString().split('T')[0],
    milestone: milestone || 'slab',
    description: description || 'Progress logged',
    photo_url: photo_url || 'https://images.unsplash.com/photo-1541888946425-d0fbb186c5f7?auto=format&fit=crop&w=600&q=80',
    percentage: Number(percentage) || 50,
    supervisor_id: supervisor_id || 'user_supervisor_1',
    synced: true,
    created_at: new Date().toISOString()
  };
  db.progress.push(record);
  return res.status(201).json(record);
});

// ----------------------------------------------------
// 7. SUBCONTRACTORS & TASKS
// ----------------------------------------------------
app.get('/sites/:id/subcontractors', (req, res) => {
  const subs = db.subcontractors.filter(s => s.site_id === req.params.id);
  const tasks = db.subcontractor_tasks.filter(t => t.site_id === req.params.id);
  return res.json({ subcontractors: subs, tasks: tasks });
});

app.post('/sites/:id/subcontractors', (req, res) => {
  const { name, trade, phone, contract_amount } = req.body;
  const newSub = {
    id: `sub_${Date.now()}`,
    name,
    trade: trade || 'Contractor',
    phone: phone || '+919999999999',
    site_id: req.params.id,
    contract_amount: Number(contract_amount) || 100000,
    paid_amount: 0,
    created_at: new Date().toISOString()
  };
  db.subcontractors.push(newSub);
  return res.status(201).json(newSub);
});

app.post('/sites/:id/subcontractor-tasks', (req, res) => {
  const { subcontractor_id, task_description, status, supervisor_id } = req.body;
  const task = {
    id: `task_${Date.now()}`,
    subcontractor_id: subcontractor_id || (db.subcontractors[0] ? db.subcontractors[0].id : 'sub_1'),
    site_id: req.params.id,
    date: new Date().toISOString().split('T')[0],
    task_description: task_description || 'Task update',
    status: status || 'in_progress',
    supervisor_id: supervisor_id || 'user_supervisor_1',
    synced: true,
    created_at: new Date().toISOString()
  };
  db.subcontractor_tasks.push(task);
  return res.status(201).json(task);
});

// ----------------------------------------------------
// 8. DRAWINGS
// ----------------------------------------------------
app.get('/sites/:id/drawings', (req, res) => {
  const list = db.drawings.filter(d => d.site_id === req.params.id);
  return res.json(list);
});

app.post('/sites/:id/drawings', (req, res) => {
  const { name, version, file_url, uploaded_by } = req.body;
  const drawing = {
    id: `drw_${Date.now()}`,
    site_id: req.params.id,
    name: name || 'Site Architecture Plan',
    version: version || `v${db.drawings.filter(d => d.site_id === req.params.id).length + 1}`,
    file_url: file_url || 'https://images.unsplash.com/photo-1503387762-592deb58ef4e?auto=format&fit=crop&w=800&q=80',
    uploaded_by: uploaded_by || 'user_contractor_1',
    uploaded_at: new Date().toISOString()
  };
  db.drawings.push(drawing);
  return res.status(201).json(drawing);
});

// ----------------------------------------------------
// 9. CUSTOMER REQUIREMENTS
// ----------------------------------------------------
app.get('/sites/:id/requirements', (req, res) => {
  const list = db.requirements.filter(r => r.site_id === req.params.id);
  return res.json(list);
});

app.post('/sites/:id/requirements', (req, res) => {
  const { requirement, budget, deadline, client_id } = req.body;
  const reqItem = {
    id: `req_${Date.now()}`,
    site_id: req.params.id,
    client_id: client_id || 'user_client_1',
    requirement: requirement || 'Requirement update',
    budget: Number(budget) || 0,
    deadline: deadline || '2026-11-30',
    status: 'pending',
    created_at: new Date().toISOString()
  };
  db.requirements.push(reqItem);
  return res.status(201).json(reqItem);
});

// ----------------------------------------------------
// 10. PAYMENTS
// ----------------------------------------------------
app.get('/sites/:id/payments', (req, res) => {
  const list = db.payments.filter(p => p.site_id === req.params.id);
  return res.json(list);
});

app.post('/sites/:id/payments', (req, res) => {
  const { type, party, amount, date, description, supervisor_id } = req.body;
  const payment = {
    id: `pay_${Date.now()}`,
    site_id: req.params.id,
    type: type || 'received',
    party: party || 'Party',
    amount: Number(amount) || 0,
    date: date || new Date().toISOString().split('T')[0],
    description: description || '',
    supervisor_id: supervisor_id || 'user_supervisor_1',
    synced: true,
    created_at: new Date().toISOString()
  };
  db.payments.push(payment);
  return res.status(201).json(payment);
});

// ----------------------------------------------------
// 11. ALERTS
// ----------------------------------------------------
app.get('/sites/:id/alerts', (req, res) => {
  const list = db.alerts.filter(a => a.site_id === req.params.id);
  return res.json(list);
});

// ----------------------------------------------------
// 12. CHAT MESSAGES
// ----------------------------------------------------
app.get('/sites/:id/chat', (req, res) => {
  const msgs = db.chat_messages.filter(m => m.site_id === req.params.id);
  return res.json(msgs);
});

app.post('/sites/:id/chat', (req, res) => {
  const { sender_id, message_type, content, media_url } = req.body;
  const msg = {
    id: `msg_${Date.now()}`,
    site_id: req.params.id,
    sender_id: sender_id || 'user_supervisor_1',
    message_type: message_type || 'text',
    content: content || '',
    media_url: media_url || null,
    ai_processed: false,
    synced: true,
    created_at: new Date().toISOString()
  };
  db.chat_messages.push(msg);
  return res.status(201).json(msg);
});

// ----------------------------------------------------
// 13. OFFLINE SYNC BATCH ENDPOINT (Critical)
// ----------------------------------------------------
app.post('/sync/batch', (req, res) => {
  const { actions } = req.body;
  if (!actions || !Array.isArray(actions)) {
    return res.status(400).json({ error: 'Array of actions expected' });
  }

  const processed = [];
  const errors = [];

  for (const item of actions) {
    try {
      const { action_type, payload } = item;
      const siteId = payload.site_id || payload.siteId || 'site_1';

      if (action_type === 'labour') {
        const record = {
          id: payload.id || `lab_${Date.now()}`,
          site_id: siteId,
          date: payload.date || new Date().toISOString().split('T')[0],
          trade: payload.trade || 'helper',
          count: Number(payload.count) || 1,
          wage_rate: Number(payload.wage_rate) || 600,
          supervisor_id: payload.supervisor_id || 'user_supervisor_1',
          synced: true
        };
        db.labour.push(record);
      } else if (action_type === 'material') {
        const record = {
          id: payload.id || `mat_${Date.now()}`,
          site_id: siteId,
          date: payload.date || new Date().toISOString().split('T')[0],
          item: payload.item || 'cement',
          quantity: Number(payload.quantity) || 1,
          unit: payload.unit || 'bag',
          action: payload.action || 'received',
          cost: Number(payload.cost) || 0,
          supplier: payload.supplier || 'Local Supplier',
          supervisor_id: payload.supervisor_id || 'user_supervisor_1',
          synced: true
        };
        db.materials.push(record);
      } else if (action_type === 'expense') {
        const record = {
          id: payload.id || `exp_${Date.now()}`,
          site_id: siteId,
          date: payload.date || new Date().toISOString().split('T')[0],
          category: payload.category || 'misc',
          payee: payload.payee || 'Expense',
          amount: Number(payload.amount) || 0,
          description: payload.description || '',
          supervisor_id: payload.supervisor_id || 'user_supervisor_1',
          synced: true
        };
        db.expenses.push(record);
      } else if (action_type === 'progress') {
        const record = {
          id: payload.id || `prog_${Date.now()}`,
          site_id: siteId,
          date: payload.date || new Date().toISOString().split('T')[0],
          milestone: payload.milestone || 'slab',
          description: payload.description || '',
          percentage: Number(payload.percentage) || 50,
          photo_url: payload.photo_url || null,
          supervisor_id: payload.supervisor_id || 'user_supervisor_1',
          synced: true
        };
        db.progress.push(record);
      } else if (action_type === 'payment') {
        const record = {
          id: payload.id || `pay_${Date.now()}`,
          site_id: siteId,
          type: payload.direction || payload.type || 'received',
          party: payload.party || 'Party',
          amount: Number(payload.amount) || 0,
          date: payload.date || new Date().toISOString().split('T')[0],
          description: payload.description || '',
          supervisor_id: payload.supervisor_id || 'user_supervisor_1',
          synced: true
        };
        db.payments.push(record);
      }

      processed.push({ queue_id: item.id || item.queue_id, status: 'synced' });
    } catch (err) {
      errors.push({ queue_id: item.id, error: err.message });
    }
  }

  console.log(`[SYNC] Processed ${processed.length} actions in batch sync.`);
  return res.json({
    success: true,
    processed_count: processed.length,
    processed,
    errors
  });
});

// ----------------------------------------------------
// 14. REPORTS (Daily, Weekly, Monthly)
// ----------------------------------------------------
function generateReportData(siteId, period) {
  const site = db.sites.find(s => s.id === siteId) || db.sites[0];
  const labours = db.labour.filter(l => l.site_id === site.id);
  const materials = db.materials.filter(m => m.site_id === site.id);
  const expenses = db.expenses.filter(e => e.site_id === site.id);
  const progressList = db.progress.filter(p => p.site_id === site.id);

  const totalLabourCost = labours.reduce((acc, l) => acc + (l.count * (l.wage_rate || 600)), 0);
  const totalLabourDays = labours.reduce((acc, l) => acc + l.count, 0);
  const totalMaterialCost = materials.reduce((acc, m) => acc + (Number(m.cost) || 0), 0);
  const totalExpenseCost = expenses.reduce((acc, e) => acc + (Number(e.amount) || 0), 0);
  const totalSpend = totalLabourCost + totalMaterialCost + totalExpenseCost;

  return {
    site_id: site.id,
    site_name: site.name,
    period,
    generated_at: new Date().toISOString(),
    total_spend: totalSpend,
    labour_cost: totalLabourCost,
    labour_days: totalLabourDays,
    materials_cost: totalMaterialCost,
    other_expenses: totalExpenseCost,
    labour_entries: labours.slice(-5),
    material_entries: materials.slice(-5),
    expense_entries: expenses.slice(-5),
    latest_progress: progressList.slice(-3)
  };
}

app.get('/reports/daily/:siteId', (req, res) => {
  res.json(generateReportData(req.params.siteId, 'Daily'));
});

app.get('/reports/weekly/:siteId', (req, res) => {
  res.json(generateReportData(req.params.siteId, 'Weekly'));
});

app.get('/reports/monthly/:siteId', (req, res) => {
  res.json(generateReportData(req.params.siteId, 'Monthly'));
});

// ----------------------------------------------------
// 15. DAILY 8 PM DIGEST PUSH SIMULATION
// ----------------------------------------------------
app.get('/digest/daily', (req, res) => {
  const today = new Date().toISOString().split('T')[0];
  const summary = db.sites.map(s => ({
    site_name: s.name,
    workers: db.labour.filter(l => l.site_id === s.id && l.date === today).reduce((sum, l) => sum + l.count, 0),
    today_spend: getTodaySpend(s.id),
    health: getSiteHealth(s.id)
  }));

  const notification = {
    title: 'Daily 8 PM Site Digest',
    body: `Reports ready for ${db.sites.length} sites. Total today spend: ₹${summary.reduce((s, x) => s + x.today_spend, 0)}`,
    sites: summary,
    timestamp: new Date().toISOString()
  };

  return res.json(notification);
});

// ----------------------------------------------------
// 16. AI LABOUR ATTENDANCE (GPS & GEOFENCING)
// ----------------------------------------------------
app.get('/api/sites/:siteId/workers', (req, res) => {
  const { siteId } = req.params;
  const siteWorkers = db.workers.filter(w => w.assigned_site_id === siteId);
  return res.json(siteWorkers.length > 0 ? siteWorkers : db.workers);
});

app.post('/api/sites/:siteId/workers/attendance', (req, res) => {
  const { siteId } = req.params;
  const record = {
    id: `att_${Date.now()}`,
    site_id: siteId,
    ...req.body,
    created_at: new Date().toISOString()
  };
  db.worker_attendance.push(record);
  return res.status(201).json(record);
});

// ----------------------------------------------------
// 17. WATER TANKER & MATERIAL RECONCILIATION ANOMALIES
// ----------------------------------------------------
app.get('/api/sites/:siteId/tankers', (req, res) => {
  const { siteId } = req.params;
  const tankers = db.tankers.filter(t => t.site_id === siteId);
  return res.json(tankers);
});

app.post('/api/sites/:siteId/tankers', (req, res) => {
  const { siteId } = req.params;
  const { supplier_name, vehicle_number, expected_litres, confirmed_litres, driver_gps_deviated } = req.body;
  const discrepancy = (expected_litres || 10000) - (confirmed_litres || 7500);

  const tanker = {
    id: `tanker_${Date.now()}`,
    site_id: siteId,
    supplier_name: supplier_name || 'Om Sai Water Suppliers',
    vehicle_number: vehicle_number || 'MH-14-BW-4521',
    expected_litres: expected_litres || 10000,
    confirmed_litres: confirmed_litres || 7500,
    discrepancy_litres: discrepancy > 0 ? discrepancy : 0,
    driver_gps_deviated: !!driver_gps_deviated,
    status: discrepancy > 50 ? 'Potential Discrepancy' : 'Verified',
    created_at: new Date().toISOString()
  };
  db.tankers.push(tanker);

  if (discrepancy > 50) {
    db.discrepancies.push({
      id: `disc_${Date.now()}`,
      site_id: siteId,
      item: 'water_tanker',
      title: 'Water Delivery Discrepancy Detected',
      description: `Expected quantity: ${tanker.expected_litres}L. Confirmed: ${tanker.confirmed_litres}L. Difference: ${tanker.discrepancy_litres}L. Possible material loss. Please verify delivery record.`,
      severity: 'high',
      status: 'Requires Verification',
      created_at: new Date().toISOString()
    });
  }

  return res.status(201).json(tanker);
});

app.get('/api/sites/:siteId/discrepancies', (req, res) => {
  const { siteId } = req.params;
  const list = db.discrepancies.filter(d => d.site_id === siteId);
  return res.json(list);
});

// ----------------------------------------------------
// 18. WORK DONE TODAY (Visual Progress Log & Analysis)
// ----------------------------------------------------
app.get('/api/sites/:siteId/work-done-today', (req, res) => {
  const { siteId } = req.params;
  const list = db.work_done_today.filter(w => w.site_id === siteId);
  return res.json(list);
});

app.post('/api/sites/:siteId/work-done-today', (req, res) => {
  const { siteId } = req.params;
  const item = {
    id: req.body.id || `wdt_${Date.now()}`,
    site_id: siteId,
    date: req.body.date || new Date().toISOString().split('T')[0],
    time: req.body.time || '04:30 PM',
    image_url: req.body.image_url || 'https://images.unsplash.com/photo-1541888946425-d0fbb186c5f7?auto=format&fit=crop&w=600&q=80',
    activity: req.body.activity || 'Site Construction Work',
    completion_percent: req.body.completion_percent || 40,
    visible_materials: req.body.visible_materials || ['Cement', 'Steel'],
    quality_score: req.body.quality_score || 'Good (88%)',
    simple_summary: req.body.simple_summary || 'Work recorded on site.',
    supervisor_notes: req.body.supervisor_notes || '',
    verified: req.body.verified !== undefined ? req.body.verified : true,
    created_at: new Date().toISOString()
  };
  db.work_done_today.unshift(item);
  return res.status(201).json(item);
});

// ----------------------------------------------------
// 19. TENDER & CONTRACT PASSING PROCEDURES
// ----------------------------------------------------
app.get('/api/tender-procedures', (req, res) => {
  const budget = Number(req.query.budget) || 6500000;
  return res.json({
    tender_title: 'Standard Indian Construction Tender Procedure (CPWD / PWD / Private)',
    estimated_cost: budget,
    emd_amount: budget * 0.02,
    security_deposit_pbg: budget * 0.05,
    phases: [
      {
        step: 1,
        title: 'Tender Scrutiny & BOQ Rate Analysis',
        phase: 'Pre-Bidding',
        tips_to_pass: 'Ensure past work completion certificates match the exact BOQ nature.'
      },
      {
        step: 2,
        title: 'Bid Submission & EMD Clearance',
        phase: 'Bidding',
        tips_to_pass: 'Scanned credential documents must be clean 200 DPI PDFs. Check Cover 1 thoroughly.'
      },
      {
        step: 3,
        title: 'Tender Award & Contract Agreement (LoA)',
        phase: 'Award',
        tips_to_pass: 'Furnish PBG within 15 days of LoA receipt from a Nationalized Bank.'
      },
      {
        step: 4,
        title: 'Site Handover & Mobilization',
        phase: 'Mobilization',
        tips_to_pass: 'Record Hindrance Register from Day 1 to claim non-penalty extensions.'
      },
      {
        step: 5,
        title: 'Work Execution, Measurement Book (MB) & RA Billing',
        phase: 'Execution & Billing',
        tips_to_pass: 'Submit digitized RA Bills supported by concrete cube compressive test reports.'
      },
      {
        step: 6,
        title: 'Completion, Final Bill & Defect Liability Period (DLP)',
        phase: 'Handover & Retention',
        tips_to_pass: 'Perform joint inspection 15 days prior to final billing to resolve minor defects.'
      }
    ]
  });
});

// Start Server
app.listen(PORT, () => {
  console.log(`===============================================`);
  console.log(`🚀 Site Manager Node.js API running on port ${PORT}`);
  console.log(`📡 AI Service URL: ${AI_SERVICE_URL}`);
  console.log(`===============================================`);
});
