import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:haselati_app/main.dart';
import 'package:haselati_app/models/models.dart';
import 'package:haselati_app/state/app_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.haselati.haselati_app/native');
  String? storedJson;

  setUp(() {
    storedJson = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'readData':
          return storedJson;
        case 'writeData':
          final args = call.arguments as Map<dynamic, dynamic>;
          storedJson = args['content'] as String?;
          return true;
        case 'shareText':
          return true;
        case 'saveExportFile':
          return 'التنزيلات/Haselati/test.csv';
        default:
          return null;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('AppController calculations & sorting', () {
    test('calculates total income, expenses, net profit, and breakdowns',
        () async {
      final ctrl = AppController();
      await ctrl.init();
      await ctrl.clearAllEntries();

      final now = DateTime.now();
      await ctrl.addEntry(EntryRecord(
        id: 'i1',
        type: TransactionType.income,
        amount: 200,
        dateTime: now,
        appId: 'jahez',
        orderCount: 10,
      ));
      await ctrl.addEntry(EntryRecord(
        id: 'i2',
        type: TransactionType.income,
        amount: 100,
        dateTime: now,
        appId: 'keeta',
        orderCount: 5,
      ));
      await ctrl.addEntry(EntryRecord(
        id: 'e1',
        type: TransactionType.expense,
        amount: 60,
        dateTime: now,
        categoryId: 'fuel',
      ));
      await ctrl.addEntry(EntryRecord(
        id: 'e2',
        type: TransactionType.expense,
        amount: 40,
        dateTime: now,
        categoryId: 'repair',
      ));

      final all = ctrl.allEntries;
      expect(ctrl.totalIncomeOf(all), 300);
      expect(ctrl.totalExpenseOf(all), 100);
      expect(ctrl.netProfitOf(all), 200);
      expect(ctrl.totalOrdersOf(all), 15);
      expect(ctrl.fuelTotalOf(all), 60);
      expect(ctrl.maintenanceTotalOf(all), 40);

      final appBreak = ctrl.incomeBreakdownByApp(all);
      expect(appBreak.first.id, 'jahez');
      expect(appBreak.first.amount, 200);
      expect(appBreak.last.id, 'keeta');

      final expBreak = ctrl.expenseBreakdownByCategory(all);
      expect(expBreak.first.id, 'fuel');
      expect(expBreak.last.id, 'repair');

      // Delete & undo
      await ctrl.deleteEntry('e1');
      expect(ctrl.totalExpenseOf(ctrl.allEntries), 40);
      await ctrl.undoDelete();
      expect(ctrl.totalExpenseOf(ctrl.allEntries), 100);

      // JSON backup roundtrip
      final backup = ctrl.exportJsonBackup();
      await ctrl.clearAllEntries();
      expect(ctrl.allEntries, isEmpty);
      final err = await ctrl.importJsonBackup(backup);
      expect(err, isNull);
      expect(ctrl.allEntries.length, 4);
      expect(ctrl.netProfitOf(ctrl.allEntries), 200);

      // CSV includes UTF-8 BOM and Arabic headers
      final csv = ctrl.buildCsv(ctrl.allEntries);
      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(csv.contains('جاهز'), isTrue);
      expect(csv.contains('بنزين ووقود'), isTrue);
    });
  });

  testWidgets('HaselatiApp renders Arabic RTL dashboard and navigation',
      (WidgetTester tester) async {
    final ctrl = AppController();
    await ctrl.init();

    await tester.pumpWidget(HaselatiApp(controller: ctrl));
    await tester.pumpAndSettle();

    expect(find.text('حصيلتي'), findsOneWidget);
    expect(find.text('إجمالي الدخل'), findsOneWidget);
    expect(find.text('إجمالي الخسائر'), findsOneWidget);
    expect(find.text('إضافة عملية'), findsOneWidget);

    // Navigate to Entries tab
    await tester.tap(find.text('السجل والفرز'));
    await tester.pumpAndSettle();
    expect(find.text('السجل والفرز'), findsWidgets);

    // Navigate to Reports tab
    await tester.tap(find.text('التقارير'));
    await tester.pumpAndSettle();
    expect(find.text('التقارير والفرز'), findsOneWidget);
    final reportsScrollable = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text('فرز الأرباح حسب التطبيق'),
      250,
      scrollable: reportsScrollable.first,
    );
    expect(find.text('فرز الأرباح حسب التطبيق'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('فرز الخسائر والمصاريف حسب الفئة'),
      250,
      scrollable: reportsScrollable.first,
    );
    expect(find.text('فرز الخسائر والمصاريف حسب الفئة'), findsOneWidget);

    // Navigate to Settings tab
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    expect(find.text('العملة'), findsOneWidget);
    expect(find.text('تطبيقات التوصيل'), findsOneWidget);
  });
}
