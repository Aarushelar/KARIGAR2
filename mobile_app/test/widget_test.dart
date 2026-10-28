import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:mobile_app/main.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('Site Manager smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const SiteManagerApp());
    expect(find.byType(SiteManagerApp), findsOneWidget);
  });
}
