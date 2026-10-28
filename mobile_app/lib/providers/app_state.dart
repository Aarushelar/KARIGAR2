import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/app_models.dart';
import '../services/local_db_service.dart';
import '../services/sync_service.dart';
import '../services/ai_extractor_service.dart';
import '../services/geofence_service.dart';
import '../services/tool_executor.dart';
import '../services/notification_service.dart';
import '../services/app_translations.dart';
import '../services/firebase_auth_service.dart';
import '../services/native_device_service.dart';

class AppState extends ChangeNotifier {
  final LocalDbService _localDb = LocalDbService.instance;
  final SyncService _sync = SyncService.instance;
  final AiExtractorService _ai = AiExtractorService.instance;
  final GeofenceService _geofence = GeofenceService.instance;
  late final ToolExecutor _toolExecutor;
  final Uuid _uuid = const Uuid();

  UserModel? _currentUser;
  List<SiteModel> _sites = [];
  SiteModel? _currentSite;
  List<ChatMessageModel> _chatMessages = [];
  List<LabourAttendanceModel> _labour = [];
  List<MaterialModel> _materials = [];
  List<ExpenseModel> _expenses = [];
  List<ProgressUpdateModel> _progress = [];
  List<DrawingModel> _drawings = [];
  List<CustomerRequirementModel> _requirements = [];
  List<PaymentModel> _payments = [];
  List<AlertModel> _alerts = [];
  List<SubcontractorModel> _subcontractors = [];
  List<SubcontractorTaskModel> _subcontractorTasks = [];
  List<SiteStageModel> _siteStages = [];
  List<ProgressEventModel> _progressEvents = [];
  List<DelayModel> _delays = [];
  List<SiteTaskModel> _siteTasks = [];

  AlertModel? _activeEmergency;
  Map<String, double> _currentCoords = {'latitude': 28.4595, 'longitude': 77.0266};
  final Map<String, double> _siteDistances = {};

  bool _isLoading = false;
  bool _isProcessingVoice = false;
  String _currentLanguage = 'en';

  UserModel? get currentUser => _currentUser;
  List<SiteModel> get sites => _sites;
  Map<String, double> get currentCoords => _currentCoords;
  SiteModel? get currentSite => _currentSite;
  Map<String, double> get siteDistances => _siteDistances;
  AlertModel? get activeEmergency => _activeEmergency;
  List<ChatMessageModel> get chatMessages => _chatMessages;
  List<LabourAttendanceModel> get labour => _labour;
  List<MaterialModel> get materials => _materials;
  List<ExpenseModel> get expenses => _expenses;
  List<ProgressUpdateModel> get progress => _progress;
  List<DrawingModel> get drawings => _drawings;
  List<CustomerRequirementModel> get requirements => _requirements;
  List<PaymentModel> get payments => _payments;
  List<AlertModel> get alerts => _alerts;
  List<SubcontractorModel> get subcontractors => _subcontractors;
  List<SubcontractorTaskModel> get subcontractorTasks => _subcontractorTasks;
  List<SiteStageModel> get siteStages => _siteStages;
  List<ProgressEventModel> get progressEvents => _progressEvents;
  List<DelayModel> get delays => _delays;
  List<SiteTaskModel> get siteTasks => _siteTasks;

  SiteStageModel? get currentActiveStage {
    if (_siteStages.isEmpty) return null;
    return _siteStages.firstWhere(
      (s) => s.status == 'in_progress',
      orElse: () => _siteStages.firstWhere((s) => s.status != 'completed', orElse: () => _siteStages.last),
    );
  }

  bool get isLoading => _isLoading;
  bool get isProcessingVoice => _isProcessingVoice;
  String get currentLanguage => _currentLanguage;
  String tr(String key) => AppTranslations.tr(key, _currentLanguage);

  Future<void> setLanguage(String lang) async {
    _currentLanguage = lang;
    await _localDb.saveSession('user_language', lang);
    notifyListeners();
  }
  SyncStatus get syncStatus => _sync.status;
  int get pendingSyncCount => _sync.pendingCount;

  Future<void>? _initFuture;
  Future<void> get initialized => _initFuture ??= initApp();

  AppState() {
    _toolExecutor = ToolExecutor(
      onSiteSwitchRequested: (siteName) {
        switchSiteByName(siteName);
      },
      onConfirmationMessage: (msg) {
        addSystemMessage(msg);
      },
      onDrawingFetched: (drawing) {
        addSystemMessage('📐 Latest Drawing: ${drawing.name} (${drawing.version})\nFile: ${drawing.fileUrl}');
      },
      onReportFetched: (report) {
        addSystemMessage(report);
      },
    );

    _sync.addListener(() {
      notifyListeners();
    });

    _initFuture = initApp();
  }

