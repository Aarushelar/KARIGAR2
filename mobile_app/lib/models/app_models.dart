import 'dart:convert';

enum UserRole { supervisor, contractor }
enum SyncStatus { online, syncing, offline }

class UserModel {
  final String id;
  final String phone;
  final String name;
  final UserRole role;
  final String language;

  UserModel({
    required this.id,
    required this.phone,
    required this.name,
    required this.role,
    this.language = 'hinglish',
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      phone: map['phone'] ?? '',
      name: map['name'] ?? '',
      role: _parseRole(map['role']),
      language: map['language'] ?? 'hinglish',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'phone': phone,
      'name': name,
      'role': role.name,
      'language': language,
    };
  }

  static UserRole _parseRole(dynamic role) {
    if (role == 'contractor') return UserRole.contractor;
    return UserRole.supervisor;
  }
}

class SiteModel {
  final String id;
  final String contractorId;
  final String name;
  final String type; // residential, commercial, renovation
  final String address;
  final double latitude;
  final double longitude;
  final int geofenceRadius; // default 150m
  final double budget;
  final String startDate;
  final String targetDate;
  final String status;
  final int progressPercentage;
  final double todaySpend;
  final int todayWorkers;
  final String health; // green, yellow, red

  SiteModel({
    required this.id,
    required this.contractorId,
    required this.name,
    required this.type,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.geofenceRadius = 150,
    required this.budget,
    required this.startDate,
    required this.targetDate,
    this.status = 'active',
    this.progressPercentage = 0,
    this.todaySpend = 0.0,
    this.todayWorkers = 0,
    this.health = 'green',
  });

  factory SiteModel.fromMap(Map<String, dynamic> map) {
    return SiteModel(
      id: map['id'] ?? '',
      contractorId: map['contractor_id'] ?? '',
      name: map['name'] ?? '',
      type: map['type'] ?? 'residential',
      address: map['address'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 28.4595,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 77.0266,
      geofenceRadius: (map['geofence_radius'] as num?)?.toInt() ?? 150,
      budget: (map['budget'] as num?)?.toDouble() ?? 0.0,
      startDate: map['start_date'] ?? '',
      targetDate: map['target_date'] ?? '',
      status: map['status'] ?? 'active',
      progressPercentage: (map['progress_percentage'] as num?)?.toInt() ?? 0,
      todaySpend: (map['today_spend'] as num?)?.toDouble() ?? 0.0,
      todayWorkers: (map['today_workers'] as num?)?.toInt() ?? 0,
      health: map['health'] ?? 'green',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'contractor_id': contractorId,
      'name': name,
      'type': type,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'geofence_radius': geofenceRadius,
      'budget': budget,
      'start_date': startDate,
      'target_date': targetDate,
      'status': status,
    };
  }

  SiteModel copyWith({
    String? id,
    String? contractorId,
    String? name,
    String? type,
    String? address,
    double? latitude,
    double? longitude,
    int? geofenceRadius,
    double? budget,
    String? startDate,
    String? targetDate,
    String? status,
    int? progressPercentage,
    double? todaySpend,
    int? todayWorkers,
    String? health,
  }) {
    return SiteModel(
      id: id ?? this.id,
      contractorId: contractorId ?? this.contractorId,
      name: name ?? this.name,
      type: type ?? this.type,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      geofenceRadius: geofenceRadius ?? this.geofenceRadius,
      budget: budget ?? this.budget,
      startDate: startDate ?? this.startDate,
      targetDate: targetDate ?? this.targetDate,
      status: status ?? this.status,
      progressPercentage: progressPercentage ?? this.progressPercentage,
      todaySpend: todaySpend ?? this.todaySpend,
      todayWorkers: todayWorkers ?? this.todayWorkers,
      health: health ?? this.health,
    );
  }
}

class LabourAttendanceModel {
  final String id;
  final String siteId;
  final String date;
  final String trade; // mistri, helper, mason, carpenter, electrician, plumber, painter, welder
  final int count;
  final double wageRate;
  final String supervisorId;
  final bool synced;

  LabourAttendanceModel({
    required this.id,
    required this.siteId,
    required this.date,
    required this.trade,
    required this.count,
    this.wageRate = 600.0,
    required this.supervisorId,
    this.synced = false,
  });

