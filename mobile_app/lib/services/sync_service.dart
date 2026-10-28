import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/app_models.dart';
import 'local_db_service.dart';
import 'supabase_config.dart';

class SyncResult {
  final bool success;
  final int pushedCount;
  final int pulledCount;
  final String message;
  final DateTime timestamp;

  SyncResult({
    required this.success,
    required this.pushedCount,
    required this.pulledCount,
    required this.message,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class SyncService extends ChangeNotifier {
  static final SyncService instance = SyncService._init();
  final LocalDbService _localDb = LocalDbService.instance;
  final Uuid _uuid = const Uuid();

  SyncStatus _status = SyncStatus.online;
  int _pendingCount = 0;
  DateTime? _lastSuccessfulSync;
  String? _lastSyncError;
  bool _isSyncing = false;
  RealtimeChannel? _realtimeChannel;
  String _apiBaseUrl = 'http://10.0.2.2:3000';

  SyncStatus get status => _status;
  int get pendingCount => _pendingCount;
  DateTime? get lastSuccessfulSync => _lastSuccessfulSync;
  String? get lastSyncError => _lastSyncError;
  bool get isSyncing => _isSyncing;
  String get apiBaseUrl => _apiBaseUrl;
  RealtimeChannel? get realtimeChannel => _realtimeChannel;

  void setBaseUrl(String url) {
    _apiBaseUrl = url;
    notifyListeners();
  }

  Timer? _periodicSyncTimer;

  SyncService._init() {
    _initConnectivity();
    refreshPendingCount();
    _initSupabaseRealtime();
    _startPeriodicAutoSync();
  }

  void _startPeriodicAutoSync() {
    // Avoid running background timers in automated test runner
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }

    // Initial silent sync on startup if online
    Timer(const Duration(seconds: 3), () async {
      final online = await isOnline();
      if (online) {
        debugPrint('[SyncService] Background startup auto-sync initiating...');
        syncNow();
      }
    });

    // Silent background auto-sync every 30 seconds
    _periodicSyncTimer?.cancel();
    _periodicSyncTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      final online = await isOnline();
      if (online && !_isSyncing) {
        processQueue();
      }
    });
  }

  void _initConnectivity() {
    Connectivity().onConnectivityChanged.listen((results) {
      final isConnected = results.isNotEmpty && results.any((r) => r != ConnectivityResult.none);
      if (isConnected) {
        if (_status == SyncStatus.offline) {
          debugPrint('[SyncService] Network reconnected. Draining pending sync queue...');
          _status = SyncStatus.online;
          notifyListeners();
          syncNow();
        }
      } else {
        debugPrint('[SyncService] Network disconnected. Switched to offline mode.');
        _status = SyncStatus.offline;
        notifyListeners();
      }
    });
  }

