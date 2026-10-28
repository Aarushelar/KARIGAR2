import 'package:uuid/uuid.dart';
import '../models/app_models.dart';
import 'local_db_service.dart';
import 'sync_service.dart';

class ToolExecutor {
  final LocalDbService _localDb = LocalDbService.instance;
  final SyncService _sync = SyncService.instance;
  final Uuid _uuid = const Uuid();

  // Callbacks for UI updates
  Function(String siteName)? onSiteSwitchRequested;
  Function(String message)? onConfirmationMessage;
  Function(DrawingModel drawing)? onDrawingFetched;
  Function(String reportSummary)? onReportFetched;

  ToolExecutor({
    this.onSiteSwitchRequested,
    this.onConfirmationMessage,
    this.onDrawingFetched,
    this.onReportFetched,
  });

  // 1. logLabour
  Future<void> logLabour({
    required String siteId,
    required String trade,
    required int count,
    double? wageRate,
    String? supervisorId,
  }) async {
    final now = DateTime.now().toIso8601String().split('T')[0];
    final record = LabourAttendanceModel(
      id: 'lab_${_uuid.v4()}',
      siteId: siteId,
      date: now,
      trade: trade,
      count: count,
      wageRate: wageRate ?? (trade.toLowerCase().contains('mistri') ? 900.0 : 550.0),
      supervisorId: supervisorId ?? 'user_supervisor_1',
      synced: false,
    );

    await _localDb.insert('labour_attendance', record.toMap());
    await _sync.addPendingAction('labour', record.toMap());
  }

  // 2. logMaterial
  Future<void> logMaterial({
    required String siteId,
    required String item,
    required double quantity,
    required String unit,
    required String action,
    double? cost,
    String? supplier,
    String? supervisorId,
  }) async {
    final now = DateTime.now().toIso8601String().split('T')[0];
    final computedCost = cost ?? (item.toLowerCase().contains('cement') ? quantity * 380.0 : (item.toLowerCase().contains('steel') ? quantity * 65.0 : 1500.0));
    final record = MaterialModel(
      id: 'mat_${_uuid.v4()}',
      siteId: siteId,
      date: now,
      item: item,
      quantity: quantity,
      unit: unit,
      action: action,
      cost: computedCost,
      supplier: supplier ?? 'Local Depot',
      supervisorId: supervisorId ?? 'user_supervisor_1',
      synced: false,
    );

    await _localDb.insert('materials', record.toMap());
    await _sync.addPendingAction('material', record.toMap());
  }

  // 3. logExpense
  Future<void> logExpense({
    required String siteId,
    required String payee,
    required double amount,
    required String category,
    String? description,
    String? supervisorId,
  }) async {
    final now = DateTime.now().toIso8601String().split('T')[0];
    final record = ExpenseModel(
      id: 'exp_${_uuid.v4()}',
      siteId: siteId,
      date: now,
      category: category,
      payee: payee,
      amount: amount,
      description: description ?? 'Site expense',
      supervisorId: supervisorId ?? 'user_supervisor_1',
      synced: false,
    );

    await _localDb.insert('expenses', record.toMap());
    await _sync.addPendingAction('expense', record.toMap());
  }

  // 4. logProgress
  Future<void> logProgress({
    required String siteId,
    required String milestone,
    required String description,
    required int percentage,
    String? photoUrl,
    String? supervisorId,
  }) async {
    final now = DateTime.now().toIso8601String().split('T')[0];
    final record = ProgressUpdateModel(
      id: 'prog_${_uuid.v4()}',
      siteId: siteId,
      date: now,
      milestone: milestone,
      description: description,
      photoUrl: photoUrl,
      percentage: percentage,
      supervisorId: supervisorId ?? 'user_supervisor_1',
      synced: false,
    );

    await _localDb.insert('progress_updates', record.toMap());
    await _sync.addPendingAction('progress', record.toMap());
  }