  factory LabourAttendanceModel.fromMap(Map<String, dynamic> map) {
    return LabourAttendanceModel(
      id: map['id'] ?? '',
      siteId: map['site_id'] ?? '',
      date: map['date'] ?? '',
      trade: map['trade'] ?? 'helper',
      count: (map['count'] as num?)?.toInt() ?? 1,
      wageRate: (map['wage_rate'] as num?)?.toDouble() ?? 600.0,
      supervisorId: map['supervisor_id'] ?? '',
      synced: map['synced'] == 1 || map['synced'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'site_id': siteId,
      'date': date,
      'trade': trade,
      'count': count,
      'wage_rate': wageRate,
      'supervisor_id': supervisorId,
      'synced': synced ? 1 : 0,
    };
  }
}

class MaterialModel {
  final String id;
  final String siteId;
  final String date;
  final String item; // cement, sand, steel, bricks, aggregate, tiles, paint, pipes, wires
  final double quantity;
  final String unit; // bag, truck, kg, piece, meter
  final String action; // received, used, ordered
  final double cost;
  final String supplier;
  final String supervisorId;
  final bool synced;

  MaterialModel({
    required this.id,
    required this.siteId,
    required this.date,
    required this.item,
    required this.quantity,
    required this.unit,
    required this.action,
    this.cost = 0.0,
    this.supplier = '',
    required this.supervisorId,
    this.synced = false,
  });

  factory MaterialModel.fromMap(Map<String, dynamic> map) {
    return MaterialModel(
      id: map['id'] ?? '',
      siteId: map['site_id'] ?? '',
      date: map['date'] ?? '',
      item: map['item'] ?? '',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0.0,
      unit: map['unit'] ?? '',
      action: map['action'] ?? 'received',
      cost: (map['cost'] as num?)?.toDouble() ?? 0.0,
      supplier: map['supplier'] ?? '',
      supervisorId: map['supervisor_id'] ?? '',
      synced: map['synced'] == 1 || map['synced'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'site_id': siteId,
      'date': date,
      'item': item,
      'quantity': quantity,
      'unit': unit,
      'action': action,
      'cost': cost,
      'supplier': supplier,
      'supervisor_id': supervisorId,
      'synced': synced ? 1 : 0,
    };
  }
}

class ExpenseModel {
  final String id;
  final String siteId;
  final String date;
  final String category; // labour, material, transport, equipment, misc
  final String payee;
  final double amount;
  final String description;
  final String supervisorId;
  final bool synced;

  ExpenseModel({
    required this.id,
    required this.siteId,
    required this.date,
    required this.category,
    required this.payee,
    required this.amount,
    this.description = '',
    required this.supervisorId,
    this.synced = false,
  });