  void _initSupabaseRealtime() {
    try {
      if (SupabaseConfig.isInitialized && SupabaseConfig.client != null) {
        final client = SupabaseConfig.client!;
        _realtimeChannel = client.channel('public:karigar_realtime')
          ..onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            callback: (payload) {
              debugPrint('[Supabase Realtime] Change received from ${payload.table} [${payload.eventType}]');
              // Incremental pull and notify UI
              pullRemoteChanges();
            },
          )
          ..subscribe();
        debugPrint('[SyncService] Subscribed to Supabase Realtime channel.');
      }
    } catch (e) {
      debugPrint('[SyncService] Realtime subscription init notice: $e');
    }
  }

  Future<bool> isOnline() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return results.isNotEmpty && results.any((r) => r != ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  Future<void> refreshPendingCount() async {
    final rows = await _localDb.query('sync_queue', where: 'synced = ?', whereArgs: [0]);
    _pendingCount = rows.length;
    notifyListeners();
  }

  /// Adds a local action to the synchronization queue and triggers background push
  Future<void> addPendingAction(String actionType, Map<String, dynamic> payload) async {
    final queueItem = SyncQueueItem(
      id: _uuid.v4(),
      actionType: actionType,
      payload: payload,
      synced: false,
      retryCount: 0,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );

    await _localDb.insert('sync_queue', queueItem.toMap());
    await refreshPendingCount();

    // If online, trigger push immediately in background
    if (_status != SyncStatus.offline) {
      unawaited(processQueue());
    }
  }

  /// Pushes all queued offline actions to Supabase PostgreSQL
  Future<int> processQueue() async {
    if (_isSyncing) return 0;

    final online = await isOnline();
    if (!online) {
      _status = SyncStatus.offline;
      notifyListeners();
      return 0;
    }

    final pendingRows = await _localDb.query(
      'sync_queue',
      where: 'synced = ?',
      whereArgs: [0],
      orderBy: 'created_at ASC',
    );

    if (pendingRows.isEmpty) {
      _pendingCount = 0;
      _status = SyncStatus.online;
      notifyListeners();
      return 0;
    }

    _isSyncing = true;
    _status = SyncStatus.syncing;
    notifyListeners();

    int syncedCount = 0;
    final items = pendingRows.map((r) => SyncQueueItem.fromMap(r)).toList();

    try {
      final client = SupabaseConfig.client;

      for (final item in items) {
        final targetTable = _mapActionToTable(item.actionType);
        if (targetTable == null) {
          // Unsupported action, mark resolved
          await _localDb.update('sync_queue', {'synced': 1}, where: 'id = ?', whereArgs: [item.id]);
          continue;
        }

        final rawPayload = Map<String, dynamic>.from(item.payload);
        // Normalize payload for PostgreSQL schema
        final cleanPayload = _sanitizePayloadForSupabase(targetTable, rawPayload);

        bool success = false;
        if (client != null && SupabaseConfig.isInitialized) {
          try {
            await client.from(targetTable).upsert(cleanPayload, onConflict: 'id');
            success = true;
          } catch (e) {
            debugPrint('[SyncService] Cloud upsert warning for $targetTable (${item.id}): $e');
            // If network/auth issue, leave in queue to retry
            success = false;
          }
        } else {
          // Cloud not configured yet; keep in queue for future cloud connection
          success = false;
        }

        if (success) {
          // Mark synced in queue
          await _localDb.update('sync_queue', {'synced': 1}, where: 'id = ?', whereArgs: [item.id]);

          // Mark synced in entity table
          final recordId = rawPayload['id'];
          if (recordId != null) {
            await _localDb.update(targetTable, {'synced': 1}, where: 'id = ?', whereArgs: [recordId]);
          }
          syncedCount++;
        } else {
          // Increment retry count
          await _localDb.update(
            'sync_queue',
            {'retry_count': item.retryCount + 1},
            where: 'id = ?',
            whereArgs: [item.id],
          );
        }
      }

      _lastSuccessfulSync = DateTime.now();
      _status = SyncStatus.online;
      _lastSyncError = null;
    } catch (e) {
      debugPrint('[SyncService] Queue processing error: $e');
      _lastSyncError = e.toString();
      _status = SyncStatus.offline;
    } finally {
      _isSyncing = false;
      await refreshPendingCount();
      notifyListeners();
    }

    return syncedCount;
  }

  /// Pulls updated records from Supabase into SQLite using Last-Write-Wins (LWW) conflict resolution
  Future<int> pullRemoteChanges() async {
    final client = SupabaseConfig.client;
    if (client == null || !SupabaseConfig.isInitialized) return 0;

    final online = await isOnline();
    if (!online) return 0;

    int pulledCount = 0;
    final tables = [
      'sites',
      'materials',
      'labour_attendance',
      'expenses',
      'progress_updates',
      'site_stages',
      'payments'
    ];

    try {
      for (final table in tables) {
        final List<dynamic> rows = await client.from(table).select().limit(50);
        for (final row in rows) {
          if (row is! Map<String, dynamic>) continue;
          final id = row['id'] as String?;
          if (id == null) continue;

          // Check if record exists locally
          final localRows = await _localDb.query(table, where: 'id = ?', whereArgs: [id]);
          if (localRows.isEmpty) {
            // New cloud record -> Insert into local SQLite
            final localData = _sanitizePayloadForSqlite(table, row);
            localData['synced'] = 1;
            await _localDb.insert(table, localData);
            pulledCount++;
          } else {
            final local = localRows.first;
            final isLocalPending = local['synced'] == 0;

            // Conflict resolution: Last-Write-Wins
            if (isLocalPending) {
              final remoteUpdated = DateTime.tryParse(row['updated_at'] ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
              final localUpdated = DateTime.tryParse(local['updated_at'] ?? local['created_at'] ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);

              if (remoteUpdated.isAfter(localUpdated)) {
                // Cloud is newer -> overwrite local
                final localData = _sanitizePayloadForSqlite(table, row);
                localData['synced'] = 1;
                await _localDb.update(table, localData, where: 'id = ?', whereArgs: [id]);
                pulledCount++;
              }
            } else {
              // Local is already synced -> update with latest cloud state
              final localData = _sanitizePayloadForSqlite(table, row);
              localData['synced'] = 1;
              await _localDb.update(table, localData, where: 'id = ?', whereArgs: [id]);
              pulledCount++;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[SyncService] Pull remote changes error: $e');
    }

    notifyListeners();
    return pulledCount;
  }

  /// Bidirectional Sync Now: Pushes pending local changes and pulls latest cloud records
  Future<SyncResult> syncNow() async {
    final online = await isOnline();
    if (!online) {
      _status = SyncStatus.offline;
      notifyListeners();
      return SyncResult(
        success: false,
        pushedCount: 0,
        pulledCount: 0,
        message: 'Device is offline. Changes remain safely stored in SQLite.',
      );
    }

    _status = SyncStatus.syncing;
    notifyListeners();

    try {
      final pushed = await processQueue();
      final pulled = await pullRemoteChanges();

      _lastSuccessfulSync = DateTime.now();
      _status = SyncStatus.online;
      _lastSyncError = null;
      notifyListeners();

      return SyncResult(
        success: true,
        pushedCount: pushed,
        pulledCount: pulled,
        message: 'Successfully synchronized $pushed local changes and $pulled cloud updates.',
      );
    } catch (e) {
      _lastSyncError = e.toString();
      _status = SyncStatus.offline;
      notifyListeners();
      return SyncResult(
        success: false,
        pushedCount: 0,
        pulledCount: 0,
        message: 'Sync error: ${e.toString()}',
      );
    }
  }

  String? _mapActionToTable(String actionType) {
    switch (actionType) {
      case 'labour': return 'labour_attendance';
      case 'material': return 'materials';
      case 'expense': return 'expenses';
      case 'progress': return 'progress_updates';
      case 'stage': return 'site_stages';
      case 'site': return 'sites';
      case 'payment': return 'payments';
      case 'user': return 'users';
      case 'subcontractor_task': return 'subcontractor_tasks';
      case 'chat': return 'chat_messages';
      case 'alert': return 'alerts';
      default: return null;
    }
  }

  Map<String, dynamic> _sanitizePayloadForSupabase(String table, Map<String, dynamic> data) {
    final clean = Map<String, dynamic>.from(data);
    clean.remove('synced'); // Local-only column
    clean['updated_at'] = DateTime.now().toUtc().toIso8601String();
    return clean;
  }

  Map<String, dynamic> _sanitizePayloadForSqlite(String table, Map<String, dynamic> data) {
    final clean = Map<String, dynamic>.from(data);
    clean.remove('updated_at'); // SQLite legacy schema compatibility
    return clean;
  }

  void toggleOfflineSimulation() {
    if (_status == SyncStatus.offline) {
      _status = SyncStatus.online;
      syncNow();
    } else {
      _status = SyncStatus.offline;
    }
    notifyListeners();
  }
}
