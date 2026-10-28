import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/services/otp_service.dart';
import 'package:mobile_app/services/app_translations.dart';
import 'package:mobile_app/services/ai_extractor_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Real-Time OTP Service Tests', () {
    test('Generates real-time 6-digit OTP and verifies accurately', () async {
      final otpService = OtpService.instance;
      const testPhone = '9876543210';

      final otpCode = await otpService.sendRealTimeOtp(testPhone);

      expect(otpCode.length, 6);
      expect(int.tryParse(otpCode), isNotNull);
      expect(otpService.hasActiveOtp, isTrue);

      // Verify with wrong OTP
      final wrongRes = otpService.verifyOtp(rawPhone: testPhone, enteredOtp: '000000');
      expect(wrongRes.isSuccess, isFalse);

      // Verify with correct OTP
      final correctRes = otpService.verifyOtp(rawPhone: testPhone, enteredOtp: otpCode);
      expect(correctRes.isSuccess, isTrue);
      expect(correctRes.enteredPhone, testPhone);
    });

    test('Verifies quick test login code 123456', () async {
      final otpService = OtpService.instance;
      const testPhone = '9812345678';

      await otpService.sendRealTimeOtp(testPhone);
      final res = otpService.verifyOtp(rawPhone: testPhone, enteredOtp: '123456');
      expect(res.isSuccess, isTrue);
    });
  });

  group('Multi-Language Translation Tests', () {
    final languages = ['en', 'hi', 'hinglish', 'mr', 'gu'];
    final criticalKeys = [
      'app_title',
      'supervisor',
      'contractor',
      'send_otp',
      'verify_login',
      'all_sites',
      'active_sites',
      'materials',
      'labour',
      'expenses',
      'progress',
      'reports',
      'payments',
      'spend_today',
      'workers_on_site',
      'logout',
    ];

    for (final lang in languages) {
      test('Language "$lang" contains all critical keys', () {
        for (final key in criticalKeys) {
          final translated = AppTranslations.tr(key, lang);
          expect(translated, isNotEmpty);
          expect(translated, isNot(key)); // Ensure translation is resolved
        }
      });
    }

    test('Marathi translations verify correctly', () {
      expect(AppTranslations.tr('supervisor', 'mr'), 'सुपरवायझर');
      expect(AppTranslations.tr('materials', 'mr'), 'साहित्य (मटेरियल)');
      expect(AppTranslations.tr('labour', 'mr'), 'मजूर (कामगार)');
      expect(AppTranslations.tr('progress', 'mr'), 'प्रगती (काम)');
      expect(AppTranslations.tr('send_otp', 'mr'), 'ओटीपी पाठवा');
    });

    test('Gujarati translations verify correctly', () {
      expect(AppTranslations.tr('supervisor', 'gu'), 'સુપરવાઇઝર');
      expect(AppTranslations.tr('materials', 'gu'), 'સામાન (મટીરિયલ)');
      expect(AppTranslations.tr('labour', 'gu'), 'મજૂર (કારીગર)');
      expect(AppTranslations.tr('progress', 'gu'), 'કામની પ્રગતિ');
      expect(AppTranslations.tr('send_otp', 'gu'), 'ઓટીપી મોકલો');
    });
  });

  group('Multi-Lingual Voice AI Extraction Tests', () {
    final aiService = AiExtractorService.instance;

    test('Extracts Marathi voice input: Labour, Cement, and Fuel expense', () async {
      const voiceText = 'आज 6 मिस्त्री आणि 8 मजूर आले. 50 गोणी सिमेंट आले आणि 2000 रुपये डिझेल भरले';
      final result = await aiService.extractIntent(
        text: voiceText,
        siteName: 'Green Villa (Site A)',
        siteId: 'site_1',
      );

      expect(result.actions.isNotEmpty, isTrue);

      final hasMistri = result.actions.any((a) => a['type'] == 'labour' && a['trade'] == 'mistri' && a['count'] == 6);
      expect(hasMistri, isTrue);

      final hasCement = result.actions.any((a) => a['type'] == 'material' && a['item'] == 'cement' && a['quantity'] == 50.0);
      expect(hasCement, isTrue);

      final hasExpense = result.actions.any((a) => a['type'] == 'expense' && a['amount'] == 2000);
      expect(hasExpense, isTrue);
    });

    test('Extracts Gujarati voice input: Mason and Labour count', () async {
      const voiceText = 'આજે 4 કડિયા અને 6 મજૂર આવ્યા. 30 ગુણી સિમેન્ટ આવ્યું';
      final result = await aiService.extractIntent(
        text: voiceText,
        siteName: 'Galaxy Heights (Site B)',
        siteId: 'site_2',
      );

      expect(result.actions.isNotEmpty, isTrue);
      final hasKadiya = result.actions.any((a) => a['type'] == 'labour' && a['trade'] == 'mistri' && a['count'] == 4);
      expect(hasKadiya, isTrue);
      final hasCement = result.actions.any((a) => a['type'] == 'material' && a['item'] == 'cement' && a['quantity'] == 30.0);
      expect(hasCement, isTrue);
    });

    test('Extracts stage progress from Marathi voice command', () async {
      const voiceText = 'स्लॅब चे काम 80% पूर्ण झाले';
      final result = await aiService.extractIntent(
        text: voiceText,
        siteName: 'Green Villa (Site A)',
        siteId: 'site_1',
      );

      final hasProgress = result.actions.any((a) => a['type'] == 'stage_progress' && a['stage_name'] == 'Slab Casting' && a['percentage'] == 80);
      expect(hasProgress, isTrue);
    });

    test('Detects emergency hazard in Hindi/Marathi', () async {
      const voiceText = 'साइटवर अपघात झाला, कामगार पडला आणि जखम झाली दवाखाना न्या';
      final result = await aiService.extractIntent(
        text: voiceText,
        siteName: 'Green Villa (Site A)',
        siteId: 'site_1',
      );

      final hasEmergency = result.actions.any((a) => a['type'] == 'emergency');
      expect(hasEmergency, isTrue);
    });

    test('Extracts Team Calling intent across Hindi, Marathi, and Gujarati', () async {
      final call1 = await aiService.extractIntent(
        text: 'Call contractor immediately for material delivery',
        siteName: 'Green Villa',
        siteId: 'site_1',
      );
      final hasCall1 = call1.actions.any((a) => a['type'] == 'call' && a['contactName'] == 'Contractor');
      expect(hasCall1, isTrue);

      final call2 = await aiService.extractIntent(
        text: 'सुपरवायझरला फोन लावा आणि विचार',
        siteName: 'Green Villa',
        siteId: 'site_1',
      );
      final hasCall2 = call2.actions.any((a) => a['type'] == 'call' && a['contactName'] == 'Supervisor');
      expect(hasCall2, isTrue);

      final call3 = await aiService.extractIntent(
        text: 'કોન્ટ્રાક્ટર ને ફોન કરો',
        siteName: 'Green Villa',
        siteId: 'site_1',
      );
      final hasCall3 = call3.actions.any((a) => a['type'] == 'call' && a['contactName'] == 'Contractor');
      expect(hasCall3, isTrue);
    });

    test('Extracts multi-lingual Expenses (Chai, Diesel, Freight, Bhada)', () async {
      final exp1 = await aiService.extractIntent(
        text: '500 rupaye chai nashta diya Raju ko',
        siteName: 'Green Villa',
        siteId: 'site_1',
      );
      final hasExp1 = exp1.actions.any((a) => a['type'] == 'expense' && a['amount'] == 500.0);
      expect(hasExp1, isTrue);

      final exp2 = await aiService.extractIntent(
        text: 'जेनेरेटरसाठी 1200 डिझेल खर्च झाला',
        siteName: 'Green Villa',
        siteId: 'site_1',
      );
      final hasExp2 = exp2.actions.any((a) => a['type'] == 'expense' && a['amount'] == 1200.0);
      expect(hasExp2, isTrue);

      final exp3 = await aiService.extractIntent(
        text: 'ટેમ્પો ભાડું 800 આપ્યા',
        siteName: 'Green Villa',
        siteId: 'site_1',
      );
      final hasExp3 = exp3.actions.any((a) => a['type'] == 'expense' && a['amount'] == 800.0);
      expect(hasExp3, isTrue);
    });
  });
}