  // 4B. updateStageProgress with Automated Implicit Completion & Overall % Engine
  Future<void> updateStageProgress({
    required String siteId,
    required String stageName,
    required int percentage,
    String source = 'voice',
    String? evidence,
    String? photoUrl,
    String? supervisorId,
  }) async {
    final now = DateTime.now().toIso8601String().split('T')[0];
    final stageRows = await _localDb.query(
      'site_stages',
      where: 'site_id = ?',
      whereArgs: [siteId],
      orderBy: 'stage_order ASC',
    );

    if (stageRows.isEmpty) {
      await _localDb.createDefaultStagesForSite(
        siteId: siteId,
        projectType: 'residential',
        startDate: now,
        targetDate: '2027-03-31',
      );
    }

    final updatedStageRows = await _localDb.query(
      'site_stages',
      where: 'site_id = ?',
      whereArgs: [siteId],
      orderBy: 'stage_order ASC',
    );

    Map<String, dynamic>? targetStage;
    for (final s in updatedStageRows) {
      final sName = (s['stage_name'] as String).toLowerCase();
      if (sName.contains(stageName.toLowerCase()) || stageName.toLowerCase().contains(sName.split(' ').first.toLowerCase())) {
        targetStage = s;
        break;
      }
    }
    targetStage ??= updatedStageRows.firstWhere(
      (s) => s['status'] == 'in_progress',
      orElse: () => updatedStageRows.first,
    );

    final stageId = targetStage['id'] as String;
    final int targetOrder = (targetStage['stage_order'] as num?)?.toInt() ?? 1;
    final int percentBefore = (targetStage['completion_percent'] as num?)?.toInt() ?? 0;
    final int percentAfter = percentage.clamp(0, 100);
    final String newStatus = percentAfter >= 100 ? 'completed' : 'in_progress';

    // 1. Update target stage
    await _localDb.update('site_stages', {
      'completion_percent': percentAfter,
      'status': newStatus,
      'actual_start_date': targetStage['actual_start_date'] ?? now,
      'actual_end_date': percentAfter >= 100 ? now : null,
      'updated_at': DateTime.now().toIso8601String(),
    }, where: 'id = ?', whereArgs: [stageId]);

    // 2. Implicit completion: auto-mark earlier stages completed
    if (percentAfter > 0) {
      for (final prevStage in updatedStageRows) {
        final prevOrder = (prevStage['stage_order'] as num?)?.toInt() ?? 1;
        if (prevOrder < targetOrder && (prevStage['status'] != 'completed' || (prevStage['completion_percent'] as int) < 100)) {
          await _localDb.update('site_stages', {
            'completion_percent': 100,
            'status': 'completed',
            'actual_end_date': now,
            'updated_at': DateTime.now().toIso8601String(),
          }, where: 'id = ?', whereArgs: [prevStage['id']]);

          await _localDb.insert('progress_events', {
            'id': 'pe_${_uuid.v4()}',
            'site_id': siteId,
            'stage_id': prevStage['id'],
            'stage_name': prevStage['stage_name'],
            'percent_before': prevStage['completion_percent'],
            'percent_after': 100,
            'source': 'implicit',
            'evidence': 'Automatically marked completed as subsequent stage "$stageName" started',
            'photo_url': null,
            'logged_by': supervisorId ?? 'system_ai',
            'created_at': DateTime.now().toIso8601String(),
          });
        }
      }
    }

    // 3. Log progress event
    final event = ProgressEventModel(
      id: 'pe_${_uuid.v4()}',
      siteId: siteId,
      stageId: stageId,
      stageName: targetStage['stage_name'] as String,
      percentBefore: percentBefore,
      percentAfter: percentAfter,
      source: source,
      evidence: evidence,
      photoUrl: photoUrl,
      loggedBy: supervisorId ?? 'user_supervisor_1',
      createdAt: DateTime.now().toIso8601String(),
    );
    await _localDb.insert('progress_events', event.toMap());
    await _sync.addPendingAction('progress_event', event.toMap());

    // 4. Overall % Calculation Engine: Σ (stage_completion × weightage) / 100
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

    // Also update progress_updates for history
    await logProgress(
      siteId: siteId,
      milestone: targetStage['stage_name'] as String,
      description: evidence ?? '${targetStage["stage_name"]} reached $percentAfter%',
      percentage: overallPercent,
      photoUrl: photoUrl,
      supervisorId: supervisorId,
    );
  }

