import 'package:cafe_manager/app.dart';
import 'package:cafe_manager/data/journal_store.dart';
import 'package:cafe_manager/data/platform.dart';
import 'package:cafe_manager/domain/book.dart';
import 'package:cafe_manager/domain/ids.dart';
import 'package:cafe_manager/domain/models.dart';
import 'package:cafe_manager/domain/notifications.dart';
import 'package:cafe_manager/ui/controller.dart';
import 'package:cafe_manager/ui/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakePlatform implements PlatformServices {
  final List<String> whatsapp = [];
  @override
  Future<String> saveCopy(String filename, String content) async => '/tmp/$filename';
  @override
  Future<void> shareFile({required String filename, required String content, required String mimeType}) async {}
  @override
  Future<bool> sendWhatsApp(String text) async {
    whatsapp.add(text);
    return true;
  }

  @override
  Future<String?> pickTextFile() async => null;
  @override
  Future<String?> pickImageBase64() async => null;
}

Future<(AppController, MemoryJournalStore)> makeController({bool withProfile = false}) async {
  final journal = MemoryJournalStore();
  final book = await CafeBook.open(journal, ids: SequentialIdGenerator());
  if (withProfile) await book.createProfile(name: 'كافيه النيل');
  final c = AppController(
    book: book,
    platform: FakePlatform(),
    reminder: WeeklyReportReminder(const NoopNotificationBackend()),
  );
  return (c, journal);
}

void phone(WidgetTester tester, {double w = 360, double h = 800}) {
  tester.view.physicalSize = Size(w * 3, h * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('first run asks only for the café name, then opens the app', (tester) async {
    phone(tester);
    final (c, _) = await makeController();
    await tester.pumpWidget(CafeManagerApp(controller: c));
    await tester.pumpAndSettle();
    expect(find.text('اسم الكافيه'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'كافيه النيل');
    await tester.tap(find.text('ابدأ'));
    await tester.pumpAndSettle();
    expect(c.profile?.name, equals('كافيه النيل'));
    expect(find.text('فتح اليوم'), findsWidgets);
  });

  testWidgets('the app is right-to-left and money is shown left-to-right with English digits', (tester) async {
    phone(tester);
    final (c, _) = await makeController(withProfile: true);
    await c.book.openDay(openingCash: 123450);
    await tester.pumpWidget(CafeManagerApp(controller: c));
    await tester.pumpAndSettle();
    final rtl = Directionality.of(tester.element(find.text('اليوم').first));
    expect(rtl, equals(TextDirection.rtl));
    final money = find.byType(Money).first;
    final dir = tester.widget<Directionality>(find.descendant(of: money, matching: find.byType(Directionality)).first);
    expect(dir.textDirection, equals(TextDirection.ltr));
    // 1,234.50 is the opening cash; it is written with English digits
    expect(find.textContaining('1,234.50', findRichText: true), findsWidgets);
  });

  testWidgets('open the day, record a cash sale from the quick action: saved, then confirmed', (tester) async {
    phone(tester);
    final (c, _) = await makeController(withProfile: true);
    await tester.pumpWidget(CafeManagerApp(controller: c));
    await tester.pumpAndSettle();
    await tester.tap(find.text('فتح اليوم').last);
    await tester.pumpAndSettle();
    expect(c.data.openDay, isNotNull);

    await tester.scrollUntilVisible(find.text('بيع نقدي'), 200, scrollable: find.byType(Scrollable).first);
    // The scroll moves the button; wait for the frame, or the tap still uses the old position.
    await tester.pumpAndSettle();
    await tester.tap(find.text('بيع نقدي'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '500');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(c.data.txs.length, equals(1));
    expect(c.data.txs.values.first.amount, equals(50000));
    expect(c.data.txs.values.first.type, equals(TxType.cashSale));
    expect(find.text('تم تسجيل بيع نقدي'), findsOneWidget);
  });

  testWidgets('a failed save shows an error, saves nothing and never shows success', (tester) async {
    phone(tester);
    final (c, journal) = await makeController(withProfile: true);
    await c.book.openDay(openingCash: 0);
    await tester.pumpWidget(CafeManagerApp(controller: c));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('مصروف'), 200, scrollable: find.byType(Scrollable).first);
    // The scroll moves the button; wait for the frame, or the tap still uses the old position.
    await tester.pumpAndSettle();
    await tester.tap(find.text('مصروف'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '100');
    journal.failNextAppend = true;
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(c.data.txs.isEmpty, isTrue);
    expect(find.text('تعذر الحفظ ولم يتم تغيير أي بيانات. حاول مرة أخرى.'), findsOneWidget);
    expect(find.textContaining('تم تسجيل'), findsNothing);
  });

  testWidgets('an invalid amount is explained and nothing is saved', (tester) async {
    phone(tester);
    final (c, _) = await makeController(withProfile: true);
    await c.book.openDay(openingCash: 0);
    await tester.pumpWidget(CafeManagerApp(controller: c));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('بيع نقدي'), 200, scrollable: find.byType(Scrollable).first);
    // The scroll moves the button; wait for the frame, or the tap still uses the old position.
    await tester.pumpAndSettle();
    await tester.tap(find.text('بيع نقدي'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'abc');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.textContaining('اكتب مبلغًا صحيحًا'), findsWidgets);
    expect(c.data.txs.isEmpty, isTrue);
  });

  for (final size in const [(320.0, 640.0), (360.0, 780.0), (412.0, 915.0)]) {
    testWidgets('no layout overflow on a ${size.$1.toInt()}x${size.$2.toInt()} phone (today, accounts, team, shortages, more)', (tester) async {
      phone(tester, w: size.$1, h: size.$2);
      final (c, _) = await makeController(withProfile: true);
      final ali = await c.book.addEmployee(name: 'علي');
      final sup = await c.book.addParty(kind: PartyKind.supplier, name: 'محمود');
      await c.book.addParty(kind: PartyKind.customer, name: 'حسن');
      await c.book.addShortage(name: 'بن', quantity: 5, unit: 'كجم', supplierId: sup.id);
      await c.book.openDay(openingCash: 100000, custodianId: ali.id);
      await c.book.openShift(name: 'الصباحي', openingCash: 100000);
      await c.book.recordTx(type: TxType.supplierDelivery, amount: 200000, partyId: sup.id);
      await tester.pumpWidget(CafeManagerApp(controller: c));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final label in ['الحسابات', 'الفريق', 'النواقص', 'المزيد', 'اليوم']) {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'overflow on $label');
      }
    });
  }
}
