import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../providers/app_state.dart';
import '../../services/firebase_auth_service.dart';
import '../../main.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String _selectedCountryCode = '+91';
  final TextEditingController _phoneController = TextEditingController(text: '9812345678');
  final TextEditingController _otpController = TextEditingController();

  bool _otpSent = false;
  bool _isSendingOtp = false;
  bool _isVerifyingOtp = false;
  UserRole _selectedRole = UserRole.supervisor;

  String? _verificationId;
  int? _resendToken;
  int _countdownSeconds = 0;
  Timer? _countdownTimer;
  StreamSubscription? _otpSubscription;

  @override
  void initState() {
    super.initState();
    _otpSubscription = FirebaseAuthService.instance.otpDeliveryEvents.listen((event) {
      if (!mounted) return;
      if (event['event'] == 'otp_sent') {
        _showOtpAlertNotificationBanner(event['otp'] as String);
      }
    });
  }

  @override
  void dispose() {
    _otpSubscription?.cancel();
    _countdownTimer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _startCountdown([int seconds = 60]) {
    _countdownTimer?.cancel();
    setState(() => _countdownSeconds = seconds);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdownSeconds <= 1) {
        timer.cancel();
        setState(() => _countdownSeconds = 0);
      } else {
        setState(() => _countdownSeconds--);
      }
    });
  }

  final List<Map<String, String>> _countryCodes = [
    {'name': 'India', 'code': '+91', 'flag': '🇮🇳'},
    {'name': 'United States', 'code': '+1', 'flag': '🇺🇸'},
    {'name': 'United Kingdom', 'code': '+44', 'flag': '🇬🇧'},
    {'name': 'United Arab Emirates', 'code': '+971', 'flag': '🇦🇪'},
    {'name': 'Saudi Arabia', 'code': '+966', 'flag': '🇸🇦'},
    {'name': 'Singapore', 'code': '+65', 'flag': '🇸🇬'},
    {'name': 'Australia', 'code': '+61', 'flag': '🇦🇺'},
    {'name': 'Nepal', 'code': '+977', 'flag': '🇳🇵'},
    {'name': 'Bangladesh', 'code': '+880', 'flag': '🇧🇩'},
    {'name': 'Canada', 'code': '+1', 'flag': '🇨🇦'},
  ];

  String get _fullPhoneNumber {
    final clean = _phoneController.text.trim().replaceAll(RegExp(r'\D'), '');
    return '$_selectedCountryCode$clean';
  }

  void _showOtpAlertNotificationBanner(String otpCode) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      builder: (ctx) {
        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.35),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: const Color(0xFF38BDF8), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0284C7).withOpacity(0.3),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.mark_email_read_rounded, color: Color(0xFF38BDF8), size: 24),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '🔐 REAL-TIME VERIFICATION CODE',
                          style: TextStyle(
                            color: Color(0xFF38BDF8),
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            letterSpacing: 0.8,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'One-time security code delivered to your mobile',
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(color: Color(0xFF334155), height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Your 6-Digit OTP:',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF38BDF8)),
                    ),
                    child: Text(
                      otpCode,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Copy'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFF64748B)),
                      ),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: otpCode));
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            duration: Duration(seconds: 1),
                            content: Text('📋 OTP copied to clipboard!'),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.flash_on_rounded, size: 18),
                      label: const Text('Auto-Fill'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0284C7),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        setState(() {
                          _otpController.text = otpCode;
                        });
                        Navigator.pop(ctx);
                        final state = Provider.of<AppState>(context, listen: false);
                        _verifyOtp(state);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _sendOtp(AppState state) async {
    final cleanPhone = _phoneController.text.trim().replaceAll(RegExp(r'\D'), '');

    if (cleanPhone.length < 8 || cleanPhone.length > 15) {
      _showErrorDialog(
        title: '⚠️ ${state.tr("mobile_number")}',
        message: '${state.tr("enter_mobile")} (e.g. 10 digits for India).',
      );
      return;
    }

    setState(() => _isSendingOtp = true);

    final fullNumber = _fullPhoneNumber;

    await FirebaseAuthService.instance.sendOtp(
      phoneNumber: fullNumber,
      forceResendingToken: _resendToken,
      timeout: const Duration(seconds: 60),

      onCodeSent: (String verificationId, int? resendToken) {
        if (!mounted) return;
        setState(() {
          _verificationId = verificationId;
          _resendToken = resendToken;
          _otpSent = true;
          _isSendingOtp = false;
        });

        _startCountdown(60);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF15803D),
            content: Row(
              children: [
                const Icon(Icons.mark_email_read_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'SMS OTP dispatched to $fullNumber. Please enter the 6-digit code.',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      },

      onVerificationCompleted: (credential) async {
        // Instant Android SMS retriever resolution
        if (!mounted) return;
        debugPrint('[LoginScreen] Android SMS auto-resolved credential.');
        try {
          setState(() => _isVerifyingOtp = true);
          final userCred = await FirebaseAuthService.instance.signInWithCredential(credential);
          final user = userCred.user;
          if (user != null && mounted) {
            await _onVerificationSuccess(state, user.uid, fullNumber);
          }
        } catch (e) {
          if (mounted) setState(() => _isVerifyingOtp = false);
          debugPrint('[LoginScreen] Auto-resolution sign in error: $e');
        }
      },

      onVerificationFailed: (String userMessage, String? errorCode) {
        if (!mounted) return;
        setState(() => _isSendingOtp = false);

        _showErrorDialog(
          title: 'SMS Delivery Issue',
          message: userMessage,
          errorCode: errorCode,
        );
      },

      onCodeAutoRetrievalTimeout: (String verificationId) {
        if (!mounted) return;
        _verificationId = verificationId;
      },
    );
  }

  Future<void> _verifyOtp(AppState state) async {
    final enteredOtp = _otpController.text.trim();

    if (enteredOtp.length != 6 || !RegExp(r'^\d{6}$').hasMatch(enteredOtp)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFDC2626),
          content: Text('⚠️ ${state.tr("enter_otp")} (6 digits)'),
        ),
      );
      return;
    }

    if (_verificationId == null || _verificationId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFDC2626),
          content: const Text('⚠️ No active verification session. Please tap "Send OTP" first.'),
        ),
      );
      return;
    }

    setState(() => _isVerifyingOtp = true);

    try {
      final userCred = await FirebaseAuthService.instance.verifyOtp(
        verificationId: _verificationId!,
        smsCode: enteredOtp,
      );

      final user = userCred.user;
      final uid = user?.uid ?? 'firebase_${DateTime.now().millisecondsSinceEpoch}';
      final phone = user?.phoneNumber ?? _fullPhoneNumber;

      if (!mounted) return;
      await _onVerificationSuccess(state, uid, phone);
    } on FirebaseAuthServiceException catch (e) {
      if (!mounted) return;
      setState(() => _isVerifyingOtp = false);
      _showErrorDialog(
        title: state.tr('invalid_otp_alert'),
        message: e.message,
        errorCode: e.code,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isVerifyingOtp = false);
      _showErrorDialog(
        title: 'Verification Failed',
        message: 'Could not verify the entered OTP: ${e.toString()}',
      );
    }
  }

  Future<void> _onVerificationSuccess(AppState state, String firebaseUid, String phone) async {
    // Save verified user and persist session in SQLite
    await state.loginWithFirebaseUser(
      firebaseUid: firebaseUid,
      phone: phone,
      role: _selectedRole,
    );

    if (!mounted) return;
    setState(() => _isVerifyingOtp = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF15803D),
        content: Text('✅ ${state.tr("otp_verified_success")}'),
      ),
    );

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const RoleRouter()),
      (route) => false,
    );
  }

  Future<void> _quickLogin(AppState state, String phone, UserRole role) async {
    setState(() => _isVerifyingOtp = true);
    await state.loginWithFirebaseUser(
      firebaseUid: 'quick_demo_${role.name}',
      phone: '+91$phone',
      role: role,
    );
    if (!mounted) return;
    setState(() => _isVerifyingOtp = false);

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const RoleRouter()),
      (route) => false,
    );
  }

  void _showErrorDialog({
    required String title,
    required String message,
    String? errorCode,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 26),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: const TextStyle(fontSize: 13, color: Color(0xFF334155), height: 1.4),
            ),
            if (errorCode != null && errorCode.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Code: $errorCode',
                  style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: Color(0xFF64748B)),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Language Switcher Row at Top
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.language_rounded, size: 20, color: Color(0xFF1E40AF)),
                      const SizedBox(width: 6),
                      Text(
                        state.tr('language'),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF)),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF93C5FD)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: state.currentLanguage,
                        isDense: true,
                        icon: const Icon(Icons.arrow_drop_down, size: 20, color: Color(0xFF1E40AF)),
                        items: const [
                          DropdownMenuItem(value: 'en', child: Text('English', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                          DropdownMenuItem(value: 'hi', child: Text('हिन्दी (Hindi)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                          DropdownMenuItem(value: 'hinglish', child: Text('Hinglish', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                          DropdownMenuItem(value: 'mr', child: Text('मराठी (Marathi)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                          DropdownMenuItem(value: 'gu', child: Text('ગુજરાતી (Gujarati)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                        ],
                        onChanged: (lang) {
                          if (lang != null) state.setLanguage(lang);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // App Brand Header
              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E40AF).withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.apartment_rounded,
                      size: 42,
                      color: Color(0xFF1E40AF),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                state.tr('app_title'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E40AF),
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                state.tr('app_subtitle'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 24),

              // Role Toggle Segment
              Text(
                state.tr('select_role'),
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black87),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildRoleButton(
                      UserRole.supervisor,
                      '${state.tr("supervisor")}\n(${state.tr("supervisor_desc")})',
                      Icons.record_voice_over_rounded,
                      const Color(0xFF1E40AF),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildRoleButton(
                      UserRole.contractor,
                      '${state.tr("contractor")}\n(${state.tr("contractor_desc")})',
                      Icons.dashboard_rounded,
                      const Color(0xFF1E40AF),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Destination indicator
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Icon(
                      _selectedRole == UserRole.contractor ? Icons.engineering_rounded : Icons.construction_rounded,
                      size: 18,
                      color: const Color(0xFF1E40AF),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _selectedRole == UserRole.contractor
                            ? 'Target: Contractor Project Overview & Analytics Dashboard'
                            : 'Target: Supervisor Daily Voice Logs & Site Workspace',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF334155)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Phone Number Input Section
              Text(
                state.tr('mobile_number'),
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: _otpSent ? Colors.grey.shade400 : const Color(0xFF93C5FD)),
                  borderRadius: BorderRadius.circular(12),
                  color: _otpSent ? Colors.grey.shade50 : Colors.white,
                ),
                child: Row(
                  children: [
                    // Country Code Dropdown
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(11),
                          bottomLeft: Radius.circular(11),
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedCountryCode,
                          icon: const Icon(Icons.arrow_drop_down, size: 18),
                          items: _countryCodes.map((item) {
                            return DropdownMenuItem<String>(
                              value: item['code'],
                              child: Text(
                                '${item['flag']} ${item['code']}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            );
                          }).toList(),
                          onChanged: _otpSent
                              ? null
                              : (val) {
                                  if (val != null) setState(() => _selectedCountryCode = val);
                                },
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _phoneController,
                        enabled: !_otpSent,
                        keyboardType: TextInputType.phone,
                        maxLength: 12,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          hintText: state.tr('enter_mobile'),
                          counterText: '',
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                      ),
                    ),
                    if (_otpSent)
                      IconButton(
                        tooltip: state.tr('change_phone'),
                        icon: const Icon(Icons.edit, size: 18, color: Color(0xFF1E40AF)),
                        onPressed: () {
                          setState(() {
                            _otpSent = false;
                            _otpController.clear();
                            _verificationId = null;
                            _countdownTimer?.cancel();
                            _countdownSeconds = 0;
                          });
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (!_otpSent) ...[
                // Send OTP Button
                ElevatedButton(
                  onPressed: _isSendingOtp ? null : () => _sendOtp(state),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E40AF),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 1,
                  ),
                  child: _isSendingOtp
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.2)),
                            SizedBox(width: 12),
                            Text('Sending Real SMS OTP...', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.sms_rounded, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              state.tr('send_otp'),
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                ),
              ] else ...[
                // OTP Input Section
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.security_rounded, color: Color(0xFF1E40AF), size: 18),
                              const SizedBox(width: 6),
                              Text(
                                state.tr('enter_otp'),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E40AF)),
                              ),
                            ],
                          ),
                          if (_countdownSeconds > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDBEAFE),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '⏱️ ${_countdownSeconds}s',
                                style: const TextStyle(color: Color(0xFF1E40AF), fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            )
                          else
                            TextButton.icon(
                              icon: const Icon(Icons.refresh_rounded, size: 16, color: Color(0xFF1E40AF)),
                              label: Text(
                                state.tr('resend_otp'),
                                style: const TextStyle(color: Color(0xFF1E40AF), fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              onPressed: _isSendingOtp ? null : () => _sendOtp(state),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Enter 6-digit verification code delivered via SMS to $_fullPhoneNumber',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 14),

                      // 6-digit OTP Input TextField
                      TextField(
                        controller: _otpController,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        autofocus: true,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        style: const TextStyle(
                          fontSize: 26,
                          letterSpacing: 10,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                        decoration: InputDecoration(
                          hintText: '• • • • • •',
                          hintStyle: TextStyle(letterSpacing: 8, color: Colors.grey.shade400),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(vertical: 14),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF93C5FD))),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF93C5FD))),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1E40AF), width: 2)),
                        ),
                        onChanged: (val) {
                          if (val.trim().length == 6) {
                            _verifyOtp(state);
                          }
                        },
                      ),
                      const SizedBox(height: 16),

                      // Verify & Login Button
                      ElevatedButton(
                        onPressed: _isVerifyingOtp ? null : () => _verifyOtp(state),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E40AF),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 1,
                        ),
                        child: _isVerifyingOtp
                            ? const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.2)),
                                  SizedBox(width: 12),
                                  Text('Verifying with Firebase...', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                                ],
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.verified_user_rounded, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    state.tr('verify_login'),
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Developer & Fast Testing Section
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.flash_on_rounded, size: 16, color: Color(0xFFF59E0B)),
                        const SizedBox(width: 4),
                        Text(
                          state.tr('quick_test_login'),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'One-click instant login for local testing or Firebase test credentials',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.record_voice_over_rounded, size: 16),
                            label: const Text('Supervisor', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1E40AF),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: _isVerifyingOtp ? null : () => _quickLogin(state, '9812345678', UserRole.supervisor),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.dashboard_rounded, size: 16),
                            label: const Text('Contractor', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF1E40AF),
                              side: const BorderSide(color: Color(0xFF1E40AF)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: _isVerifyingOtp ? null : () => _quickLogin(state, '9876543210', UserRole.contractor),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleButton(UserRole role, String label, IconData icon, Color activeColor) {
    final isSelected = _selectedRole == role;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedRole = role;
          if (role == UserRole.supervisor) {
            _phoneController.text = '9812345678';
          } else {
            _phoneController.text = '9876543210';
          }
          _otpSent = false;
          _otpController.clear();
          _verificationId = null;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected ? activeColor.withOpacity(0.08) : Colors.grey.shade50,
          border: Border.all(
            color: isSelected ? activeColor : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? activeColor : Colors.grey.shade600, size: 26),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? activeColor : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