  // 4C. logDelay
  Future<void> logDelay({
    required String siteId,
    required String category,
    required String reason,
    String? stageName,
    int delayDays = 1,
    String? evidence,
    double estimatedCostImpact = 3500.0,
  }) async {
    final stageRows = await _localDb.query('site_stages', where: 'site_id = ?', whereArgs: [siteId]);
    String stageId = 'stg_1_3';
    String stgName = stageName ?? 'Current Construction Stage';

    if (stageRows.isNotEmpty) {
      final active = stageRows.firstWhere((s) => s['status'] == 'in_progress', orElse: () => stageRows.first);
      stageId = active['id'] as String;
      stgName = active['stage_name'] as String;
      await _localDb.update('site_stages', {'status': 'delayed'}, where: 'id = ?', whereArgs: [stageId]);
    }

    final delay = DelayModel(
      id: 'dly_${_uuid.v4()}',
      siteId: siteId,
      stageId: stageId,
      stageName: stgName,
      reason: reason,
      category: category,
      delayDays: delayDays,
      evidenceMessage: evidence,
      estimatedCostImpact: estimatedCostImpact,
      status: 'open',
      createdAt: DateTime.now().toIso8601String(),
    );

    await _localDb.insert('delays', delay.toMap());
    await _sync.addPendingAction('delay', delay.toMap());

    // Insert alert for contractor
    await logIssue(
      siteId: siteId,
      description: '⚠️ DELAY ALERT ($category): $reason in $stgName. Estimated delay: $delayDays days.',
      severity: 'high',
    );
  }

  // 4D. logTask (Contractor Work Assignment & Checklist)
  Future<void> logTask({
    required String siteId,
    required String title,
    required String date,
    String time = '09:00 AM',
    double effortHours = 8.0,
    String assignedTrade = 'helper',
    String? notes,
  }) async {
    final task = SiteTaskModel(
      id: 'task_${_uuid.v4()}',
      siteId: siteId,
      title: title,
      date: date,
      time: time,
      effortHours: effortHours,
      assignedTrade: assignedTrade,
      status: 'pending',
      isCompleted: false,
      notes: notes,
      createdAt: DateTime.now().toIso8601String(),
    );

    await _localDb.insert('site_tasks', task.toMap());
  }

  // 5. logSubcontractorTask
  Future<void> logSubcontractorTask({
    required String siteId,
    required String name,
    required String task,
    required String status,
    String? supervisorId,
  }) async {
    final now = DateTime.now().toIso8601String().split('T')[0];
    // Find or create subcontractor
    final subRows = await _localDb.query('subcontractors', where: 'site_id = ?', whereArgs: [siteId]);
    String subId = 'sub_1';
    if (subRows.isNotEmpty) {
      subId = subRows.first['id'] as String;
    }

    final record = SubcontractorTaskModel(
      id: 'task_${_uuid.v4()}',
      subcontractorId: subId,
      siteId: siteId,
      date: now,
      taskDescription: '$name: $task',
      status: status,
      supervisorId: supervisorId ?? 'user_supervisor_1',
      synced: false,
    );

    await _localDb.insert('subcontractor_tasks', record.toMap());
    await _sync.addPendingAction('subcontractor_task', record.toMap());
  }

  // 6. logPayment
  Future<void> logPayment({
    required String siteId,
    required String party,
    required double amount,
    required String direction,
    String? supervisorId,
  }) async {
    final now = DateTime.now().toIso8601String().split('T')[0];
    final record = PaymentModel(
      id: 'pay_${_uuid.v4()}',
      siteId: siteId,
      type: direction,
      party: party,
      amount: amount,
      date: now,
      description: 'Logged via voice chat',
      supervisorId: supervisorId ?? 'user_supervisor_1',
      synced: false,
    );

    await _localDb.insert('payments', record.toMap());
    await _sync.addPendingAction('payment', record.toMap());
  }