  factory ExpenseModel.fromMap(Map<String, dynamic> map) {
    return ExpenseModel(
      id: map['id'] ?? '',
      siteId: map['site_id'] ?? '',
      date: map['date'] ?? '',
      category: map['category'] ?? 'misc',
      payee: map['payee'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      description: map['description'] ?? '',
      supervisorId: map['supervisor_id'] ?? '',
      synced: map['synced'] == 1 || map['synced'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'site_id': siteId,
      'date': date,
      'category': category,
      'payee': payee,
      'amount': amount,
      'description': description,
      'supervisor_id': supervisorId,
      'synced': synced ? 1 : 0,
    };
  }
}

class SubcontractorModel {
  final String id;
  final String name;
  final String trade;
  final String phone;
  final String siteId;
  final double contractAmount;
  final double paidAmount;

  SubcontractorModel({
    required this.id,
    required this.name,
    required this.trade,
    required this.phone,
    required this.siteId,
    required this.contractAmount,
    this.paidAmount = 0.0,
  });

  factory SubcontractorModel.fromMap(Map<String, dynamic> map) {
    return SubcontractorModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      trade: map['trade'] ?? '',
      phone: map['phone'] ?? '',
      siteId: map['site_id'] ?? '',
      contractAmount: (map['contract_amount'] as num?)?.toDouble() ?? 0.0,
      paidAmount: (map['paid_amount'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'trade': trade,
      'phone': phone,
      'site_id': siteId,
      'contract_amount': contractAmount,
      'paid_amount': paidAmount,
    };
  }
}

class SubcontractorTaskModel {
  final String id;
  final String subcontractorId;
  final String siteId;
  final String date;
  final String taskDescription;
  final String status; // started, in_progress, completed
  final String supervisorId;
  final bool synced;

  SubcontractorTaskModel({
    required this.id,
    required this.subcontractorId,
    required this.siteId,
    required this.date,
    required this.taskDescription,
    required this.status,
    required this.supervisorId,
    this.synced = false,
  });

  factory SubcontractorTaskModel.fromMap(Map<String, dynamic> map) {
    return SubcontractorTaskModel(
      id: map['id'] ?? '',
      subcontractorId: map['subcontractor_id'] ?? '',
      siteId: map['site_id'] ?? '',
      date: map['date'] ?? '',
      taskDescription: map['task_description'] ?? '',
      status: map['status'] ?? 'in_progress',
      supervisorId: map['supervisor_id'] ?? '',
      synced: map['synced'] == 1 || map['synced'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subcontractor_id': subcontractorId,
      'site_id': siteId,
      'date': date,
      'task_description': taskDescription,
      'status': status,
      'supervisor_id': supervisorId,
      'synced': synced ? 1 : 0,
    };
  }
}

class ProgressUpdateModel {
  final String id;
  final String siteId;
  final String date;
  final String milestone; // slab, column, foundation, brickwork, plastering, flooring, painting
  final String description;
  final String? photoUrl;
  final int percentage;
  final String supervisorId;
  final bool synced;

  ProgressUpdateModel({
    required this.id,
    required this.siteId,
    required this.date,
    required this.milestone,
    required this.description,
    this.photoUrl,
    required this.percentage,
    required this.supervisorId,
    this.synced = false,
  });

  factory ProgressUpdateModel.fromMap(Map<String, dynamic> map) {
    return ProgressUpdateModel(
      id: map['id'] ?? '',
      siteId: map['site_id'] ?? '',
      date: map['date'] ?? '',
      milestone: map['milestone'] ?? 'slab',
      description: map['description'] ?? '',
      photoUrl: map['photo_url'],
      percentage: (map['percentage'] as num?)?.toInt() ?? 0,
      supervisorId: map['supervisor_id'] ?? '',
      synced: map['synced'] == 1 || map['synced'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'site_id': siteId,
      'date': date,
      'milestone': milestone,
      'description': description,
      'photo_url': photoUrl,
      'percentage': percentage,
      'supervisor_id': supervisorId,
      'synced': synced ? 1 : 0,
    };
  }
}

class DrawingModel {
  final String id;
  final String siteId;
  final String name;
  final String version;
  final String fileUrl;
  final String uploadedBy;
  final String uploadedAt;

  DrawingModel({
    required this.id,
    required this.siteId,
    required this.name,
    required this.version,
    required this.fileUrl,
    required this.uploadedBy,
    required this.uploadedAt,
  });

  factory DrawingModel.fromMap(Map<String, dynamic> map) {
    return DrawingModel(
      id: map['id'] ?? '',
      siteId: map['site_id'] ?? '',
      name: map['name'] ?? '',
      version: map['version'] ?? 'v1',
      fileUrl: map['file_url'] ?? '',
      uploadedBy: map['uploaded_by'] ?? '',
      uploadedAt: map['uploaded_at'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'site_id': siteId,
      'name': name,
      'version': version,
      'file_url': fileUrl,
      'uploaded_by': uploadedBy,
      'uploaded_at': uploadedAt,
    };
  }
}

class CustomerRequirementModel {
  final String id;
  final String siteId;
  final String clientId;
  final String requirement;
  final double budget;
  final String deadline;
  final String status;

  CustomerRequirementModel({
    required this.id,
    required this.siteId,
    required this.clientId,
    required this.requirement,
    required this.budget,
    required this.deadline,
    this.status = 'pending',
  });

  factory CustomerRequirementModel.fromMap(Map<String, dynamic> map) {
    return CustomerRequirementModel(
      id: map['id'] ?? '',
      siteId: map['site_id'] ?? '',
      clientId: map['client_id'] ?? '',
      requirement: map['requirement'] ?? '',
      budget: (map['budget'] as num?)?.toDouble() ?? 0.0,
      deadline: map['deadline'] ?? '',
      status: map['status'] ?? 'pending',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'site_id': siteId,
      'client_id': clientId,
      'requirement': requirement,
      'budget': budget,
      'deadline': deadline,
      'status': status,
    };
  }
}

class PaymentModel {
  final String id;
  final String siteId;
  final String type; // received, paid
  final String party;
  final double amount;
  final String date;
  final String description;
  final String supervisorId;
  final String? invoiceUrl;
  final bool synced;

  PaymentModel({
    required this.id,
    required this.siteId,
    required this.type,
    required this.party,
    required this.amount,
    required this.date,
    this.description = '',
    required this.supervisorId,
    this.invoiceUrl,
    this.synced = false,
  });

  factory PaymentModel.fromMap(Map<String, dynamic> map) {
    return PaymentModel(
      id: map['id'] ?? '',
      siteId: map['site_id'] ?? '',
      type: map['type'] ?? 'received',
      party: map['party'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      date: map['date'] ?? '',
      description: map['description'] ?? '',
      supervisorId: map['supervisor_id'] ?? '',
      invoiceUrl: map['invoice_url'],
      synced: map['synced'] == 1 || map['synced'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'site_id': siteId,
      'type': type,
      'party': party,
      'amount': amount,
      'date': date,
      'description': description,
      'supervisor_id': supervisorId,
      'invoice_url': invoiceUrl,
      'synced': synced ? 1 : 0,
    };
  }
}

class AlertModel {
  final String id;
  final String siteId;
  final String type;
  final String message;
  final String severity; // low, medium, high, critical
  final bool isRead;
  final String createdAt;

  AlertModel({
    required this.id,
    required this.siteId,
    required this.type,
    required this.message,
    required this.severity,
    this.isRead = false,
    required this.createdAt,
  });

  factory AlertModel.fromMap(Map<String, dynamic> map) {
    return AlertModel(
      id: map['id'] ?? '',
      siteId: map['site_id'] ?? '',
      type: map['type'] ?? '',
      message: map['message'] ?? '',
      severity: map['severity'] ?? 'medium',
      isRead: map['is_read'] == 1 || map['is_read'] == true,
      createdAt: map['created_at'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'site_id': siteId,
      'type': type,
      'message': message,
      'severity': severity,
      'is_read': isRead ? 1 : 0,
      'created_at': createdAt,
    };
  }
}

class ChatMessageModel {
  final String id;
  final String siteId;
  final String senderId;
  final String messageType; // text, audio, photo, drawing, system
  final String content;
  final String? mediaUrl;
  final bool aiProcessed;
  final bool synced;
  final String createdAt;

  ChatMessageModel({
    required this.id,
    required this.siteId,
    required this.senderId,
    required this.messageType,
    required this.content,
    this.mediaUrl,
    this.aiProcessed = false,
    this.synced = false,
    required this.createdAt,
  });

  factory ChatMessageModel.fromMap(Map<String, dynamic> map) {
    return ChatMessageModel(
      id: map['id'] ?? '',
      siteId: map['site_id'] ?? '',
      senderId: map['sender_id'] ?? '',
      messageType: map['message_type'] ?? 'text',
      content: map['content'] ?? '',
      mediaUrl: map['media_url'],
      aiProcessed: map['ai_processed'] == 1 || map['ai_processed'] == true,
      synced: map['synced'] == 1 || map['synced'] == true,
      createdAt: map['created_at'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'site_id': siteId,
      'sender_id': senderId,
      'message_type': messageType,
      'content': content,
      'media_url': mediaUrl,
      'ai_processed': aiProcessed ? 1 : 0,
      'synced': synced ? 1 : 0,
      'created_at': createdAt,
    };
  }
}

class SyncQueueItem {
  final String id;
  final String actionType;
  final Map<String, dynamic> payload;
  final bool synced;
  final int retryCount;
  final String createdAt;

  SyncQueueItem({
    required this.id,
    required this.actionType,
    required this.payload,
    this.synced = false,
    this.retryCount = 0,
    required this.createdAt,
  });

  factory SyncQueueItem.fromMap(Map<String, dynamic> map) {
    Map<String, dynamic> pl = {};
    if (map['payload'] is String) {
      try {
        pl = jsonDecode(map['payload']);
      } catch (_) {}
    } else if (map['payload'] is Map) {
      pl = Map<String, dynamic>.from(map['payload']);
    }

    return SyncQueueItem(
      id: map['id'] ?? '',
      actionType: map['action_type'] ?? '',
      payload: pl,
      synced: map['synced'] == 1 || map['synced'] == true,
      retryCount: (map['retry_count'] as num?)?.toInt() ?? 0,
      createdAt: map['created_at'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'action_type': actionType,
      'payload': jsonEncode(payload),
      'synced': synced ? 1 : 0,
      'retry_count': retryCount,
      'created_at': createdAt,
    };
  }
}

class StageTemplateModel {
  final String id;
  final String projectType; // residential, commercial, renovation
  final String stageName;
  final int stageOrder;
  final double defaultWeightage;
  final int defaultDurationDays;

  StageTemplateModel({
    required this.id,
    required this.projectType,
    required this.stageName,
    required this.stageOrder,
    required this.defaultWeightage,
    required this.defaultDurationDays,
  });

  factory StageTemplateModel.fromMap(Map<String, dynamic> map) {
    return StageTemplateModel(
      id: map['id'] ?? '',
      projectType: map['project_type'] ?? 'residential',
      stageName: map['stage_name'] ?? '',
      stageOrder: (map['stage_order'] as num?)?.toInt() ?? 1,
      defaultWeightage: (map['default_weightage'] as num?)?.toDouble() ?? 10.0,
      defaultDurationDays: (map['default_duration_days'] as num?)?.toInt() ?? 14,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'project_type': projectType,
      'stage_name': stageName,
      'stage_order': stageOrder,
      'default_weightage': defaultWeightage,
      'default_duration_days': defaultDurationDays,
    };
  }
}

class SiteStageModel {
  final String id;
  final String siteId;
  final String stageName;
  final int stageOrder;
  final double weightagePercent;
  final String plannedStartDate;
  final String plannedEndDate;
  final String? actualStartDate;
  final String? actualEndDate;
  final int completionPercent; // 0 to 100
  final String status; // not_started, in_progress, delayed, completed
  final String assignedTo; // contractor or responsible person
  final String updatedAt;

  SiteStageModel({
    required this.id,
    required this.siteId,
    required this.stageName,
    required this.stageOrder,
    required this.weightagePercent,
    required this.plannedStartDate,
    required this.plannedEndDate,
    this.actualStartDate,
    this.actualEndDate,
    this.completionPercent = 0,
    this.status = 'not_started',
    this.assignedTo = 'Vikram Malhotra',
    required this.updatedAt,
  });

  bool get isCompleted => completionPercent >= 100 || status == 'completed';

  bool isOverdue(DateTime now) {
    if (isCompleted) return false;
    if (plannedEndDate.isEmpty) return false;
    try {
      final deadline = DateTime.parse(plannedEndDate);
      return now.isAfter(deadline);
    } catch (_) {
      return false;
    }
  }

  int daysOverdue(DateTime now) {
    if (!isOverdue(now)) return 0;
    try {
      final deadline = DateTime.parse(plannedEndDate);
      return now.difference(deadline).inDays;
    } catch (_) {
      return 0;
    }
  }

  factory SiteStageModel.fromMap(Map<String, dynamic> map) {
    return SiteStageModel(
      id: map['id'] ?? '',
      siteId: map['site_id'] ?? '',
      stageName: map['stage_name'] ?? '',
      stageOrder: (map['stage_order'] as num?)?.toInt() ?? 1,
      weightagePercent: (map['weightage_percent'] as num?)?.toDouble() ?? 10.0,
      plannedStartDate: map['planned_start_date'] ?? '',
      plannedEndDate: map['planned_end_date'] ?? '',
      actualStartDate: map['actual_start_date'],
      actualEndDate: map['actual_end_date'],
      completionPercent: (map['completion_percent'] as num?)?.toInt() ?? 0,
      status: map['status'] ?? 'not_started',
      assignedTo: map['assigned_to'] ?? 'Vikram Malhotra',
      updatedAt: map['updated_at'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'site_id': siteId,
      'stage_name': stageName,
      'stage_order': stageOrder,
      'weightage_percent': weightagePercent,
      'planned_start_date': plannedStartDate,
      'planned_end_date': plannedEndDate,
      'actual_start_date': actualStartDate,
      'actual_end_date': actualEndDate,
      'completion_percent': completionPercent,
      'status': status,
      'assigned_to': assignedTo,
      'updated_at': updatedAt,
    };
  }

  SiteStageModel copyWith({
    String? id,
    String? siteId,
    String? stageName,
    int? stageOrder,
    double? weightagePercent,
    String? plannedStartDate,
    String? plannedEndDate,
    String? actualStartDate,
    String? actualEndDate,
    int? completionPercent,
    String? status,
    String? assignedTo,
    String? updatedAt,
  }) {
    return SiteStageModel(
      id: id ?? this.id,
      siteId: siteId ?? this.siteId,
      stageName: stageName ?? this.stageName,
      stageOrder: stageOrder ?? this.stageOrder,
      weightagePercent: weightagePercent ?? this.weightagePercent,
      plannedStartDate: plannedStartDate ?? this.plannedStartDate,
      plannedEndDate: plannedEndDate ?? this.plannedEndDate,
      actualStartDate: actualStartDate ?? this.actualStartDate,
      actualEndDate: actualEndDate ?? this.actualEndDate,
      completionPercent: completionPercent ?? this.completionPercent,
      status: status ?? this.status,
      assignedTo: assignedTo ?? this.assignedTo,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class ProgressEventModel {
  final String id;
  final String siteId;
  final String stageId;
  final String stageName;
  final int percentBefore;
  final int percentAfter;
  final String source; // voice, photo, manual, implicit
  final String? evidence;
  final String? photoUrl;
  final String loggedBy;
  final String createdAt;

  ProgressEventModel({
    required this.id,
    required this.siteId,
    required this.stageId,
    required this.stageName,
    required this.percentBefore,
    required this.percentAfter,
    required this.source,
    this.evidence,
    this.photoUrl,
    required this.loggedBy,
    required this.createdAt,
  });

  factory ProgressEventModel.fromMap(Map<String, dynamic> map) {
    return ProgressEventModel(
      id: map['id'] ?? '',
      siteId: map['site_id'] ?? '',
      stageId: map['stage_id'] ?? '',
      stageName: map['stage_name'] ?? '',
      percentBefore: (map['percent_before'] as num?)?.toInt() ?? 0,
      percentAfter: (map['percent_after'] as num?)?.toInt() ?? 0,
      source: map['source'] ?? 'manual',
      evidence: map['evidence'],
      photoUrl: map['photo_url'],
      loggedBy: map['logged_by'] ?? '',
      createdAt: map['created_at'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'site_id': siteId,
      'stage_id': stageId,
      'stage_name': stageName,
      'percent_before': percentBefore,
      'percent_after': percentAfter,
      'source': source,
      'evidence': evidence,
      'photo_url': photoUrl,
      'logged_by': loggedBy,
      'created_at': createdAt,
    };
  }
}

class DelayModel {
  final String id;
  final String siteId;
  final String stageId;
  final String stageName;
  final String reason;
  final String category; // labour, material, weather, approval, client, design, other
  final int delayDays;
  final String? evidenceMessage;
  final double estimatedCostImpact;
  final String status; // open, mitigated, closed
  final String createdAt;

  DelayModel({
    required this.id,
    required this.siteId,
    required this.stageId,
    required this.stageName,
    required this.reason,
    required this.category,
    this.delayDays = 1,
    this.evidenceMessage,
    this.estimatedCostImpact = 0.0,
    this.status = 'open',
    required this.createdAt,
  });

  factory DelayModel.fromMap(Map<String, dynamic> map) {
    return DelayModel(
      id: map['id'] ?? '',
      siteId: map['site_id'] ?? '',
      stageId: map['stage_id'] ?? '',
      stageName: map['stage_name'] ?? '',
      reason: map['reason'] ?? '',
      category: map['category'] ?? 'other',
      delayDays: (map['delay_days'] as num?)?.toInt() ?? 1,
      evidenceMessage: map['evidence_message'],
      estimatedCostImpact: (map['estimated_cost_impact'] as num?)?.toDouble() ?? 0.0,
      status: map['status'] ?? 'open',
      createdAt: map['created_at'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'site_id': siteId,
      'stage_id': stageId,
      'stage_name': stageName,
      'reason': reason,
      'category': category,
      'delay_days': delayDays,
      'evidence_message': evidenceMessage,
      'estimated_cost_impact': estimatedCostImpact,
      'status': status,
      'created_at': createdAt,
    };
  }
}

class SiteDailySnapshotModel {
  final String id;
  final String siteId;
  final String date;
  final double overallProgress;
  final int activeWorkers;
  final double daySpend;
  final int delayedStagesCount;
  final String createdAt;

  SiteDailySnapshotModel({
    required this.id,
    required this.siteId,
    required this.date,
    required this.overallProgress,
    required this.activeWorkers,
    required this.daySpend,
    this.delayedStagesCount = 0,
    required this.createdAt,
  });

  factory SiteDailySnapshotModel.fromMap(Map<String, dynamic> map) {
    return SiteDailySnapshotModel(
      id: map['id'] ?? '',
      siteId: map['site_id'] ?? '',
      date: map['date'] ?? '',
      overallProgress: (map['overall_progress'] as num?)?.toDouble() ?? 0.0,
      activeWorkers: (map['active_workers'] as num?)?.toInt() ?? 0,
      daySpend: (map['day_spend'] as num?)?.toDouble() ?? 0.0,
      delayedStagesCount: (map['delayed_stages_count'] as num?)?.toInt() ?? 0,
      createdAt: map['created_at'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'site_id': siteId,
      'date': date,
      'overall_progress': overallProgress,
      'active_workers': activeWorkers,
      'day_spend': daySpend,
      'delayed_stages_count': delayedStagesCount,
      'created_at': createdAt,
    };
  }
}

class SiteTaskModel {
  final String id;
  final String siteId;
  final String title;
  final String date;
  final String time;
  final double effortHours;
  final String assignedTrade; // mistri, helper, electrician, etc.
  final String status; // pending, in_progress, completed
  final bool isCompleted;
  final String? notes;
  final String createdAt;

  SiteTaskModel({
    required this.id,
    required this.siteId,
    required this.title,
    required this.date,
    this.time = '09:00 AM',
    this.effortHours = 8.0,
    this.assignedTrade = 'helper',
    this.status = 'pending',
    this.isCompleted = false,
    this.notes,
    required this.createdAt,
  });

  factory SiteTaskModel.fromMap(Map<String, dynamic> map) {
    return SiteTaskModel(
      id: map['id'] ?? '',
      siteId: map['site_id'] ?? '',
      title: map['title'] ?? '',
      date: map['date'] ?? '',
      time: map['time'] ?? '09:00 AM',
      effortHours: (map['effort_hours'] as num?)?.toDouble() ?? 8.0,
      assignedTrade: map['assigned_trade'] ?? 'helper',
      status: map['status'] ?? 'pending',
      isCompleted: map['is_completed'] == 1 || map['is_completed'] == true,
      notes: map['notes'],
      createdAt: map['created_at'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'site_id': siteId,
      'title': title,
      'date': date,
      'time': time,
      'effort_hours': effortHours,
      'assigned_trade': assignedTrade,
      'status': status,
      'is_completed': isCompleted ? 1 : 0,
      'notes': notes,
      'created_at': createdAt,
    };
  }

  SiteTaskModel copyWith({
    String? id,
    String? siteId,
    String? title,
    String? date,
    String? time,
    double? effortHours,
    String? assignedTrade,
    String? status,
    bool? isCompleted,
    String? notes,
    String? createdAt,
  }) {
    return SiteTaskModel(
      id: id ?? this.id,
      siteId: siteId ?? this.siteId,
      title: title ?? this.title,
      date: date ?? this.date,
      time: time ?? this.time,
      effortHours: effortHours ?? this.effortHours,
      assignedTrade: assignedTrade ?? this.assignedTrade,
      status: status ?? this.status,
      isCompleted: isCompleted ?? this.isCompleted,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
