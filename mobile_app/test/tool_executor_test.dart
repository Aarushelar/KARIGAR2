import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:mobile_app/services/local_db_service.dart';
import 'package:mobile_app/services/tool_executor.dart';
import 'package:mobile_app/services/ai_extractor_service.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('Tool Executor & Offline Local DB Integration Test', () async {
    final dbService = LocalDbService.instance;
    final db = await dbService.database;
    expect(db.isOpen, true);

    String? switchedSite;

    final executor = ToolExecutor(
      onSiteSwitchRequested: (siteName) => switchedSite = siteName,
      onConfirmationMessage: (_) {},
    );

    // 1. logLabour
    await executor.logLabour(siteId: 'site_1', trade: 'mistri', count: 6);
    final labourRows = await dbService.query('labour_attendance', where: 'trade = ?', whereArgs: ['mistri']);
    expect(labourRows.isNotEmpty, true);
    expect(labourRows.first['count'], 6);

    // 2. logMaterial
    await executor.logMaterial(siteId: 'site_1', item: 'cement', quantity: 20, unit: 'bag', action: 'received');
    final matRows = await dbService.query('materials', where: 'item = ?', whereArgs: ['cement']);
    expect(matRows.isNotEmpty, true);

    // 3. logExpense
    await executor.logExpense(siteId: 'site_1', payee: 'Raju', amount: 800, category: 'labour');
    final expRows = await dbService.query('expenses', where: 'payee = ?', whereArgs: ['Raju']);
    expect(expRows.isNotEmpty, true);
    expect(expRows.first['amount'], 800);

    // 4. logProgress
    await executor.logProgress(siteId: 'site_1', milestone: 'column', description: 'Column casting 80%', percentage: 80);
    final progRows = await dbService.query('progress_updates', where: 'milestone = ?', whereArgs: ['column']);
    expect(progRows.isNotEmpty, true);

    // 5. switchSite
    await executor.switchSite(siteName: 'Galaxy Heights (Site B)');
    expect(switchedSite, 'Galaxy Heights (Site B)');

    // 6. Confirmation Message Builder
    final confirmation = AiExtractorService.buildConfirmationMessage([
      {'type': 'labour', 'trade': 'mistri', 'count': 6},
      {'type': 'material', 'item': 'cement', 'quantity': 20, 'unit': 'bag', 'action': 'received'},
      {'type': 'expense', 'payee': 'Raju', 'amount': 800, 'category': 'labour'},
    ], 'Green Villa (Site A)');

    expect(confirmation.contains('✅ Logged for Green Villa (Site A):'), true);
    expect(confirmation.contains('6 Mistri attendance'), true);
    expect(confirmation.contains('20 bags Cement received'), true);
    expect(confirmation.contains('₹800 paid to Raju'), true);
    expect(confirmation.contains('Anything else?'), true);

    // 7. Verify sync_queue has entries
    final syncQueueRows = await dbService.query('sync_queue');
    expect(syncQueueRows.isNotEmpty, true);
  });
}