  // 7. logRequirement
  Future<void> logRequirement({
    required String siteId,
    required String description,
    required double budget,
    String? deadline,
  }) async {
    final record = CustomerRequirementModel(
      id: 'req_${_uuid.v4()}',
      siteId: siteId,
      clientId: 'user_client_1',
      requirement: description,
      budget: budget,
      deadline: deadline ?? '2026-11-30',
      status: 'pending',
    );

    await _localDb.insert('customer_requirements', record.toMap());
    await _sync.addPendingAction('requirement', record.toMap());
  }

  // 8. logIssue
  Future<void> logIssue({
    required String siteId,
    required String description,
    required String severity,
  }) async {
    final now = DateTime.now().toIso8601String();
    final alert = AlertModel(
      id: 'alt_${_uuid.v4()}',
      siteId: siteId,
      type: 'issue',
      message: description,
      severity: severity,
      isRead: false,
      createdAt: now,
    );

    await _localDb.insert('alerts', alert.toMap());
  }

  // 9. switchSite
  Future<void> switchSite({required String siteName}) async {
    if (onSiteSwitchRequested != null) {
      onSiteSwitchRequested!(siteName);
    }
  }

  // 10. fetchDrawing
  Future<void> fetchDrawing({required String siteId}) async {
    final drawings = await _localDb.query(
      'drawings',
      where: 'site_id = ?',
      whereArgs: [siteId],
      orderBy: 'uploaded_at DESC',
    );

    if (drawings.isNotEmpty && onDrawingFetched != null) {
      onDrawingFetched!(DrawingModel.fromMap(drawings.first));
    }
  }

  // 11. fetchReport
  Future<void> fetchReport({required String siteId, String? period}) async {
    final labours = await _localDb.query('labour_attendance', where: 'site_id = ?', whereArgs: [siteId]);
    final materials = await _localDb.query('materials', where: 'site_id = ?', whereArgs: [siteId]);
    final expenses = await _localDb.query('expenses', where: 'site_id = ?', whereArgs: [siteId]);

    int totalWorkers = labours.fold(0, (sum, l) => sum + (l['count'] as int? ?? 0));
    double totalExp = expenses.fold(0.0, (sum, e) => sum + ((e['amount'] as num?)?.toDouble() ?? 0.0));
    double totalMat = materials.fold(0.0, (sum, m) => sum + ((m['cost'] as num?)?.toDouble() ?? 0.0));

    final summary = '📊 ${period ?? "Daily"} Report:\n• Total Workers: $totalWorkers\n• Material Cost: ₹$totalMat\n• Other Expenses: ₹$totalExp\n• Total Spend: ₹${totalMat + totalExp}';
    if (onReportFetched != null) {
      onReportFetched!(summary);
    }
  }

  // 12. callContractor
  Future<void> callContractor({required String siteId}) async {
    if (onConfirmationMessage != null) {
      onConfirmationMessage!('📞 Calling Contractor Vikram Malhotra (+91 98765 43210)...');
    }
  }

  // 13. sendPhoto
  Future<void> sendPhoto({required String siteId, required String photoUrl}) async {
    final now = DateTime.now().toIso8601String();
    final msg = ChatMessageModel(
      id: 'msg_${_uuid.v4()}',
      siteId: siteId,
      senderId: 'user_supervisor_1',
      messageType: 'photo',
      content: 'Site photo uploaded',
      mediaUrl: photoUrl,
      aiProcessed: true,
      synced: false,
      createdAt: now,
    );

    await _localDb.insert('chat_messages', msg.toMap());
    await _sync.addPendingAction('chat', msg.toMap());
  }

  // 14. sendConfirmation
  Future<void> sendConfirmation({required String message}) async {
    if (onConfirmationMessage != null) {
      onConfirmationMessage!(message);
    }
  }
}