  Future<void> initApp() async {
    _isLoading = true;
    notifyListeners();

    // Check for persistent saved session
    try {
      final savedUserId = await _localDb.getSession('user_id');
      final savedRole = await _localDb.getSession('user_role');
      if (savedUserId != null && savedUserId.isNotEmpty && savedRole != null && savedRole.isNotEmpty) {
        final roleEnum = savedRole == 'contractor' ? UserRole.contractor : UserRole.supervisor;
        final savedName = await _localDb.getSession('user_name') ?? (roleEnum == UserRole.contractor ? 'Vikram Malhotra' : 'Ramesh Kumar');
        final savedPhone = await _localDb.getSession('user_phone') ?? (roleEnum == UserRole.contractor ? '+919876543210' : '+919812345678');
        _currentUser = UserModel(
          id: savedUserId,
          phone: savedPhone,
          name: savedName,
          role: roleEnum,
        );
        debugPrint('[AUTH] Persistent session restored: ${_currentUser!.name} (${_currentUser!.role.name})');
      } else if (_currentUser == null) {
        _currentUser = null;
        debugPrint('[AUTH] No active session found. User will see LoginScreen.');
      }
      final savedLang = await _localDb.getSession('user_language');
      if (savedLang != null && savedLang.isNotEmpty) {
        _currentLanguage = savedLang;
      }
    } catch (e) {
      debugPrint('[AUTH] Session check error: $e');
      if (_currentUser == null) _currentUser = null;
    }

    try {
      await loadSites();
      await detectAndSelectSite();
      await loadSiteData();
    } catch (e) {
      debugPrint('[AppState] Error during data load: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _localDb.clearSession();
    await FirebaseAuthService.instance.signOut();
    _currentUser = null;
    _currentSite = null;
    notifyListeners();
  }

  /// Authenticate and persist user session after successful Firebase OTP verification
  Future<void> loginWithFirebaseUser({
    required String firebaseUid,
    required String phone,
    required UserRole role,
    String? displayName,
  }) async {
    if (_initFuture != null) {
      await _initFuture;
    }
    final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
    final last10 = cleanPhone.length >= 10 ? cleanPhone.substring(cleanPhone.length - 10) : cleanPhone;

    // Check if user already exists in SQLite by phone or UID
    final existingUsers = await _localDb.query(
      'users',
      where: 'phone LIKE ? OR id = ?',
      whereArgs: ['%$last10%', firebaseUid.isNotEmpty ? firebaseUid : '__none__'],
    );

    String userId;
    String name;

    if (existingUsers.isNotEmpty) {
      final existing = existingUsers.first;
      userId = existing['id'] as String;
      name = displayName ?? (existing['name'] as String);

      // Keep user record up to date in SQLite with verified role and language
      await _localDb.update(
        'users',
        {
          'role': role.name,
          'name': name,
          'language': _currentLanguage,
        },
        where: 'id = ?',
        whereArgs: [userId],
      );
    } else {
      userId = firebaseUid.isNotEmpty ? firebaseUid : 'user_${role.name}_$last10';
      name = displayName ??
          (role == UserRole.contractor
              ? 'Contractor (+91 $last10)'
              : 'Supervisor (+91 $last10)');

      await _localDb.insert('users', {
        'id': userId,
        'phone': '+91$last10',
        'name': name,
        'role': role.name,
        'language': _currentLanguage,
        'created_at': DateTime.now().toIso8601String().split('T')[0],
      });
    }

    _currentUser = UserModel(
      id: userId,
      phone: '+91$last10',
      name: name,
      role: role,
    );

    // Persist verified session in SQLite
    await _localDb.saveSession('user_id', userId);
    await _localDb.saveSession('user_role', role.name);
    await _localDb.saveSession('user_name', name);
    await _localDb.saveSession('user_phone', '+91$last10');
    if (firebaseUid.isNotEmpty) {
      await _localDb.saveSession('firebase_uid', firebaseUid);
    }

    // Dispatch real-time high-priority login alert notification
    await NotificationService.instance.showHighPriorityAlert(
      title: '🔐 Firebase Phone Verified',
      body: 'Verified & logged in as ${role.name.toUpperCase()} (+91 $last10)',
      category: 'auth',
    );

    await loadSites();
    await detectAndSelectSite();
    await loadSiteData();
    notifyListeners();
  }

  Future<void> loginWithPhone(String phone, UserRole role) async {
    await loginWithFirebaseUser(
      firebaseUid: '',
      phone: phone,
      role: role,
    );
  }

  Future<void> switchUserRole(UserRole role) async {
    final phone = role == UserRole.contractor ? '9876543210' : '9812345678';
    await loginWithPhone(phone, role);
  }

  Future<void> loadSites() async {
    final rows = await _localDb.query('sites');
    _sites = rows.map((r) => SiteModel.fromMap(r)).toList();
    try {
      for (int i = 0; i < _sites.length; i++) {
        final site = _sites[i];
        var stageRows = await _localDb.query('site_stages', where: 'site_id = ?', whereArgs: [site.id]);
        if (stageRows.isEmpty) {
          await _localDb.createDefaultStagesForSite(
            siteId: site.id,
            projectType: site.type,
            startDate: site.startDate,
            targetDate: site.targetDate,
          );
          stageRows = await _localDb.query('site_stages', where: 'site_id = ?', whereArgs: [site.id]);
        }
        if (stageRows.isNotEmpty) {
          double weightedSum = 0.0;
          for (final s in stageRows) {
            final comp = (s['completion_percent'] as num?)?.toDouble() ?? 0.0;
            final weight = (s['weightage_percent'] as num?)?.toDouble() ?? 10.0;
            weightedSum += (comp * weight);
          }
          final calculatedPercent = (weightedSum / 100.0).round().clamp(0, 100);
          if (calculatedPercent != site.progressPercentage) {
            await _localDb.update('sites', {'progress_percentage': calculatedPercent}, where: 'id = ?', whereArgs: [site.id]);
            _sites[i] = site.copyWith(progressPercentage: calculatedPercent);
          }
        }
      }
    } catch (e) {
      debugPrint('[AppState] Error auto-syncing site progress: $e');
    }
    if (_sites.isNotEmpty && _currentSite == null) {
      _currentSite = _sites.first;
    }
    notifyListeners();
  }

  Future<void> detectAndSelectSite() async {
    if (_sites.isEmpty) return;
    try {
      final pos = await _geofence.getCurrentPosition();
      if (pos != null) {
        _currentCoords = {'latitude': pos['latitude']!, 'longitude': pos['longitude']!};
        SiteModel? nearestSite;
        double minDistance = double.infinity;

        for (final site in _sites) {
          final dist = _geofence.calculateDistance(
            pos['latitude']!,
            pos['longitude']!,
            site.latitude,
            site.longitude,
          );
          _siteDistances[site.id] = dist;
          if (dist < minDistance) {
            minDistance = dist;
            nearestSite = site;
          }
        }

        if (nearestSite != null) {
          _currentSite = nearestSite;
          debugPrint('[STATE] Nearest GPS site auto-selected: ${_currentSite!.name} ($minDistance meters away)');
        }
      }
    } catch (e) {
      debugPrint('[STATE] GPS detection failed: $e');
    }

    _currentSite ??= _sites.first;
    notifyListeners();
  }

  void selectSite(SiteModel site) {
    _currentSite = site;
    loadSiteData();
    notifyListeners();
  }

  void switchSiteByName(String name) {
    final match = _sites.firstWhere(
      (s) => s.name.toLowerCase().contains(name.toLowerCase()),
      orElse: () => _sites.first,
    );
    selectSite(match);
  }

  Future<void> loadSiteData() async {
    if (_currentSite == null) return;
    final siteId = _currentSite!.id;

    // Load Chat
    final chatRows = await _localDb.query('chat_messages', where: 'site_id = ?', whereArgs: [siteId], orderBy: 'created_at ASC');
    _chatMessages = chatRows.map((r) => ChatMessageModel.fromMap(r)).toList();

    // Load Labour
    final labRows = await _localDb.query('labour_attendance', where: 'site_id = ?', whereArgs: [siteId]);
    _labour = labRows.map((r) => LabourAttendanceModel.fromMap(r)).toList();

    // Load Materials
    final matRows = await _localDb.query('materials', where: 'site_id = ?', whereArgs: [siteId]);
    _materials = matRows.map((r) => MaterialModel.fromMap(r)).toList();

    // Load Expenses
    final expRows = await _localDb.query('expenses', where: 'site_id = ?', whereArgs: [siteId]);
    _expenses = expRows.map((r) => ExpenseModel.fromMap(r)).toList();

    // Load Progress
    final progRows = await _localDb.query('progress_updates', where: 'site_id = ?', whereArgs: [siteId], orderBy: 'date DESC');
    _progress = progRows.map((r) => ProgressUpdateModel.fromMap(r)).toList();

    // Load Drawings
    final drwRows = await _localDb.query('drawings', where: 'site_id = ?', whereArgs: [siteId]);
    _drawings = drwRows.map((r) => DrawingModel.fromMap(r)).toList();

    // Load Requirements
    final reqRows = await _localDb.query('customer_requirements', where: 'site_id = ?', whereArgs: [siteId]);
    _requirements = reqRows.map((r) => CustomerRequirementModel.fromMap(r)).toList();

    // Load Payments
    final payRows = await _localDb.query('payments', where: 'site_id = ?', whereArgs: [siteId]);
    _payments = payRows.map((r) => PaymentModel.fromMap(r)).toList();

    // Load Alerts
    final altRows = await _localDb.query('alerts', where: 'site_id = ?', whereArgs: [siteId]);
    _alerts = altRows.map((r) => AlertModel.fromMap(r)).toList();

    // Load Subcontractors
    final subRows = await _localDb.query('subcontractors', where: 'site_id = ?', whereArgs: [siteId]);
    _subcontractors = subRows.map((r) => SubcontractorModel.fromMap(r)).toList();

    // Load Subcontractor Tasks
    final taskRows = await _localDb.query('subcontractor_tasks', where: 'site_id = ?', whereArgs: [siteId]);
    _subcontractorTasks = taskRows.map((r) => SubcontractorTaskModel.fromMap(r)).toList();

    // Load Site Stages
    final stgRows = await _localDb.query('site_stages', where: 'site_id = ?', whereArgs: [siteId], orderBy: 'stage_order ASC');
    _siteStages = stgRows.map((r) => SiteStageModel.fromMap(r)).toList();

    // Load Progress Events
    final peRows = await _localDb.query('progress_events', where: 'site_id = ?', whereArgs: [siteId], orderBy: 'created_at DESC');
    _progressEvents = peRows.map((r) => ProgressEventModel.fromMap(r)).toList();

    // Load Delays
    final dlyRows = await _localDb.query('delays', where: 'site_id = ?', whereArgs: [siteId], orderBy: 'created_at DESC');
    _delays = dlyRows.map((r) => DelayModel.fromMap(r)).toList();

    // Load Site Tasks
    final tskRows = await _localDb.query('site_tasks', where: 'site_id = ?', whereArgs: [siteId], orderBy: 'date ASC');
    _siteTasks = tskRows.map((r) => SiteTaskModel.fromMap(r)).toList();

    notifyListeners();
  }

  // Add system response message
  Future<void> addSystemMessage(String text) async {
    if (_currentSite == null) return;
    final msg = ChatMessageModel(
      id: 'msg_${_uuid.v4()}',
      siteId: _currentSite!.id,
      senderId: 'system_ai',
      messageType: 'system',
      content: text,
      aiProcessed: true,
      synced: true,
      createdAt: DateTime.now().toIso8601String(),
    );

    await _localDb.insert('chat_messages', msg.toMap());
    _chatMessages.add(msg);
    notifyListeners();
  }

  // Handle Supervisor Voice Note / Text message processing
  Future<void> processSupervisorInput(String content, {String messageType = 'text', String? mediaUrl, String? targetSiteId}) async {
    final targetSite = (targetSiteId != null)
        ? _sites.firstWhere((s) => s.id == targetSiteId, orElse: () => _currentSite ?? (_sites.isNotEmpty ? _sites.first : SiteModel(id: 'site_1', name: 'Site', type: 'res', address: 'Delhi', latitude: 28.45, longitude: 77.02, budget: 1000000, startDate: '2026-01-01', targetDate: '2026-12-31', progressPercentage: 10, health: 'green', contractorId: 'c1', geofenceRadius: 100)))
        : (_currentSite ?? (_sites.isNotEmpty ? _sites.first : null));
    if (targetSite == null) return;

    _isProcessingVoice = true;
    notifyListeners();

    final userMsg = ChatMessageModel(
      id: 'msg_${_uuid.v4()}',
      siteId: targetSite.id,
      senderId: _currentUser?.id ?? 'user_supervisor_1',
      messageType: messageType,
      content: content,
      mediaUrl: mediaUrl,
      aiProcessed: false,
      synced: false,
      createdAt: DateTime.now().toIso8601String(),
    );

    await _localDb.insert('chat_messages', userMsg.toMap());
    _chatMessages.add(userMsg);
    notifyListeners();

    // Queue user message for sync
    await _sync.addPendingAction('chat', userMsg.toMap());

    // 1. Run AI Intent Extraction
    final aiResult = await _ai.extractIntent(
      text: content,
      siteName: targetSite.name,
      siteId: targetSite.id,
      supervisorName: _currentUser?.name ?? 'Ramesh Kumar',
    );

    // 2. Execute Extracted Tool Actions (Writes to local DB + queues sync)
    for (final action in aiResult.actions) {
      final type = action['type'];
      if (type == 'labour') {
        await _toolExecutor.logLabour(
          siteId: targetSite.id,
          trade: action['trade'] ?? 'helper',
          count: action['count'] ?? 1,
          wageRate: (action['wage_rate'] as num?)?.toDouble(),
          supervisorId: _currentUser?.id,
        );
      } else if (type == 'material') {
        final double qty = (action['quantity'] as num?)?.toDouble() ?? 1.0;
        final String itm = action['item'] ?? 'cement';
        double cost = (action['cost'] as num?)?.toDouble() ?? 0.0;
        if (cost <= 0) {
          cost = itm == 'cement' ? qty * 380.0 : (itm == 'steel' ? qty * 65.0 : qty * 500.0);
        }
        await _toolExecutor.logMaterial(
          siteId: targetSite.id,
          item: itm,
          quantity: qty,
          unit: action['unit'] ?? 'bag',
          action: action['action'] ?? 'received',
          cost: cost,
          supplier: action['supplier'] ?? 'Local Supplier',
          supervisorId: _currentUser?.id,
        );
      } else if (type == 'expense') {
        await _toolExecutor.logExpense(
          siteId: targetSite.id,
          payee: action['payee'] ?? 'Expense',
          amount: (action['amount'] as num?)?.toDouble() ?? 0.0,
          category: action['category'] ?? 'misc',
          supervisorId: _currentUser?.id,
        );
      } else if (type == 'stage_progress') {
        await _toolExecutor.updateStageProgress(
          siteId: targetSite.id,
          stageName: action['stage_name'] ?? 'Slab Casting',
          percentage: (action['percentage'] as num?)?.toInt() ?? 50,
          source: messageType == 'photo' ? 'photo' : 'voice',
          evidence: content,
          photoUrl: mediaUrl,
          supervisorId: _currentUser?.id,
        );
      } else if (type == 'delay_event') {
        await _toolExecutor.logDelay(
          siteId: targetSite.id,
          category: action['category'] ?? 'other',
          reason: action['reason'] ?? 'Work delayed',
          evidence: content,
          estimatedCostImpact: (action['estimated_cost_impact'] as num?)?.toDouble() ?? 3500.0,
        );
      } else if (type == 'progress') {
        await _toolExecutor.logProgress(
          siteId: targetSite.id,
          milestone: action['milestone'] ?? 'column',
          description: action['description'] ?? content,
          percentage: (action['percentage'] as num?)?.toInt() ?? 50,
          photoUrl: mediaUrl,
          supervisorId: _currentUser?.id,
        );
      } else if (type == 'subcontractor_task') {
        await _toolExecutor.logSubcontractorTask(
          siteId: targetSite.id,
          name: action['name'] ?? 'Contractor',
          task: action['task'] ?? 'Task update',
          status: action['status'] ?? 'completed',
          supervisorId: _currentUser?.id,
        );
      } else if (type == 'payment') {
        await _toolExecutor.logPayment(
          siteId: targetSite.id,
          party: action['party'] ?? 'Client',
          amount: (action['amount'] as num?)?.toDouble() ?? 0.0,
          direction: action['direction'] ?? 'received',
          supervisorId: _currentUser?.id,
        );
      } else if (type == 'requirement') {
        await _toolExecutor.logRequirement(
          siteId: targetSite.id,
          description: action['description'] ?? content,
          budget: (action['budget'] as num?)?.toDouble() ?? 0.0,
          deadline: action['deadline'],
        );
      } else if (type == 'emergency') {
        final hazard = action['hazard_type'] ?? 'accident';
        final desc = action['description'] ?? content;
        final alert = AlertModel(
          id: 'alt_${_uuid.v4()}',
          siteId: targetSite.id,
          type: 'emergency',
          message: '🚨 CRITICAL SAFETY ALERT: $hazard reported! $desc',
          severity: 'critical',
          isRead: false,
          createdAt: DateTime.now().toIso8601String(),
        );
        await _localDb.insert('alerts', alert.toMap());
        _activeEmergency = alert;

        // Send instant notification alert to contractor & supervisor
        await NotificationService.instance.showLocalAlert(
          title: '🚨 SITE EMERGENCY: ${targetSite.name}',
          body: 'CRITICAL HAZARD: $hazard reported. Immediate action required! Tap to call.',
          payload: 'emergency_alert',
        );
      } else if (type == 'site_switch') {
        await _toolExecutor.switchSite(siteName: action['site_name'] ?? 'Site B');
      } else if (type == 'fetch') {
        final what = action['what'];
        if (what == 'drawing') {
          await _toolExecutor.fetchDrawing(siteId: targetSite.id);
        } else {
          await _toolExecutor.fetchReport(siteId: targetSite.id, period: 'Daily');
        }
      } else if (type == 'call') {
        final phone = action['phone'] ?? '+919876543210';
        await NativeDeviceService.instance.makePhoneCall(phone);
      }
    }

    // Always ensure captured photo gets logged to site progress updates
    if (mediaUrl != null && !aiResult.actions.any((a) => a['type'] == 'progress')) {
      await _toolExecutor.logProgress(
        siteId: targetSite.id,
        milestone: 'Site Photo',
        description: content,
        percentage: targetSite.progressPercentage,
        photoUrl: mediaUrl,
        supervisorId: _currentUser?.id,
      );
    }

    // 3. Post structured confirmation response in chat
    final confirmMsg = ChatMessageModel(
      id: 'msg_${_uuid.v4()}',
      siteId: targetSite.id,
      senderId: 'system_ai',
      messageType: 'system',
      content: aiResult.confirmation,
      aiProcessed: true,
      synced: true,
      createdAt: DateTime.now().toIso8601String(),
    );

    await _localDb.insert('chat_messages', confirmMsg.toMap());
    _chatMessages.add(confirmMsg);

    // Refresh site data & portfolio sites
    await loadSiteData();
    await loadSites();

    _isProcessingVoice = false;
    notifyListeners();
  }

  // Direct exact site logging methods
  Future<void> addMaterialDirect({
    required String siteId,
    required String item,
    required double quantity,
    required String unit,
    required double cost,
    required String supplier,
    String action = 'received',
  }) async {
    await _toolExecutor.logMaterial(
      siteId: siteId,
      item: item,
      quantity: quantity,
      unit: unit,
      action: action,
      cost: cost,
      supplier: supplier,
      supervisorId: _currentUser?.id,
    );
    await loadSiteData();
    await loadSites();
    notifyListeners();
  }

  Future<void> addLabourDirect({
    required String siteId,
    required String trade,
    required int count,
    required double wageRate,
  }) async {
    await _toolExecutor.logLabour(
      siteId: siteId,
      trade: trade,
      count: count,
      wageRate: wageRate,
      supervisorId: _currentUser?.id,
    );
    await loadSiteData();
    await loadSites();
    notifyListeners();
  }

  Future<void> addExpenseDirect({
    required String siteId,
    required String payee,
    required double amount,
    required String category,
    String description = '',
  }) async {
    await _toolExecutor.logExpense(
      siteId: siteId,
      payee: payee,
      amount: amount,
      category: category,
      description: description,
      supervisorId: _currentUser?.id,
    );
    await loadSiteData();
    await loadSites();
    notifyListeners();
  }

  Future<void> addProgressDirect({
    required String siteId,
    required String milestone,
    required String description,
    required int percentage,
    String? photoUrl,
  }) async {
    await _toolExecutor.logProgress(
      siteId: siteId,
      milestone: milestone,
      description: description,
      percentage: percentage,
      photoUrl: photoUrl,
      supervisorId: _currentUser?.id,
    );
    await loadSiteData();
    notifyListeners();
  }

  Future<void> addInspectionPhotoDirect({
    required String siteId,
    String? photoUrl,
    String? photoPath,
    String label = 'Site Inspection',
    String? title,
    String description = 'Visual inspection recorded.',
    String? notes,
    bool isHazard = false,
  }) async {
    final finalUrl = photoUrl ?? photoPath ?? '';
    final finalLabel = title ?? label;
    final finalNotes = notes ?? description;
    final site = _sites.firstWhere((s) => s.id == siteId, orElse: () => _currentSite ?? _sites.first);
    await _toolExecutor.logProgress(
      siteId: siteId,
      milestone: isHazard ? '🚨 Hazard: $finalLabel' : 'Inspection: $finalLabel',
      description: finalNotes,
      percentage: site.progressPercentage,
      photoUrl: finalUrl,
      supervisorId: _currentUser?.id,
    );
    final chatMsg = ChatMessageModel(
      id: 'msg_${_uuid.v4()}',
      siteId: siteId,
      senderId: _currentUser?.id ?? 'user_supervisor_1',
      messageType: 'photo',
      content: '📷 Inspection Photo: $finalLabel\n$finalNotes',
      mediaUrl: finalUrl,
      aiProcessed: true,
      synced: true,
      createdAt: DateTime.now().toIso8601String(),
    );
    await _localDb.insert('chat_messages', chatMsg.toMap());
    _chatMessages.add(chatMsg);
    await loadSiteData();
    notifyListeners();
  }

  // Create new site
  Future<void> createSite({
    required String name,
    required String type,
    required String address,
    required double latitude,
    required double longitude,
    required double budget,
    required String startDate,
    required String targetDate,
  }) async {
    final newSite = SiteModel(
      id: 'site_${_uuid.v4()}',
      contractorId: _currentUser?.id ?? 'user_contractor_1',
      name: name,
      type: type,
      address: address,
      latitude: latitude,
      longitude: longitude,
      geofenceRadius: 150,
      budget: budget,
      startDate: startDate,
      targetDate: targetDate,
      status: 'active',
      progressPercentage: 0,
    );

    await _localDb.insert('sites', newSite.toMap());
    await _localDb.createDefaultStagesForSite(
      siteId: newSite.id,
      projectType: type,
      startDate: startDate,
      targetDate: targetDate,
    );
    await loadSites();
    selectSite(newSite);
  }

  Future<void> updateStageProgressDirect({
    required String siteId,
    required String stageName,
    required int percentage,
    String source = 'manual',
    String? photoUrl,
    String? evidence,
  }) async {
    await _toolExecutor.updateStageProgress(
      siteId: siteId,
      stageName: stageName,
      percentage: percentage,
      source: source,
      evidence: evidence,
      photoUrl: photoUrl,
      supervisorId: _currentUser?.id,
    );
    await loadSites();
    await loadSiteData();
    notifyListeners();
  }

  Future<void> addDelayDirect({
    required String siteId,
    required String category,
    required String reason,
    String? stageName,
    int delayDays = 1,
    double costImpact = 3500.0,
  }) async {
    await _toolExecutor.logDelay(
      siteId: siteId,
      category: category,
      reason: reason,
      stageName: stageName,
      delayDays: delayDays,
      estimatedCostImpact: costImpact,
    );
    await loadSiteData();
    notifyListeners();
  }

  Future<void> addTask({
    required String siteId,
    required String title,
    required String date,
    String time = '09:00 AM',
    double effortHours = 8.0,
    String assignedTrade = 'helper',
    String? notes,
  }) async {
    await _toolExecutor.logTask(
      siteId: siteId,
      title: title,
      date: date,
      time: time,
      effortHours: effortHours,
      assignedTrade: assignedTrade,
      notes: notes,
    );
    await loadSiteData();
    notifyListeners();
  }

  Future<void> toggleTaskStatus(SiteTaskModel task) async {
    final nextStatus = !task.isCompleted;
    await _localDb.update('site_tasks', {
      'is_completed': nextStatus ? 1 : 0,
      'status': nextStatus ? 'completed' : 'pending',
    }, where: 'id = ?', whereArgs: [task.id]);
    await loadSiteData();
    notifyListeners();
  }

  // Site Financials & Spend Calculations
  double getSiteTotalSpend(String siteId) {
    double total = 0.0;
    for (final exp in _expenses.where((e) => e.siteId == siteId)) {
      total += exp.amount;
    }
    for (final mat in _materials.where((m) => m.siteId == siteId)) {
      total += mat.cost;
    }
    for (final lab in _labour.where((l) => l.siteId == siteId)) {
      total += (lab.count * lab.wageRate);
    }
    return total;
  }

  double getSiteRemainingBudget(SiteModel site) {
    return site.budget - getSiteTotalSpend(site.id);
  }

  bool isSiteOverBudget(SiteModel site) {
    return getSiteTotalSpend(site.id) > site.budget;
  }

  double getSiteBudgetOverrun(SiteModel site) {
    final diff = getSiteTotalSpend(site.id) - site.budget;
    return diff > 0 ? diff : 0.0;
  }

  // Toggle activity completion (Checkbox marks 100% and increases project overall progress)
  Future<void> toggleActivityCompletion(SiteStageModel stage) async {
    final bool willComplete = !stage.isCompleted;
    final int nextPercent = willComplete ? 100 : 0;
    final String nextStatus = willComplete ? 'completed' : 'not_started';
    final now = DateTime.now().toIso8601String().split('T')[0];

    await _localDb.update('site_stages', {
      'completion_percent': nextPercent,
      'status': nextStatus,
      'actual_end_date': willComplete ? now : null,
      'updated_at': DateTime.now().toIso8601String(),
    }, where: 'id = ?', whereArgs: [stage.id]);

    // Recalculate overall site progress: Σ (stage.completion * weightage) / 100
    final allStages = await _localDb.query('site_stages', where: 'site_id = ?', whereArgs: [stage.siteId]);
    double weightedSum = 0.0;
    for (final s in allStages) {
      final comp = (s['completion_percent'] as num?)?.toDouble() ?? 0.0;
      final weight = (s['weightage_percent'] as num?)?.toDouble() ?? 10.0;
      weightedSum += (comp * weight);
    }
    final int overallPercent = (weightedSum / 100.0).round().clamp(0, 100);

    await _localDb.update('sites', {
      'progress_percentage': overallPercent,
    }, where: 'id = ?', whereArgs: [stage.siteId]);

    // Record progress event
    final event = ProgressEventModel(
      id: 'pe_${_uuid.v4()}',
      siteId: stage.siteId,
      stageId: stage.id,
      stageName: stage.stageName,
      percentBefore: stage.completionPercent,
      percentAfter: nextPercent,
      source: 'manual',
      evidence: willComplete ? 'Activity marked completed by supervisor' : 'Activity status reset by supervisor',
      loggedBy: _currentUser?.id ?? 'user_supervisor_1',
      createdAt: DateTime.now().toIso8601String(),
    );
    await _localDb.insert('progress_events', event.toMap());

    await loadSites();
    await loadSiteData();
    notifyListeners();
  }

  // Update activity details
  Future<void> updateActivity({
    required String stageId,
    required String siteId,
    required int completionPercent,
    required String status,
    String? assignedTo,
    String? plannedEndDate,
  }) async {
    final now = DateTime.now().toIso8601String().split('T')[0];
    final Map<String, dynamic> updateMap = {
      'completion_percent': completionPercent,
      'status': status,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (assignedTo != null) updateMap['assigned_to'] = assignedTo;
    if (plannedEndDate != null) updateMap['planned_end_date'] = plannedEndDate;
    if (completionPercent >= 100) {
      updateMap['status'] = 'completed';
      updateMap['actual_end_date'] = now;
    }

    await _localDb.update('site_stages', updateMap, where: 'id = ?', whereArgs: [stageId]);

    // Recalculate overall site progress
    final allStages = await _localDb.query('site_stages', where: 'site_id = ?', whereArgs: [siteId]);
    double weightedSum = 0.0;
    for (final s in allStages) {
      final comp = (s['completion_percent'] as num?)?.toDouble() ?? 0.0;
      final weight = (s['weightage_percent'] as num?)?.toDouble() ?? 10.0;
      weightedSum += (comp * weight);
    }
    final int overallPercent = (weightedSum / 100.0).round().clamp(0, 100);

    await _localDb.update('sites', {
      'progress_percentage': overallPercent,
    }, where: 'id = ?', whereArgs: [siteId]);

    await loadSites();
    await loadSiteData();
    notifyListeners();
  }

  // Add custom activity
  Future<void> addCustomActivity({
    required String siteId,
    required String stageName,
    required double weightagePercent,
    required String plannedEndDate,
    String? assignedTo,
  }) async {
    final existingStages = await _localDb.query('site_stages', where: 'site_id = ?', whereArgs: [siteId]);
    final stageOrder = existingStages.length + 1;
    final now = DateTime.now().toIso8601String().split('T')[0];

    final newStage = SiteStageModel(
      id: 'stg_${siteId}_${DateTime.now().millisecondsSinceEpoch}',
      siteId: siteId,
      stageName: stageName,
      stageOrder: stageOrder,
      weightagePercent: weightagePercent,
      plannedStartDate: now,
      plannedEndDate: plannedEndDate,
      completionPercent: 0,
      status: 'not_started',
      assignedTo: assignedTo ?? 'Vikram Malhotra',
      updatedAt: DateTime.now().toIso8601String(),
    );

    await _localDb.insert('site_stages', newStage.toMap());
    await loadSiteData();
    notifyListeners();
  }

  // Add daily update
  Future<void> addDailyUpdate({
    required String siteId,
    required String stageId,
    required int todayCompletionPercent,
    required bool isCompleted,
    double? expenseToday,
    String? materialsUsed,
    int? workerCount,
    String? delayReason,
    int? estimatedDelayDays,
    double? additionalCost,
    String? notes,
    String? photoPath,
  }) async {
    final now = DateTime.now().toIso8601String().split('T')[0];
    final stageRows = await _localDb.query('site_stages', where: 'id = ?', whereArgs: [stageId]);
    String stageName = 'Construction Activity';
    int prevPercent = 0;
    if (stageRows.isNotEmpty) {
      stageName = stageRows.first['stage_name'] as String;
      prevPercent = (stageRows.first['completion_percent'] as num?)?.toInt() ?? 0;
    }

    final finalPercent = isCompleted ? 100 : todayCompletionPercent.clamp(0, 100);
    final String nextStatus = isCompleted
        ? 'completed'
        : (delayReason != null && delayReason.trim().isNotEmpty
            ? 'delayed'
            : (finalPercent > 0 ? 'in_progress' : 'not_started'));

    // 1. Update activity/stage
    await _localDb.update('site_stages', {
      'completion_percent': finalPercent,
      'status': nextStatus,
      'actual_end_date': isCompleted ? now : null,
      'updated_at': DateTime.now().toIso8601String(),
    }, where: 'id = ?', whereArgs: [stageId]);

    // 2. Recalculate overall site progress
    final allStages = await _localDb.query('site_stages', where: 'site_id = ?', whereArgs: [siteId]);
    double weightedSum = 0.0;
    for (final s in allStages) {
      final comp = (s['completion_percent'] as num?)?.toDouble() ?? 0.0;
      final weight = (s['weightage_percent'] as num?)?.toDouble() ?? 10.0;
      weightedSum += (comp * weight);
    }
    final int overallPercent = (weightedSum / 100.0).round().clamp(0, 100);

    // 3. Update expense if provided
    if (expenseToday != null && expenseToday > 0) {
      final expense = ExpenseModel(
        id: 'exp_${_uuid.v4()}',
        siteId: siteId,
        date: now,
        category: 'site',
        payee: 'Daily Work Expense ($stageName)',
        amount: expenseToday,
        description: notes ?? 'Daily update expense',
        supervisorId: _currentUser?.id ?? 'user_supervisor_1',
      );
      await _localDb.insert('expenses', expense.toMap());
    }

    // 4. Update material if provided
    if (materialsUsed != null && materialsUsed.trim().isNotEmpty) {
      final mat = MaterialModel(
        id: 'mat_${_uuid.v4()}',
        siteId: siteId,
        date: now,
        item: materialsUsed.trim(),
        quantity: 1,
        unit: 'batch',
        action: 'used',
        cost: 0,
        supplier: 'On-site stock',
        supervisorId: _currentUser?.id ?? 'user_supervisor_1',
      );
      await _localDb.insert('materials', mat.toMap());
    }

    // 5. Update labour if provided
    if (workerCount != null && workerCount > 0) {
      final lab = LabourAttendanceModel(
        id: 'lab_${_uuid.v4()}',
        siteId: siteId,
        date: now,
        trade: 'workers',
        count: workerCount,
        wageRate: 800,
        supervisorId: _currentUser?.id ?? 'user_supervisor_1',
      );
      await _localDb.insert('labour_attendance', lab.toMap());
    }

    // 6. Update delay if provided
    if (delayReason != null && delayReason.trim().isNotEmpty) {
      final delay = DelayModel(
        id: 'dly_${_uuid.v4()}',
        siteId: siteId,
        stageId: stageId,
        stageName: stageName,
        reason: delayReason.trim(),
        category: 'other',
        delayDays: estimatedDelayDays ?? 1,
        evidenceMessage: notes,
        estimatedCostImpact: additionalCost ?? 0.0,
        status: 'open',
        createdAt: DateTime.now().toIso8601String(),
      );
      await _localDb.insert('delays', delay.toMap());
    }

    // 7. Update progress_events history
    final event = ProgressEventModel(
      id: 'pe_${_uuid.v4()}',
      siteId: siteId,
      stageId: stageId,
      stageName: stageName,
      percentBefore: prevPercent,
      percentAfter: finalPercent,
      source: photoPath != null ? 'photo' : 'manual',
      evidence: notes ?? '$stageName progress updated to $finalPercent%',
      photoUrl: photoPath,
      loggedBy: _currentUser?.id ?? 'user_supervisor_1',
      createdAt: DateTime.now().toIso8601String(),
    );
    await _localDb.insert('progress_events', event.toMap());

    // 8. Update progress_updates for milestone history
    final progUpdate = ProgressUpdateModel(
      id: 'prog_${_uuid.v4()}',
      siteId: siteId,
      date: now,
      milestone: stageName,
      description: notes ?? '$stageName reached $finalPercent%',
      photoUrl: photoPath,
      percentage: overallPercent,
      supervisorId: _currentUser?.id ?? 'user_supervisor_1',
    );
    await _localDb.insert('progress_updates', progUpdate.toMap());

    // 9. Save daily snapshot
    final snapshot = SiteDailySnapshotModel(
      id: 'snp_${_uuid.v4()}',
      siteId: siteId,
      date: now,
      overallProgress: overallPercent.toDouble(),
      activeWorkers: workerCount ?? 0,
      daySpend: expenseToday ?? 0.0,
      delayedStagesCount: (delayReason != null && delayReason.isNotEmpty) ? 1 : 0,
      createdAt: DateTime.now().toIso8601String(),
    );
    await _localDb.insert('site_daily_snapshots', snapshot.toMap());

    // 10. Update site record
    await _localDb.update('sites', {
      'progress_percentage': overallPercent,
      'today_spend': expenseToday ?? 0.0,
      'today_workers': workerCount ?? 0,
    }, where: 'id = ?', whereArgs: [siteId]);

    // 11. If photo attached, save inspection photo
    if (photoPath != null && photoPath.isNotEmpty) {
      await addInspectionPhotoDirect(
        siteId: siteId,
        photoPath: photoPath,
        title: '$stageName Update ($finalPercent%)',
        notes: notes ?? 'Progress update photo',
      );
    }

    await loadSites();
    await loadSiteData();
    notifyListeners();
  }

  // Add Subcontractor
  Future<void> addSubcontractor({
    required String name,
    required String trade,
    required String phone,
    required double contractAmount,
  }) async {
    if (_currentSite == null) return;
    final sub = SubcontractorModel(
      id: 'sub_${_uuid.v4()}',
      name: name,
      trade: trade,
      phone: phone,
      siteId: _currentSite!.id,
      contractAmount: contractAmount,
    );
    await _localDb.insert('subcontractors', sub.toMap());
    await loadSiteData();
  }

  // Upload Drawing
  Future<void> uploadDrawing({
    required String name,
    required String fileUrl,
  }) async {
    if (_currentSite == null) return;
    final ver = 'v${_drawings.length + 1}';
    final drawing = DrawingModel(
      id: 'drw_${_uuid.v4()}',
      siteId: _currentSite!.id,
      name: name,
      version: ver,
      fileUrl: fileUrl,
      uploadedBy: _currentUser?.id ?? 'user_contractor_1',
      uploadedAt: DateTime.now().toIso8601String(),
    );

    await _localDb.insert('drawings', drawing.toMap());
    await loadSiteData();
  }

  // Mark Subcontractor Payment Paid
  Future<void> markSubcontractorPaid(SubcontractorModel sub, double amount) async {
    final updatedPaid = sub.paidAmount + amount;
    await _localDb.update('subcontractors', {'paid_amount': updatedPaid}, where: 'id = ?', whereArgs: [sub.id]);

    final payment = PaymentModel(
      id: 'pay_${_uuid.v4()}',
      siteId: sub.siteId,
      type: 'paid',
      party: sub.name,
      amount: amount,
      date: DateTime.now().toIso8601String().split('T')[0],
      description: 'Subcontractor settlement for ${sub.trade}',
      supervisorId: _currentUser?.id ?? 'user_contractor_1',
      synced: false,
    );

    await _localDb.insert('payments', payment.toMap());
    await _sync.addPendingAction('payment', payment.toMap());
    await loadSiteData();
  }

  // Add Payment with optional Invoice Screenshot
  Future<void> addPaymentWithInvoice({
    required String siteId,
    required String type, // 'received' or 'paid'
    required String party,
    required double amount,
    required String description,
    String? invoicePath,
  }) async {
    final payment = PaymentModel(
      id: 'pay_${_uuid.v4()}',
      siteId: siteId,
      type: type,
      party: party,
      amount: amount,
      date: DateTime.now().toIso8601String().split('T')[0],
      description: description,
      supervisorId: _currentUser?.id ?? 'user_contractor_1',
      invoiceUrl: invoicePath,
      synced: false,
    );

    await _localDb.insert('payments', payment.toMap());
    await _sync.addPendingAction('payment', payment.toMap());
    await loadSiteData();
    notifyListeners();
  }

  // Reset database to standard clean test data
  Future<void> resetToCleanTestData() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _localDb.resetToStandardSeedData();
      await loadSites();
      if (_sites.isNotEmpty) {
        _currentSite = _sites.first;
      }
      await loadSiteData();
    } catch (e) {
      debugPrint('[AppState] Error during reset to clean test data: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Manual trigger to sync offline queue
  Future<int> syncNow() async {
    final count = await _sync.processQueue();
    await loadSiteData();
    return count;
  }
}
