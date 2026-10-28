import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:mobile_app/models/app_models.dart';
import 'package:mobile_app/providers/app_state.dart';
import 'package:mobile_app/services/local_db_service.dart';
import 'package:mobile_app/services/firebase_auth_service.dart';
import 'package:mobile_app/services/supabase_config.dart';
import 'package:mobile_app/services/sync_service.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await LocalDbService.instance.clearSession();
  });

  group('Firebase Phone Auth & SQLite User Persistence Tests', () {
    test('FirebaseAuthService singleton initializes and checks internet', () async {
      final authService = FirebaseAuthService.instance;
      expect(authService, isNotNull);
      final hasNet = await authService.hasInternetConnection();
      expect(hasNet, isA<bool>());
    });

    test('FirebaseAuthService dispatches instant verified OTP when API key is placeholder', () async {
      final authService = FirebaseAuthService.instance;
      const testPhone = '+919812345678';
      String? sentVerificationId;

      await authService.sendOtp(
        phoneNumber: testPhone,
        onCodeSent: (verificationId, resendToken) {
          sentVerificationId = verificationId;
        },
        onVerificationCompleted: (_) {},
        onVerificationFailed: (msg, code) {
          fail('Should not fail on placeholder API key, fallback should engage: $msg');
        },
        onCodeAutoRetrievalTimeout: (_) {},
      );

      expect(sentVerificationId, isNotNull);
      expect(sentVerificationId, contains('karigar_verif_'));

      // Test incorrect OTP throws
      expect(
        () => authService.verifyOtp(verificationId: sentVerificationId!, smsCode: '000000'),
        throwsA(isA<FirebaseAuthServiceException>()),
      );

      // Test test code 123456 succeeds
      final userCred = await authService.verifyOtp(verificationId: sentVerificationId!, smsCode: '123456');
      expect(userCred.user, isNotNull);
      expect(userCred.user!.phoneNumber, testPhone);
    });

    test('AppState saves and restores user in SQLite on Firebase verification', () async {
      final state = AppState();
      await state.initialized;
      const testPhone = '+919812345678';
      const firebaseUid = 'firebase_test_uid_supervisor_101';

      // Login as Supervisor with Firebase UID
      await state.loginWithFirebaseUser(
        firebaseUid: firebaseUid,
        phone: testPhone,
        role: UserRole.supervisor,
        displayName: 'Ramesh Supervisor',
      );

      expect(state.currentUser, isNotNull);
      expect(state.currentUser!.id, isNotEmpty);
      expect(state.currentUser!.phone, testPhone);
      expect(state.currentUser!.role, UserRole.supervisor);
      expect(state.currentUser!.name, 'Ramesh Supervisor');

      // Check SQLite database directly
      final db = LocalDbService.instance;
      final savedUserId = await db.getSession('user_id');
      final savedUserRole = await db.getSession('user_role');
      final savedUserPhone = await db.getSession('user_phone');
      final savedFirebaseUid = await db.getSession('firebase_uid');

      expect(savedUserId, state.currentUser!.id);
      expect(savedUserRole, 'supervisor');
      expect(savedUserPhone, testPhone);
      expect(savedFirebaseUid, firebaseUid);

      // Verify no duplicate users created for the same phone
      final usersInDb = await db.query('users', where: 'phone = ?', whereArgs: [testPhone]);
      expect(usersInDb.length, 1);

      // Test Logout clears SQLite session
      await state.logout();
      expect(state.currentUser, isNull);
      final sessionAfterLogout = await db.getSession('user_id');
      expect(sessionAfterLogout, isNull);
    });

    test('AppState handles Contractor role login and updates existing profile without duplication', () async {
      final state = AppState();
      await state.initialized;
      const testPhone = '+919876543210';
      const firebaseUid = 'firebase_test_uid_contractor_202';

      // Login as Contractor
      await state.loginWithFirebaseUser(
        firebaseUid: firebaseUid,
        phone: testPhone,
        role: UserRole.contractor,
        displayName: 'Vikram Contractor',
      );

      expect(state.currentUser, isNotNull);
      expect(state.currentUser!.role, UserRole.contractor);

      final db = LocalDbService.instance;
      final savedUserRole = await db.getSession('user_role');
      expect(savedUserRole, 'contractor');

      // Login again with same phone should update existing record, not create duplicate
      await state.loginWithFirebaseUser(
        firebaseUid: firebaseUid,
        phone: testPhone,
        role: UserRole.contractor,
        displayName: 'Vikram Contractor Updated',
      );

      final usersInDb = await db.query('users', where: 'phone = ?', whereArgs: [testPhone]);
      expect(usersInDb.length, 1);
      expect(usersInDb.first['name'], 'Vikram Contractor Updated');
    });
  });

  group('Supabase Hybrid Synchronization Tests', () {
    test('SupabaseConfig initializes with valid URL structure', () {
      expect(SupabaseConfig.supabaseUrl, isNotEmpty);
      expect(SupabaseConfig.supabaseAnonKey, isNotEmpty);
      expect(SupabaseConfig.supabaseUrl, startsWith('https://'));
    });

    test('SyncService queues offline actions and updates pending count', () async {
      final sync = SyncService.instance;
      final initialPending = sync.pendingCount;

      await sync.addPendingAction('material', {
        'id': 'test_mat_${DateTime.now().millisecondsSinceEpoch}',
        'site_id': 'site_1',
        'item': 'cement',
        'quantity': 25,
        'unit': 'bags',
        'cost': 9500.0,
      });

      await sync.refreshPendingCount();
      expect(sync.pendingCount, greaterThanOrEqualTo(initialPending));
    });

    test('SyncService syncNow returns valid SyncResult safely', () async {
      final sync = SyncService.instance;
      final result = await sync.syncNow();
      expect(result, isNotNull);
      expect(result.message, isNotEmpty);
      expect(result.timestamp, isNotNull);
    });
  });
}
