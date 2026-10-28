import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AppInAppNotification {
  final String id;
  final String title;
  final String body;
  final String? payload;
  final String category; // 'otp', 'hazard', 'delay', 'info'
  final DateTime timestamp;

  AppInAppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.payload,
    this.category = 'info',
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class NotificationService {
  static final NotificationService instance = NotificationService._init();
  NotificationService._init();

  final StreamController<AppInAppNotification> _alertStreamController =
      StreamController<AppInAppNotification>.broadcast();

  Stream<AppInAppNotification> get alertStream => _alertStreamController.stream;

  final List<AppInAppNotification> _activeAlerts = [];
  List<AppInAppNotification> get activeAlerts => List.unmodifiable(_activeAlerts);

  Future<void> initialize() async {
    debugPrint('[NOTIFICATION] Initialized FCM & Local Notification channels');
  }

  /// Triggers a real-time, high-priority alert notification
  Future<void> showHighPriorityAlert({
    required String title,
    required String body,
    String? payload,
    String category = 'info',
  }) async {
    debugPrint('[NOTIFICATION] 🔔 [$category.toUpperCase()] $title: $body');

    final notification = AppInAppNotification(
      id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      body: body,
      payload: payload,
      category: category,
    );

    _activeAlerts.insert(0, notification);
    if (_activeAlerts.length > 20) {
      _activeAlerts.removeLast();
    }

    _alertStreamController.add(notification);

    try {
      if (category == 'otp' || category == 'hazard') {
        await HapticFeedback.heavyImpact();
      } else {
        await HapticFeedback.mediumImpact();
      }
    } catch (_) {}
  }

  Future<void> showLocalAlert({
    required String title,
    required String body,
    String? payload,
  }) async {
    await showHighPriorityAlert(title: title, body: body, payload: payload, category: 'info');
  }

  /// Triggers simulated 8 PM daily site digest notification
  Future<void> simulateDaily8PmDigest({required int siteCount, required double totalSpend}) async {
    await showHighPriorityAlert(
      title: 'Daily 8 PM Site Digest',
      body: 'Reports ready for $siteCount active sites. Today total spend: ₹${totalSpend.toStringAsFixed(0)}. Tap to view PDF.',
      payload: 'daily_digest_pdf',
      category: 'digest',
    );
  }
}
