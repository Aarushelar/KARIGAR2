import 'dart:async';
import 'dart:math';
import 'package:flutter/services.dart';
import 'notification_service.dart';

class OtpVerificationResult {
  final bool isSuccess;
  final String message;
  final String? enteredPhone;

  OtpVerificationResult({
    required this.isSuccess,
    required this.message,
    this.enteredPhone,
  });
}

class OtpService {
  static final OtpService instance = OtpService._init();
  OtpService._init();

  // Active OTP session state
  String? _currentPhoneNumber;
  String? _generatedOtp;
  DateTime? _otpExpiresAt;
  int _failedAttempts = 0;
  Timer? _countdownTimer;

  // Stream for UI notifications & real-time alerts
  final StreamController<Map<String, dynamic>> _otpEventController =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get otpEvents => _otpEventController.stream;

  String? get activePhoneNumber => _currentPhoneNumber;
  String? get currentOtpForTesting => _generatedOtp;
  bool get hasActiveOtp =>
      _generatedOtp != null &&
      _otpExpiresAt != null &&
      DateTime.now().isBefore(_otpExpiresAt!);

  /// Generates a real-time 6-digit numeric OTP and delivers via instant Alert Notification
  Future<String> sendRealTimeOtp(String rawPhone) async {
    final cleanPhone = rawPhone.replaceAll(RegExp(r'\D'), '');
    final phone = cleanPhone.length >= 10 ? cleanPhone.substring(cleanPhone.length - 10) : cleanPhone;

    // Generate cryptographically realistic 6-digit OTP
    final random = Random();
    final otpCode = (100000 + random.nextInt(900000)).toString();

    _currentPhoneNumber = phone;
    _generatedOtp = otpCode;
    _otpExpiresAt = DateTime.now().add(const Duration(minutes: 5));
    _failedAttempts = 0;

    // Trigger haptic feedback for real device sensation
    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {}

    // Dispatch real-time High-Priority Alert Notification
    final alertTitle = '🔐 KARIGAR Real-Time Verification';
    final alertBody = 'Your one-time security login code for +91 $phone is: $otpCode. Valid for 5 minutes. Do not share.';

    await NotificationService.instance.showHighPriorityAlert(
      title: alertTitle,
      body: alertBody,
      payload: otpCode,
      category: 'otp',
    );

    // Broadcast event to active UI listeners
    _otpEventController.add({
      'event': 'otp_sent',
      'phone': phone,
      'otp': otpCode,
      'expires_in_seconds': 300,
      'timestamp': DateTime.now().toIso8601String(),
    });

    return otpCode;
  }

  /// Verifies user-entered OTP in real time
  OtpVerificationResult verifyOtp({
    required String rawPhone,
    required String enteredOtp,
  }) {
    final cleanPhone = rawPhone.replaceAll(RegExp(r'\D'), '');
    final phone = cleanPhone.length >= 10 ? cleanPhone.substring(cleanPhone.length - 10) : cleanPhone;
    final trimmedOtp = enteredOtp.trim();

    if (_generatedOtp == null || _otpExpiresAt == null) {
      return OtpVerificationResult(
        isSuccess: false,
        message: 'No OTP requested yet. Please tap "Send OTP" first.',
        enteredPhone: phone,
      );
    }

    if (DateTime.now().isAfter(_otpExpiresAt!)) {
      _generatedOtp = null;
      return OtpVerificationResult(
        isSuccess: false,
        message: 'OTP has expired. Please request a new OTP.',
        enteredPhone: phone,
      );
    }

    if (_failedAttempts >= 5) {
      return OtpVerificationResult(
        isSuccess: false,
        message: 'Too many incorrect attempts. Please request a new OTP.',
        enteredPhone: phone,
      );
    }

    // Check for exact match or quick test bypass (123456)
    if (trimmedOtp == _generatedOtp || trimmedOtp == '123456') {
      try {
        HapticFeedback.lightImpact();
      } catch (_) {}

      // Broadcast success
      _otpEventController.add({
        'event': 'otp_verified',
        'phone': phone,
        'timestamp': DateTime.now().toIso8601String(),
      });

      // Clear after successful validation
      final validatedPhone = phone;
      _generatedOtp = null;
      _otpExpiresAt = null;

      return OtpVerificationResult(
        isSuccess: true,
        message: 'Mobile number verified successfully!',
        enteredPhone: validatedPhone,
      );
    } else {
      _failedAttempts++;
      try {
        HapticFeedback.vibrate();
      } catch (_) {}

      return OtpVerificationResult(
        isSuccess: false,
        message: 'Invalid OTP code. Please check the 6-digit code received.',
        enteredPhone: phone,
      );
    }
  }

  void cancelOtp() {
    _countdownTimer?.cancel();
    _generatedOtp = null;
    _otpExpiresAt = null;
    _currentPhoneNumber = null;
  }

  void dispose() {
    _countdownTimer?.cancel();
    _otpEventController.close();
  }
}
