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

