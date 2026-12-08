import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

class LocalDbService {
  static final LocalDbService instance = LocalDbService._init();
  static Database? _database;

  LocalDbService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('sitemanager_local.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    String path;
    if (kIsWeb) {
      path = filePath;
    } else {
      try {
        if (Platform.isAndroid || Platform.isIOS) {
          final dbDir = await getDatabasesPath();
          path = join(dbDir, filePath);
        } else {
          final documentsDirectory = await getApplicationDocumentsDirectory();
          path = join(documentsDirectory.path, filePath);
        }
      } catch (_) {
        path = inMemoryDatabasePath;
      }
    }

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onOpen: (db) async {
        await _ensureTablesAndSeed(db);
      },
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS session (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        phone TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        role TEXT NOT NULL,
        language TEXT DEFAULT 'hinglish',
        created_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE sites (
        id TEXT PRIMARY KEY,
        contractor_id TEXT NOT NULL,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        address TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        geofence_radius INTEGER DEFAULT 150,
        budget REAL NOT NULL,
        start_date TEXT NOT NULL,
        target_date TEXT NOT NULL,
        status TEXT DEFAULT 'active',
        progress_percentage INTEGER DEFAULT 0,
        today_spend REAL DEFAULT 0.0,
        today_workers INTEGER DEFAULT 0,
        health TEXT DEFAULT 'green'
      )
    ''');

    await db.execute('''
      CREATE TABLE site_supervisors (
        site_id TEXT NOT NULL,
        supervisor_id TEXT NOT NULL,
        assigned_at TEXT,
        PRIMARY KEY (site_id, supervisor_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE labour_attendance (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        date TEXT NOT NULL,
        trade TEXT NOT NULL,
        count INTEGER NOT NULL,
        wage_rate REAL DEFAULT 600.0,
        supervisor_id TEXT,
        synced INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE materials (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        date TEXT NOT NULL,
        item TEXT NOT NULL,
        quantity REAL NOT NULL,
        unit TEXT NOT NULL,
        action TEXT NOT NULL,
        cost REAL DEFAULT 0.0,
        supplier TEXT,
        supervisor_id TEXT,
        synced INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE expenses (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        date TEXT NOT NULL,
        category TEXT NOT NULL,
        payee TEXT NOT NULL,
        amount REAL NOT NULL,
        description TEXT,
        supervisor_id TEXT,
        synced INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE subcontractors (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        trade TEXT NOT NULL,
        phone TEXT NOT NULL,
        site_id TEXT NOT NULL,
        contract_amount REAL NOT NULL,
        paid_amount REAL DEFAULT 0.0
      )
    ''');

    await db.execute('''
      CREATE TABLE subcontractor_tasks (
        id TEXT PRIMARY KEY,
        subcontractor_id TEXT NOT NULL,
        site_id TEXT NOT NULL,
        date TEXT NOT NULL,
        task_description TEXT NOT NULL,
        status TEXT DEFAULT 'in_progress',
        supervisor_id TEXT,
        synced INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE progress_updates (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        date TEXT NOT NULL,
        milestone TEXT NOT NULL,
        description TEXT NOT NULL,
        photo_url TEXT,
        percentage INTEGER NOT NULL,
        supervisor_id TEXT,
        synced INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE drawings (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        name TEXT NOT NULL,
        version TEXT NOT NULL,
        file_url TEXT NOT NULL,
        uploaded_by TEXT,
        uploaded_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE customer_requirements (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        client_id TEXT,
        requirement TEXT NOT NULL,
        budget REAL DEFAULT 0.0,
        deadline TEXT,
        status TEXT DEFAULT 'pending'
      )
    ''');

    await db.execute('''
      CREATE TABLE payments (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        type TEXT NOT NULL,
        party TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        description TEXT,
        supervisor_id TEXT,
        synced INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE alerts (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        type TEXT NOT NULL,
        message TEXT NOT NULL,
        severity TEXT DEFAULT 'medium',
        is_read INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE chat_messages (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        sender_id TEXT NOT NULL,
        message_type TEXT NOT NULL,
        content TEXT NOT NULL,
        media_url TEXT,
        ai_processed INTEGER DEFAULT 0,
        synced INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_queue (
        id TEXT PRIMARY KEY,
        action_type TEXT NOT NULL,
        payload TEXT NOT NULL,
        synced INTEGER DEFAULT 0,
        retry_count INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');

    await _seedInitialData(db);
  }

  Future<void> _seedInitialData(Database db) async {
    final now = DateTime.now().toIso8601String().split('T')[0];

    // Users
    await db.insert('users', {
      'id': 'user_contractor_1',
      'phone': '+919876543210',
      'name': 'Vikram Malhotra',
      'role': 'contractor',
      'language': 'hinglish',
      'created_at': now
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await db.insert('users', {
      'id': 'user_supervisor_1',
      'phone': '+919812345678',
      'name': 'Ramesh Kumar',
      'role': 'supervisor',
      'language': 'hinglish',
      'created_at': now
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await db.insert('users', {
      'id': 'user_supervisor_2',
      'phone': '+919823456789',
      'name': 'Suresh Patel',
      'role': 'supervisor',
      'language': 'hinglish',
      'created_at': now
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    // Sites
    await db.insert('sites', {
      'id': 'site_1',
      'contractor_id': 'user_contractor_1',
      'name': 'Green Villa (Site A)',
      'type': 'residential',
      'address': 'Plot 42, Sector 15, Gurugram, Haryana',
      'latitude': 28.4595,
      'longitude': 77.0266,
      'geofence_radius': 150,
      'budget': 4500000.0,
      'start_date': '2026-01-10',
      'target_date': '2026-12-20',
      'status': 'active'
    });
    await db.insert('sites', {
      'id': 'site_2',
      'contractor_id': 'user_contractor_1',
      'name': 'Galaxy Heights (Site B)',
      'type': 'commercial',
      'address': 'Survey 88, Whitefield, Bengaluru, Karnataka',
      'latitude': 12.9698,
      'longitude': 77.7499,
      'geofence_radius': 200,
      'budget': 12500000.0,
      'start_date': '2026-02-01',
      'target_date': '2027-06-30',
      'status': 'active'
    });
    await db.insert('sites', {
      'id': 'site_3',
      'contractor_id': 'user_contractor_1',
      'name': 'Sharma Residence',
      'type': 'renovation',
      'address': 'B-12, Model Town, Delhi',
      'latitude': 28.7041,
      'longitude': 77.1925,
      'geofence_radius': 150,
      'budget': 1800000.0,
      'start_date': '2026-03-01',
      'target_date': '2026-08-15',
      'status': 'active'
    });

    final threeDaysAgo = DateTime.now().subtract(const Duration(days: 3)).toIso8601String().split('T')[0];
    final twoWeeksAgo = DateTime.now().subtract(const Duration(days: 14)).toIso8601String().split('T')[0];

    // Supervisor assignment
    await db.insert('site_supervisors', {'site_id': 'site_1', 'supervisor_id': 'user_supervisor_1', 'assigned_at': now});
    await db.insert('site_supervisors', {'site_id': 'site_2', 'supervisor_id': 'user_supervisor_1', 'assigned_at': now});
    await db.insert('site_supervisors', {'site_id': 'site_3', 'supervisor_id': 'user_supervisor_2', 'assigned_at': now});

    // Labour (Today, This Week, This Month)
    await db.insert('labour_attendance', {
      'id': 'lab_1',
      'site_id': 'site_1',
      'date': now,
      'trade': 'mistri',
      'count': 6,
      'wage_rate': 900.0,
      'supervisor_id': 'user_supervisor_1',
      'synced': 1,
      'created_at': now
    });
    await db.insert('labour_attendance', {
      'id': 'lab_2',
      'site_id': 'site_1',
      'date': now,
      'trade': 'helper',
      'count': 4,
      'wage_rate': 550.0,
      'supervisor_id': 'user_supervisor_1',
      'synced': 1,
      'created_at': now
    });
    await db.insert('labour_attendance', {
      'id': 'lab_3',
      'site_id': 'site_1',
      'date': threeDaysAgo,
      'trade': 'mistri',
      'count': 6,
      'wage_rate': 900.0,
      'supervisor_id': 'user_supervisor_1',
      'synced': 1,
      'created_at': threeDaysAgo
    });
    await db.insert('labour_attendance', {
      'id': 'lab_4',
      'site_id': 'site_1',
      'date': threeDaysAgo,
      'trade': 'helper',
      'count': 8,
      'wage_rate': 550.0,
      'supervisor_id': 'user_supervisor_1',
      'synced': 1,
      'created_at': threeDaysAgo
    });
    await db.insert('labour_attendance', {
      'id': 'lab_5',
      'site_id': 'site_1',
      'date': twoWeeksAgo,
      'trade': 'mistri',
      'count': 8,
      'wage_rate': 900.0,
      'supervisor_id': 'user_supervisor_1',
      'synced': 1,
      'created_at': twoWeeksAgo
    });
    await db.insert('labour_attendance', {
      'id': 'lab_6',
      'site_id': 'site_1',
      'date': twoWeeksAgo,
      'trade': 'helper',
      'count': 12,
      'wage_rate': 550.0,
      'supervisor_id': 'user_supervisor_1',
      'synced': 1,
      'created_at': twoWeeksAgo
    });

    // Materials (Today, This Week, This Month)
    await db.insert('materials', {
      'id': 'mat_1',
      'site_id': 'site_1',
      'date': now,
      'item': 'cement',
      'quantity': 20.0,
      'unit': 'bag',
      'action': 'received',
      'cost': 7600.0,
      'supplier': 'UltraTech Depot',
      'supervisor_id': 'user_supervisor_1',
      'synced': 1,
      'created_at': now
    });
    await db.insert('materials', {
      'id': 'mat_2',
      'site_id': 'site_1',
      'date': threeDaysAgo,
      'item': 'sand',
      'quantity': 1.0,
      'unit': 'truck',
      'action': 'received',
      'cost': 14500.0,
      'supplier': 'Balaji Traders',
      'supervisor_id': 'user_supervisor_1',
      'synced': 1,
      'created_at': threeDaysAgo
    });
    await db.insert('materials', {
      'id': 'mat_3',
      'site_id': 'site_1',
      'date': threeDaysAgo,
      'item': 'bricks',
      'quantity': 2500.0,
      'unit': 'piece',
      'action': 'received',
      'cost': 22500.0,
      'supplier': 'Jai Hind Brick Kiln',
      'supervisor_id': 'user_supervisor_1',
      'synced': 1,
      'created_at': threeDaysAgo
    });
    await db.insert('materials', {
      'id': 'mat_4',
      'site_id': 'site_1',
      'date': twoWeeksAgo,
      'item': 'steel',
      'quantity': 2500.0,
      'unit': 'kg',
      'action': 'received',
      'cost': 155000.0,
      'supplier': 'Tata Tiscon Dealer',
      'supervisor_id': 'user_supervisor_1',
      'synced': 1,
      'created_at': twoWeeksAgo
    });

    // Expenses (Today, This Week, This Month)
    await db.insert('expenses', {
      'id': 'exp_1',
      'site_id': 'site_1',
      'date': now,
      'category': 'site',
      'payee': 'Raju (Chai & Snacks)',
      'amount': 800.0,
      'description': 'Worker refreshments',
      'supervisor_id': 'user_supervisor_1',
      'synced': 1,
      'created_at': now
    });
    await db.insert('expenses', {
      'id': 'exp_2',
      'site_id': 'site_1',
      'date': threeDaysAgo,
      'category': 'utilities',
      'payee': 'Water Tanker Supply',
      'amount': 1200.0,
      'description': 'Curing water tanker',
      'supervisor_id': 'user_supervisor_1',
      'synced': 1,
      'created_at': threeDaysAgo
    });
    await db.insert('expenses', {
      'id': 'exp_3',
      'site_id': 'site_1',
      'date': twoWeeksAgo,
      'category': 'machinery',
      'payee': 'JCB Excavator Rent',
      'amount': 18500.0,
      'description': 'Basement excavation and levelling',
      'supervisor_id': 'user_supervisor_1',
      'synced': 1,
      'created_at': twoWeeksAgo
    });

    // Subcontractors
    await db.insert('subcontractors', {
      'id': 'sub_1',
      'name': 'Sunil Plumber',
      'trade': 'Plumbing & Sanitary',
      'phone': '+919711223344',
      'site_id': 'site_1',
      'contract_amount': 120000.0,
      'paid_amount': 45000.0
    });
    await db.insert('subcontractors', {
      'id': 'sub_2',
      'name': 'Manoj Electricals',
      'trade': 'Electrical Wiring',
      'phone': '+919722334455',
      'site_id': 'site_1',
      'contract_amount': 150000.0,
      'paid_amount': 60000.0
    });

    // Drawings
    await db.insert('drawings', {
      'id': 'drw_1',
      'site_id': 'site_1',
      'name': 'Column Layout & Foundation',
      'version': 'v2',
      'file_url': 'https://images.unsplash.com/photo-1503387762-592deb58ef4e?auto=format&fit=crop&w=800&q=80',
      'uploaded_by': 'user_contractor_1',
      'uploaded_at': now
    });

    // Progress
    await db.insert('progress_updates', {
      'id': 'prog_1',
      'site_id': 'site_1',
      'date': now,
      'milestone': 'column',
      'description': 'Ground floor column casting 80% done',
      'photo_url': 'https://images.unsplash.com/photo-1541888946425-d0fbb186c5f7?auto=format&fit=crop&w=600&q=80',
      'percentage': 42,
      'supervisor_id': 'user_supervisor_1',
      'synced': 1
    });

    // Payments
    await db.insert('payments', {
      'id': 'pay_1',
      'site_id': 'site_1',
      'type': 'received',
      'party': 'Sharma ji (Client)',
      'amount': 50000.0,
      'date': now,
      'description': 'Slab completion advance',
      'supervisor_id': 'user_supervisor_1',
      'synced': 1
    });
    await db.insert('payments', {
      'id': 'pay_2',
      'site_id': 'site_1',
      'type': 'received',
      'party': 'Sharma ji (Client)',
      'amount': 100000.0,
      'date': twoWeeksAgo,
      'description': 'Plinth level completion payment',
      'supervisor_id': 'user_supervisor_1',
      'synced': 1
    });

    // Alerts
    await db.insert('alerts', {
      'id': 'alt_1',
      'site_id': 'site_1',
      'type': 'budget',
      'message': 'Material spend crossed 45% of allocated phase budget',
      'severity': 'medium',
      'is_read': 0,
      'created_at': now
    });

    // Chat messages
    await db.insert('chat_messages', {
      'id': 'msg_1',
      'site_id': 'site_1',
      'sender_id': 'user_supervisor_1',
      'message_type': 'audio',
      'content': 'Aaj 6 mistri, 4 helper aaye. 20 bag cement aaya aur Raju ko 800 diya.',
      'ai_processed': 1,
      'synced': 1,
      'created_at': DateTime.now().subtract(const Duration(minutes: 5)).toIso8601String()
    });
    await db.insert('chat_messages', {
      'id': 'msg_2',
      'site_id': 'site_1',
      'sender_id': 'user_contractor_1',
      'message_type': 'system',
      'content': '✅ Logged for Green Villa (Site A):\n• 6 Mistri attendance\n• 4 Helper attendance\n• 20 bags cement received\n• ₹800 paid to Raju\n\nAnything else?',
      'ai_processed': 1,
      'synced': 1,
      'created_at': DateTime.now().subtract(const Duration(minutes: 4)).toIso8601String()
    });
  }

  Future<void> _ensureTablesAndSeed(Database db) async {
    // 1. Stage Templates table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS stage_templates (
        id TEXT PRIMARY KEY,
        project_type TEXT NOT NULL,
        stage_name TEXT NOT NULL,
        stage_order INTEGER NOT NULL,
        default_weightage REAL NOT NULL,
        default_duration_days INTEGER NOT NULL
      )
    ''');

    // 2. Site Stages table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS site_stages (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        stage_name TEXT NOT NULL,
        stage_order INTEGER NOT NULL,
        weightage_percent REAL NOT NULL,
        planned_start_date TEXT NOT NULL,
        planned_end_date TEXT NOT NULL,
        actual_start_date TEXT,
        actual_end_date TEXT,
        completion_percent INTEGER DEFAULT 0,
        status TEXT DEFAULT 'not_started',
        assigned_to TEXT DEFAULT 'Vikram Malhotra',
        updated_at TEXT
      )
    ''');

    try {
      await db.execute("ALTER TABLE site_stages ADD COLUMN assigned_to TEXT DEFAULT 'Vikram Malhotra'");
    } catch (_) {}
    try {
      await db.execute("ALTER TABLE sites ADD COLUMN progress_percentage INTEGER DEFAULT 0");
    } catch (_) {}
    try {
      await db.execute("ALTER TABLE sites ADD COLUMN today_spend REAL DEFAULT 0.0");
    } catch (_) {}
    try {
      await db.execute("ALTER TABLE sites ADD COLUMN today_workers INTEGER DEFAULT 0");
    } catch (_) {}
    try {
      await db.execute("ALTER TABLE sites ADD COLUMN health TEXT DEFAULT 'green'");
    } catch (_) {}
    try {
      await db.execute("ALTER TABLE payments ADD COLUMN invoice_url TEXT");
    } catch (_) {}

    // 3. Progress Events table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS progress_events (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        stage_id TEXT NOT NULL,
        stage_name TEXT NOT NULL,
        percent_before INTEGER NOT NULL,
        percent_after INTEGER NOT NULL,
        source TEXT NOT NULL,
        evidence TEXT,
        photo_url TEXT,
        logged_by TEXT,
        created_at TEXT
      )
    ''');

    // 4. Delays table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS delays (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        stage_id TEXT NOT NULL,
        stage_name TEXT NOT NULL,
        reason TEXT NOT NULL,
        category TEXT NOT NULL,
        delay_days INTEGER DEFAULT 1,
        evidence_message TEXT,
        estimated_cost_impact REAL DEFAULT 0.0,
        status TEXT DEFAULT 'open',
        created_at TEXT
      )
    ''');

    // 5. Site Daily Snapshots table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS site_daily_snapshots (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        date TEXT NOT NULL,
        overall_progress REAL NOT NULL,
        active_workers INTEGER NOT NULL,
        day_spend REAL NOT NULL,
        delayed_stages_count INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');

    // 6. Site Tasks table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS site_tasks (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        title TEXT NOT NULL,
        date TEXT NOT NULL,
        time TEXT DEFAULT '09:00 AM',
        effort_hours REAL DEFAULT 8.0,
        assigned_trade TEXT DEFAULT 'helper',
        status TEXT DEFAULT 'pending',
        is_completed INTEGER DEFAULT 0,
        notes TEXT,
        created_at TEXT
      )
    ''');

    // 7. Worker Profiles table (No RFID / Biometrics - pure GPS/Geofence + Profile)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS worker_profiles (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT NOT NULL,
        assigned_site_id TEXT NOT NULL,
        assigned_task TEXT DEFAULT 'General Work',
        skill_category TEXT NOT NULL,
        wage_rate REAL DEFAULT 600.0,
        standard_working_hours REAL DEFAULT 8.0,
        has_smartphone INTEGER DEFAULT 1,
        photo_url TEXT
      )
    ''');

    // 8. Worker Attendance Records table (GPS Geofence + Group Photo Proof)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS worker_attendance_records (
        id TEXT PRIMARY KEY,
        worker_id TEXT NOT NULL,
        worker_name TEXT NOT NULL,
        site_id TEXT NOT NULL,
        date TEXT NOT NULL,
        check_in_time TEXT NOT NULL,
        check_out_time TEXT,
        break_duration_minutes INTEGER DEFAULT 60,
        net_working_hours REAL DEFAULT 8.0,
        overtime_hours REAL DEFAULT 0.0,
        status TEXT DEFAULT 'Present',
        verification_method TEXT DEFAULT 'gps_geofence',
        geofence_distance_metres REAL DEFAULT 25.0,
        photo_url TEXT,
        supervisor_notes TEXT,
        synced INTEGER DEFAULT 0
      )
    ''');

    // 9. Water Tanker Deliveries table (Theft / Loss Discrepancy Detection)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS water_tanker_deliveries (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        supplier_name TEXT NOT NULL,
        vehicle_number TEXT NOT NULL,
        expected_quantity_litres REAL NOT NULL,
        confirmed_quantity_litres REAL NOT NULL,
        discrepancy_litres REAL NOT NULL,
        delivery_time TEXT NOT NULL,
        route_deviation_detected INTEGER DEFAULT 0,
        status TEXT DEFAULT 'Potential Discrepancy',
        supervisor_notes TEXT,
        created_at TEXT
      )
    ''');

    // 10. Material Reconciliation Alerts table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS material_reconciliation_alerts (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        item TEXT NOT NULL,
        alert_type TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        severity TEXT DEFAULT 'high',
        status TEXT DEFAULT 'Requires Verification',
        created_at TEXT
      )
    ''');

    // 11. Work Done Today (Automatic Site Photo & Visual Log)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS work_done_today (
        id TEXT PRIMARY KEY,
        site_id TEXT NOT NULL,
        date TEXT NOT NULL,
        time TEXT NOT NULL,
        image_url TEXT NOT NULL,
        activity TEXT NOT NULL,
        completion_percent INTEGER DEFAULT 50,
        visible_materials TEXT,
        quality_score TEXT DEFAULT 'Good (88%)',
        simple_summary TEXT,
        supervisor_notes TEXT,
        verified INTEGER DEFAULT 1,
        created_at TEXT
      )
    ''');

    // Seed Stage Templates if empty
    final tplCheck = await db.rawQuery('SELECT COUNT(*) as cnt FROM stage_templates');
    final tplCount = tplCheck.isNotEmpty ? (tplCheck.first['cnt'] as int? ?? 0) : 0;
    if (tplCount == 0) {
      await _seedStageTemplates(db);
    }

    // Seed Site Stages if empty
    final stagesCheck = await db.rawQuery('SELECT COUNT(*) as cnt FROM site_stages');
    final stagesCount = stagesCheck.isNotEmpty ? (stagesCheck.first['cnt'] as int? ?? 0) : 0;
    if (stagesCount == 0) {
      await _seedDefaultSiteStages(db);
    }

    // Seed Site Tasks if empty
    final tasksCheck = await db.rawQuery('SELECT COUNT(*) as cnt FROM site_tasks');
    final tasksCount = tasksCheck.isNotEmpty ? (tasksCheck.first['cnt'] as int? ?? 0) : 0;
    if (tasksCount == 0) {
      await _seedDefaultTasks(db);
    }

    // Seed Worker Profiles & Attendance if empty
    final workerCheck = await db.rawQuery('SELECT COUNT(*) as cnt FROM worker_profiles');
    final workerCount = workerCheck.isNotEmpty ? (workerCheck.first['cnt'] as int? ?? 0) : 0;
    if (workerCount == 0) {
      await _seedWorkerProfilesAndAttendance(db);
    }

    // Seed Water Tanker & Discrepancies if empty
    final tankerCheck = await db.rawQuery('SELECT COUNT(*) as cnt FROM water_tanker_deliveries');
    final tankerCount = tankerCheck.isNotEmpty ? (tankerCheck.first['cnt'] as int? ?? 0) : 0;
    if (tankerCount == 0) {
      await _seedWaterTankerAndAlerts(db);
    }

    // Seed Work Done Today if empty
    final workCheck = await db.rawQuery('SELECT COUNT(*) as cnt FROM work_done_today');
    final workCount = workCheck.isNotEmpty ? (workCheck.first['cnt'] as int? ?? 0) : 0;
    if (workCount == 0) {
      await _seedWorkDoneToday(db);
    }
  }

  Future<void> _seedStageTemplates(Database db) async {
    final templates = [
      // Residential
      {'id': 'tpl_res_1', 'project_type': 'residential', 'stage_name': 'Foundation & Excavation', 'stage_order': 1, 'default_weightage': 12.0, 'default_duration_days': 18},
      {'id': 'tpl_res_2', 'project_type': 'residential', 'stage_name': 'RCC Columns & Plinth', 'stage_order': 2, 'default_weightage': 15.0, 'default_duration_days': 22},
      {'id': 'tpl_res_3', 'project_type': 'residential', 'stage_name': 'Slab Casting', 'stage_order': 3, 'default_weightage': 18.0, 'default_duration_days': 25},
      {'id': 'tpl_res_4', 'project_type': 'residential', 'stage_name': 'Brickwork & Masonry', 'stage_order': 4, 'default_weightage': 15.0, 'default_duration_days': 20},
      {'id': 'tpl_res_5', 'project_type': 'residential', 'stage_name': 'Plastering & Putty', 'stage_order': 5, 'default_weightage': 10.0, 'default_duration_days': 15},
      {'id': 'tpl_res_6', 'project_type': 'residential', 'stage_name': 'Flooring & Tiling', 'stage_order': 6, 'default_weightage': 10.0, 'default_duration_days': 14},
      {'id': 'tpl_res_7', 'project_type': 'residential', 'stage_name': 'Electrical & Plumbing', 'stage_order': 7, 'default_weightage': 10.0, 'default_duration_days': 16},
      {'id': 'tpl_res_8', 'project_type': 'residential', 'stage_name': 'Painting & Primer', 'stage_order': 8, 'default_weightage': 5.0, 'default_duration_days': 10},
      {'id': 'tpl_res_9', 'project_type': 'residential', 'stage_name': 'Finishing & Handover', 'stage_order': 9, 'default_weightage': 5.0, 'default_duration_days': 10},

      // Commercial
      {'id': 'tpl_com_1', 'project_type': 'commercial', 'stage_name': 'Deep Piling & Substructure', 'stage_order': 1, 'default_weightage': 15.0, 'default_duration_days': 35},
      {'id': 'tpl_com_2', 'project_type': 'commercial', 'stage_name': 'RCC Framework & Columns', 'stage_order': 2, 'default_weightage': 20.0, 'default_duration_days': 45},
      {'id': 'tpl_com_3', 'project_type': 'commercial', 'stage_name': 'Multi-floor Slabs', 'stage_order': 3, 'default_weightage': 20.0, 'default_duration_days': 50},
      {'id': 'tpl_com_4', 'project_type': 'commercial', 'stage_name': 'AAC Block Masonry', 'stage_order': 4, 'default_weightage': 10.0, 'default_duration_days': 25},
      {'id': 'tpl_com_5', 'project_type': 'commercial', 'stage_name': 'MEP & Firefighting Piping', 'stage_order': 5, 'default_weightage': 15.0, 'default_duration_days': 30},
      {'id': 'tpl_com_6', 'project_type': 'commercial', 'stage_name': 'Glass Glazing & Facade', 'stage_order': 6, 'default_weightage': 8.0, 'default_duration_days': 20},
      {'id': 'tpl_com_7', 'project_type': 'commercial', 'stage_name': 'Flooring & False Ceiling', 'stage_order': 7, 'default_weightage': 6.0, 'default_duration_days': 15},
      {'id': 'tpl_com_8', 'project_type': 'commercial', 'stage_name': 'Painting & Interior Fitouts', 'stage_order': 8, 'default_weightage': 3.0, 'default_duration_days': 12},
      {'id': 'tpl_com_9', 'project_type': 'commercial', 'stage_name': 'Commissioning & Handover', 'stage_order': 9, 'default_weightage': 3.0, 'default_duration_days': 15},

      // Renovation
      {'id': 'tpl_ren_1', 'project_type': 'renovation', 'stage_name': 'Demolition & Debris Clearance', 'stage_order': 1, 'default_weightage': 15.0, 'default_duration_days': 10},
      {'id': 'tpl_ren_2', 'project_type': 'renovation', 'stage_name': 'Structural Repair & Masonry', 'stage_order': 2, 'default_weightage': 15.0, 'default_duration_days': 12},
      {'id': 'tpl_ren_3', 'project_type': 'renovation', 'stage_name': 'Plumbing & Concealed Piping', 'stage_order': 3, 'default_weightage': 15.0, 'default_duration_days': 12},
      {'id': 'tpl_ren_4', 'project_type': 'renovation', 'stage_name': 'Electrical Rewiring', 'stage_order': 4, 'default_weightage': 15.0, 'default_duration_days': 12},
      {'id': 'tpl_ren_5', 'project_type': 'renovation', 'stage_name': 'Wall Plastering & Waterproofing', 'stage_order': 5, 'default_weightage': 10.0, 'default_duration_days': 10},
      {'id': 'tpl_ren_6', 'project_type': 'renovation', 'stage_name': 'Tile Replacement & Flooring', 'stage_order': 6, 'default_weightage': 15.0, 'default_duration_days': 14},
      {'id': 'tpl_ren_7', 'project_type': 'renovation', 'stage_name': 'Modular Carpentry & Doors', 'stage_order': 7, 'default_weightage': 8.0, 'default_duration_days': 10},
      {'id': 'tpl_ren_8', 'project_type': 'renovation', 'stage_name': 'Painting & Texture', 'stage_order': 8, 'default_weightage': 5.0, 'default_duration_days': 7},
      {'id': 'tpl_ren_9', 'project_type': 'renovation', 'stage_name': 'Deep Cleaning & Final Touchup', 'stage_order': 9, 'default_weightage': 2.0, 'default_duration_days': 4},
    ];

    for (final tpl in templates) {
      await db.insert('stage_templates', tpl, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> _seedDefaultSiteStages(Database db) async {
    final now = DateTime.now().toIso8601String().split('T')[0];

    // Seed for Site 1 (Green Villa - Residential)
    final site1Stages = [
      {'id': 'stg_1_1', 'site_id': 'site_1', 'stage_name': 'Foundation & Excavation', 'stage_order': 1, 'weightage_percent': 12.0, 'planned_start_date': '2026-01-10', 'planned_end_date': '2026-01-28', 'actual_start_date': '2026-01-10', 'actual_end_date': '2026-01-27', 'completion_percent': 100, 'status': 'completed', 'updated_at': now},
      {'id': 'stg_1_2', 'site_id': 'site_1', 'stage_name': 'RCC Columns & Plinth', 'stage_order': 2, 'weightage_percent': 15.0, 'planned_start_date': '2026-01-29', 'planned_end_date': '2026-02-20', 'actual_start_date': '2026-01-29', 'actual_end_date': '2026-02-18', 'completion_percent': 100, 'status': 'completed', 'updated_at': now},
      {'id': 'stg_1_3', 'site_id': 'site_1', 'stage_name': 'Slab Casting', 'stage_order': 3, 'weightage_percent': 18.0, 'planned_start_date': '2026-02-21', 'planned_end_date': '2026-03-18', 'actual_start_date': '2026-02-21', 'actual_end_date': null, 'completion_percent': 60, 'status': 'in_progress', 'updated_at': now},
      {'id': 'stg_1_4', 'site_id': 'site_1', 'stage_name': 'Brickwork & Masonry', 'stage_order': 4, 'weightage_percent': 15.0, 'planned_start_date': '2026-03-19', 'planned_end_date': '2026-04-10', 'actual_start_date': null, 'actual_end_date': null, 'completion_percent': 0, 'status': 'not_started', 'updated_at': now},
      {'id': 'stg_1_5', 'site_id': 'site_1', 'stage_name': 'Plastering & Putty', 'stage_order': 5, 'weightage_percent': 10.0, 'planned_start_date': '2026-04-11', 'planned_end_date': '2026-05-02', 'actual_start_date': null, 'actual_end_date': null, 'completion_percent': 0, 'status': 'not_started', 'updated_at': now},
      {'id': 'stg_1_6', 'site_id': 'site_1', 'stage_name': 'Flooring & Tiling', 'stage_order': 6, 'weightage_percent': 10.0, 'planned_start_date': '2026-05-03', 'planned_end_date': '2026-05-24', 'actual_start_date': null, 'actual_end_date': null, 'completion_percent': 0, 'status': 'not_started', 'updated_at': now},
      {'id': 'stg_1_7', 'site_id': 'site_1', 'stage_name': 'Electrical & Plumbing', 'stage_order': 7, 'weightage_percent': 10.0, 'planned_start_date': '2026-05-25', 'planned_end_date': '2026-06-15', 'actual_start_date': null, 'actual_end_date': null, 'completion_percent': 0, 'status': 'not_started', 'updated_at': now},
      {'id': 'stg_1_8', 'site_id': 'site_1', 'stage_name': 'Painting & Primer', 'stage_order': 8, 'weightage_percent': 5.0, 'planned_start_date': '2026-06-16', 'planned_end_date': '2026-07-05', 'actual_start_date': null, 'actual_end_date': null, 'completion_percent': 0, 'status': 'not_started', 'updated_at': now},
      {'id': 'stg_1_9', 'site_id': 'site_1', 'stage_name': 'Finishing & Handover', 'stage_order': 9, 'weightage_percent': 5.0, 'planned_start_date': '2026-07-06', 'planned_end_date': '2026-07-25', 'actual_start_date': null, 'actual_end_date': null, 'completion_percent': 0, 'status': 'not_started', 'updated_at': now},
    ];

    for (final stg in site1Stages) {
      await db.insert('site_stages', stg, conflictAlgorithm: ConflictAlgorithm.replace);
    }

    // Update site_1 progress percentage
    await db.update('sites', {'progress_percentage': 38}, where: 'id = ?', whereArgs: ['site_1']);

    // Seed initial progress event for site 1
    await db.insert('progress_events', {
      'id': 'pe_init_1',
      'site_id': 'site_1',
      'stage_id': 'stg_1_3',
      'stage_name': 'Slab Casting',
      'percent_before': 40,
      'percent_after': 60,
      'source': 'voice',
      'evidence': 'Aaj slab casting ka 60% kaam complete ho gaya',
      'photo_url': 'https://images.unsplash.com/photo-1541888946425-d0fbb186c5f7?auto=format&fit=crop&w=600&q=80',
      'logged_by': 'user_supervisor_1',
      'created_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    // Seed for Site 2 (Galaxy Heights - Commercial)
    final site2Stages = [
      {'id': 'stg_2_1', 'site_id': 'site_2', 'stage_name': 'Deep Piling & Substructure', 'stage_order': 1, 'weightage_percent': 15.0, 'planned_start_date': '2026-02-01', 'planned_end_date': '2026-03-10', 'actual_start_date': '2026-02-01', 'actual_end_date': '2026-03-08', 'completion_percent': 100, 'status': 'completed', 'updated_at': now},
      {'id': 'stg_2_2', 'site_id': 'site_2', 'stage_name': 'RCC Framework & Columns', 'stage_order': 2, 'weightage_percent': 20.0, 'planned_start_date': '2026-03-11', 'planned_end_date': '2026-04-25', 'actual_start_date': '2026-03-11', 'actual_end_date': null, 'completion_percent': 45, 'status': 'in_progress', 'updated_at': now},
      {'id': 'stg_2_3', 'site_id': 'site_2', 'stage_name': 'Multi-floor Slabs', 'stage_order': 3, 'weightage_percent': 20.0, 'planned_start_date': '2026-04-26', 'planned_end_date': '2026-06-20', 'actual_start_date': null, 'actual_end_date': null, 'completion_percent': 0, 'status': 'not_started', 'updated_at': now},
    ];

    for (final stg in site2Stages) {
      await db.insert('site_stages', stg, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await db.update('sites', {'progress_percentage': 24}, where: 'id = ?', whereArgs: ['site_2']);

    // Seed for Site 3 (Sharma Residence - Renovation)
    final site3Stages = [
      {'id': 'stg_3_1', 'site_id': 'site_3', 'stage_name': 'Demolition & Debris Clearance', 'stage_order': 1, 'weightage_percent': 20.0, 'planned_start_date': '2026-03-01', 'planned_end_date': '2026-03-12', 'actual_start_date': '2026-03-01', 'actual_end_date': '2026-03-10', 'completion_percent': 100, 'status': 'completed', 'updated_at': now},
      {'id': 'stg_3_2', 'site_id': 'site_3', 'stage_name': 'Structural Repair & Masonry', 'stage_order': 2, 'weightage_percent': 25.0, 'planned_start_date': '2026-03-13', 'planned_end_date': '2026-04-05', 'actual_start_date': '2026-03-13', 'actual_end_date': null, 'completion_percent': 35, 'status': 'in_progress', 'updated_at': now},
      {'id': 'stg_3_3', 'site_id': 'site_3', 'stage_name': 'Plumbing & Concealed Piping', 'stage_order': 3, 'weightage_percent': 20.0, 'planned_start_date': '2026-04-06', 'planned_end_date': '2026-04-25', 'actual_start_date': null, 'actual_end_date': null, 'completion_percent': 0, 'status': 'not_started', 'updated_at': now},
      {'id': 'stg_3_4', 'site_id': 'site_3', 'stage_name': 'Electrical Rewiring', 'stage_order': 4, 'weightage_percent': 20.0, 'planned_start_date': '2026-04-26', 'planned_end_date': '2026-05-15', 'actual_start_date': null, 'actual_end_date': null, 'completion_percent': 0, 'status': 'not_started', 'updated_at': now},
      {'id': 'stg_3_5', 'site_id': 'site_3', 'stage_name': 'Painting & Final Touchup', 'stage_order': 5, 'weightage_percent': 15.0, 'planned_start_date': '2026-05-16', 'planned_end_date': '2026-06-05', 'actual_start_date': null, 'actual_end_date': null, 'completion_percent': 0, 'status': 'not_started', 'updated_at': now},
    ];

    for (final stg in site3Stages) {
      await db.insert('site_stages', stg, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await db.update('sites', {'progress_percentage': 29}, where: 'id = ?', whereArgs: ['site_3']);
  }

  Future<void> resetToStandardSeedData() async {
    final db = await database;
    await db.delete('sites');
    await db.delete('site_supervisors');
    await db.delete('labour_attendance');
    await db.delete('materials');
    await db.delete('expenses');
    await db.delete('subcontractors');
    await db.delete('subcontractor_tasks');
    await db.delete('progress_updates');
    await db.delete('drawings');
    await db.delete('customer_requirements');
    await db.delete('payments');
    await db.delete('alerts');
    await db.delete('chat_messages');
    await db.delete('stage_templates');
    await db.delete('site_stages');
    await db.delete('progress_events');
    await db.delete('delays');
    await db.delete('site_daily_snapshots');
    await db.delete('site_tasks');
    await db.delete('users');

    await _seedInitialData(db);
    await _seedStageTemplates(db);
    await _seedDefaultSiteStages(db);
    await _seedDefaultTasks(db);
  }

  Future<void> _seedDefaultTasks(Database db) async {
    final now = DateTime.now().toIso8601String().split('T')[0];
    final tomorrow = DateTime.now().add(const Duration(days: 1)).toIso8601String().split('T')[0];

    final tasks = [
      {
        'id': 'task_init_1',
        'site_id': 'site_1',
        'title': 'Slab shuttering & reinforcement steel bar inspection',
        'date': now,
        'time': '09:30 AM',
        'effort_hours': 4.0,
        'assigned_trade': 'mistri',
        'status': 'completed',
        'is_completed': 1,
        'notes': 'Check cover blocks and spacing before concrete pour',
        'created_at': now,
      },
      {
        'id': 'task_init_2',
        'site_id': 'site_1',
        'title': 'Concrete mixer vibration test & cube test sampling',
        'date': now,
        'time': '02:00 PM',
        'effort_hours': 3.5,
        'assigned_trade': 'helper',
        'status': 'in_progress',
        'is_completed': 0,
        'notes': 'Take 3 test cubes for 7-day and 28-day curing testing',
        'created_at': now,
      },
      {
        'id': 'task_init_3',
        'site_id': 'site_1',
        'title': 'Electrical conduits casting check before slab pour',
        'date': now,
        'time': '05:00 PM',
        'effort_hours': 2.0,
        'assigned_trade': 'electrician',
        'status': 'pending',
        'is_completed': 0,
        'notes': 'Ensure fan box tie wire is securely fastened',
        'created_at': now,
      },
      {
        'id': 'task_init_4',
        'site_id': 'site_1',
        'title': 'Plumbing sleeve layout checking for first floor',
        'date': tomorrow,
        'time': '10:00 AM',
        'effort_hours': 4.0,
        'assigned_trade': 'plumber',
        'status': 'pending',
        'is_completed': 0,
        'notes': 'Cross check sanitary pipe slopes with latest drawing',
        'created_at': now,
      },
    ];

    for (final t in tasks) {
      await db.insert('site_tasks', t, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  // Create default stages for new site
  Future<void> createDefaultStagesForSite({
    required String siteId,
    required String projectType,
    required String startDate,
    required String targetDate,
  }) async {
    final db = await database;
    final tpls = await db.query(
      'stage_templates',
      where: 'project_type = ?',
      whereArgs: [projectType.toLowerCase()],
      orderBy: 'stage_order ASC',
    );

    final templatesToUse = tpls.isNotEmpty
        ? tpls
        : await db.query('stage_templates', where: 'project_type = ?', whereArgs: ['residential'], orderBy: 'stage_order ASC');

    DateTime currentStart = DateTime.tryParse(startDate) ?? DateTime.now();
    for (int i = 0; i < templatesToUse.length; i++) {
      final t = templatesToUse[i];
      final days = (t['default_duration_days'] as num?)?.toInt() ?? 15;
      final currentEnd = currentStart.add(Duration(days: days));

      await db.insert('site_stages', {
        'id': 'stg_${siteId}_${i + 1}',
        'site_id': siteId,
        'stage_name': t['stage_name'],
        'stage_order': t['stage_order'],
        'weightage_percent': t['default_weightage'],
        'planned_start_date': currentStart.toIso8601String().split('T')[0],
        'planned_end_date': currentEnd.toIso8601String().split('T')[0],
        'actual_start_date': i == 0 ? currentStart.toIso8601String().split('T')[0] : null,
        'actual_end_date': null,
        'completion_percent': 0,
        'status': i == 0 ? 'in_progress' : 'not_started',
        'updated_at': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      currentStart = currentEnd.add(const Duration(days: 1));
    }
  }

  Future<void> _seedWorkerProfilesAndAttendance(Database db) async {
    final now = DateTime.now().toIso8601String().split('T')[0];

    final workers = [
      {
        'id': 'worker_1',
        'name': 'Rajesh Sharma',
        'phone': '+919811223344',
        'assigned_site_id': 'site_1',
        'assigned_task': 'Slab Reinforcement & Shuttering',
        'skill_category': 'mistri',
        'wage_rate': 900.0,
        'standard_working_hours': 8.0,
        'has_smartphone': 1,
        'photo_url': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80',
      },
      {
        'id': 'worker_2',
        'name': 'Sunil Verma',
        'phone': '+919822334455',
        'assigned_site_id': 'site_1',
        'assigned_task': 'Concrete Mixing & Material Carrying',
        'skill_category': 'helper',
        'wage_rate': 600.0,
        'standard_working_hours': 8.0,
        'has_smartphone': 1,
        'photo_url': 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=200&q=80',
      },
      {
        'id': 'worker_3',
        'name': 'Manoj Kumar',
        'phone': '+919833445566',
        'assigned_site_id': 'site_1',
        'assigned_task': 'Brick Masonry Alignment',
        'skill_category': 'mason',
        'wage_rate': 850.0,
        'standard_working_hours': 8.0,
        'has_smartphone': 1,
        'photo_url': 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?auto=format&fit=crop&w=200&q=80',
      },
      {
        'id': 'worker_4',
        'name': 'Ramesh Yadav',
        'phone': '+919844556677',
        'assigned_site_id': 'site_1',
        'assigned_task': 'Column Rebar Bending',
        'skill_category': 'bar_bender',
        'wage_rate': 800.0,
        'standard_working_hours': 8.0,
        'has_smartphone': 0, // No smartphone, uses supervisor-assisted attendance
        'photo_url': null,
      },
      {
        'id': 'worker_5',
        'name': 'Dinesh Patil',
        'phone': '+919855667788',
        'assigned_site_id': 'site_1',
        'assigned_task': 'Centering & Formwork Scaffolding',
        'skill_category': 'carpenter',
        'wage_rate': 850.0,
        'standard_working_hours': 8.0,
        'has_smartphone': 1,
        'photo_url': 'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?auto=format&fit=crop&w=200&q=80',
      },
      {
        'id': 'worker_6',
        'name': 'Anil Gaikwad',
        'phone': '+919866778899',
        'assigned_site_id': 'site_2',
        'assigned_task': 'Structural Concrete Piling',
        'skill_category': 'mistri',
        'wage_rate': 950.0,
        'standard_working_hours': 8.0,
        'has_smartphone': 1,
        'photo_url': null,
      },
      {
        'id': 'worker_7',
        'name': 'Prakash Shinde',
        'phone': '+919877889900',
        'assigned_site_id': 'site_2',
        'assigned_task': 'Site Excavation & Soil Clearing',
        'skill_category': 'helper',
        'wage_rate': 600.0,
        'standard_working_hours': 8.0,
        'has_smartphone': 1,
        'photo_url': null,
      },
    ];

    for (final w in workers) {
      await db.insert('worker_profiles', w, conflictAlgorithm: ConflictAlgorithm.replace);
    }

    // Seed Attendance records for today (showing Geofencing & Verification)
    final attendances = [
      {
        'id': 'att_1',
        'worker_id': 'worker_1',
        'worker_name': 'Rajesh Sharma',
        'site_id': 'site_1',
        'date': now,
        'check_in_time': '09:00 AM',
        'check_out_time': '06:00 PM',
        'break_duration_minutes': 60,
        'net_working_hours': 8.0,
        'overtime_hours': 1.0,
        'status': 'Present',
        'verification_method': 'gps_geofence',
        'geofence_distance_metres': 18.0,
        'photo_url': null,
        'supervisor_notes': 'GPS verified inside 100m geofence. Completed 8 hours.',
        'synced': 1,
      },
      {
        'id': 'att_2',
        'worker_id': 'worker_2',
        'worker_name': 'Sunil Verma',
        'site_id': 'site_1',
        'date': now,
        'check_in_time': '09:12 AM',
        'check_out_time': null,
        'break_duration_minutes': 60,
        'net_working_hours': 7.8,
        'overtime_hours': 0.0,
        'status': 'Present',
        'verification_method': 'gps_geofence',
        'geofence_distance_metres': 24.0,
        'photo_url': null,
        'supervisor_notes': 'GPS location verified at 09:12 AM. Working on floor 1.',
        'synced': 1,
      },
      {
        'id': 'att_3',
        'worker_id': 'worker_3',
        'worker_name': 'Manoj Kumar',
        'site_id': 'site_1',
        'date': now,
        'check_in_time': '08:55 AM',
        'check_out_time': null,
        'break_duration_minutes': 60,
        'net_working_hours': 8.0,
        'overtime_hours': 0.0,
        'status': 'Present',
        'verification_method': 'group_photo_ai',
        'geofence_distance_metres': 30.0,
        'photo_url': 'https://images.unsplash.com/photo-1541888946425-d0fbb186c5f7?auto=format&fit=crop&w=400&q=80',
        'supervisor_notes': 'Verified via morning group photo AI face detection.',
        'synced': 1,
      },
      {
        'id': 'att_4',
        'worker_id': 'worker_4',
        'worker_name': 'Ramesh Yadav',
        'site_id': 'site_1',
        'date': now,
        'check_in_time': '09:00 AM',
        'check_out_time': null,
        'break_duration_minutes': 60,
        'net_working_hours': 8.0,
        'overtime_hours': 0.0,
        'status': 'Present',
        'verification_method': 'supervisor_assisted',
        'geofence_distance_metres': 0.0,
        'photo_url': null,
        'supervisor_notes': 'Supervisor assisted check-in (no smartphone feature phone user).',
        'synced': 1,
      },
    ];

    for (final att in attendances) {
      await db.insert('worker_attendance_records', att, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> _seedWaterTankerAndAlerts(Database db) async {
    final now = DateTime.now().toIso8601String().split('T')[0];

    // Seed Water Tanker delivery illustrating the user-specified water tanker loss scenario
    await db.insert('water_tanker_deliveries', {
      'id': 'tanker_1',
      'site_id': 'site_1',
      'supplier_name': 'Om Sai Water Suppliers (Pimpri-Chinchwad)',
      'vehicle_number': 'MH-14-BW-4521',
      'expected_quantity_litres': 10000.0,
      'confirmed_quantity_litres': 7500.0,
      'discrepancy_litres': 2500.0,
      'delivery_time': '10:45 AM',
      'route_deviation_detected': 1,
      'status': 'Potential Discrepancy',
      'supervisor_notes': 'Driver GPS showed a 22-minute stop 1.4km away near Highway Chowk. Tanker delivered only 7,500L out of 10,000L ordered.',
      'created_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    // Seed Discrepancy Alert for the tanker loss
    await db.insert('material_reconciliation_alerts', {
      'id': 'mra_1',
      'site_id': 'site_1',
      'item': 'water_tanker',
      'alert_type': 'tanker_discrepancy',
      'title': 'Water Delivery Discrepancy Detected',
      'description': 'Expected quantity: 10,000 litres. Confirmed quantity: 7,500 litres. Difference: 2,500 litres. Driver stop deviation detected outside site. Please verify the delivery record with supplier Om Sai Water.',
      'severity': 'high',
      'status': 'Requires Verification',
      'created_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    // Seed Cement Consumption Discrepancy Alert
    await db.insert('material_reconciliation_alerts', {
      'id': 'mra_2',
      'site_id': 'site_1',
      'item': 'cement',
      'alert_type': 'excess_consumption',
      'title': 'Cement Consumption Anomaly (Slab Casting)',
      'description': 'Recorded cement usage for 1st Floor Slab is 14% higher than theoretical CPWD mix formula (Expected: 220 bags, Reported: 250 bags). Check for batch wastage or inventory leakage.',
      'severity': 'medium',
      'status': 'Requires Verification',
      'created_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _seedWorkDoneToday(Database db) async {
    final now = DateTime.now().toIso8601String().split('T')[0];

    final initialLogs = [
      {
        'id': 'wdt_1',
        'site_id': 'site_1',
        'date': now,
        'time': '10:30 AM',
        'image_url': 'https://images.unsplash.com/photo-1541888946425-d0fbb186c5f7?auto=format&fit=crop&w=600&q=80',
        'activity': '1st Floor Slab Rebar Tying & Shuttering',
        'completion_percent': 65,
        'visible_materials': '["Fe550 TMT Steel", "Cover Blocks 20mm", "Plywood Shuttering", "M25 Concrete Bed"]',
        'quality_score': 'Excellent (94%)',
        'simple_summary': 'Top slab reinforcement tied with 135-degree seismic hooks. Props leveled and ready for casting.',
        'supervisor_notes': 'Verified by Supervisor Ramesh. Inspection passed.',
        'verified': 1,
        'created_at': now,
      },
      {
        'id': 'wdt_2',
        'site_id': 'site_1',
        'date': now,
        'time': '02:15 PM',
        'image_url': 'https://images.unsplash.com/photo-1503387762-592deb58ef4e?auto=format&fit=crop&w=600&q=80',
        'activity': 'Outer Perimeter Red Brick Masonry',
        'completion_percent': 48,
        'visible_materials': '["Red Clay Bricks", "1:6 Cement Mortar", "Plumb Line String"]',
        'quality_score': 'Good (88%)',
        'simple_summary': '9-inch external brick wall reached window sill height (3.5 ft). Mortar joints uniform at 10mm.',
        'supervisor_notes': 'Mortar consistency checked. Curing scheduled for tomorrow morning.',
        'verified': 1,
        'created_at': now,
      },
    ];

    for (final log in initialLogs) {
      await db.insert('work_done_today', log, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  // Generic DB methods
  Future<List<Map<String, dynamic>>> query(String table, {String? where, List<dynamic>? whereArgs, String? orderBy}) async {
    final db = await database;
    return await db.query(table, where: where, whereArgs: whereArgs, orderBy: orderBy);
  }

  Future<int> insert(String table, Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert(table, data, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int> update(String table, Map<String, dynamic> data, {String? where, List<dynamic>? whereArgs}) async {
    final db = await database;
    return await db.update(table, data, where: where, whereArgs: whereArgs);
  }

  Future<int> delete(String table, {String? where, List<dynamic>? whereArgs}) async {
    final db = await database;
    return await db.delete(table, where: where, whereArgs: whereArgs);
  }

  Future<void> saveSession(String key, String value) async {
    final db = await database;
    await db.execute('CREATE TABLE IF NOT EXISTS session (key TEXT PRIMARY KEY, value TEXT)');
    await db.insert('session', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getSession(String key) async {
    final db = await database;
    await db.execute('CREATE TABLE IF NOT EXISTS session (key TEXT PRIMARY KEY, value TEXT)');
    final rows = await db.query('session', where: 'key = ?', whereArgs: [key]);
    if (rows.isNotEmpty) {
      final val = rows.first['value'] as String?;
      if (val != null && val.trim().isNotEmpty) {
        return val.trim();
      }
    }
    return null;
  }

  Future<void> clearSession() async {
    final db = await database;
    await db.execute('CREATE TABLE IF NOT EXISTS session (key TEXT PRIMARY KEY, value TEXT)');
    await db.delete('session');
    await db.rawDelete('DELETE FROM session');
  }
}

