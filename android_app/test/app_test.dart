import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhachan/bill.dart';
import 'package:nhachan/bill_store.dart';
import 'package:nhachan/main.dart';
import 'package:nhachan/reminders.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class FakeReminders extends Reminders {
  List<Bill> scheduled = [];

  @override
  Future<bool> isEnabled() async => true;
  @override
  Future<void> requestPermission() async {}
  @override
  Future<void> reschedule(List<Bill> bills) async => scheduled = bills;
  @override
  Future<void> showTest() async {}
}

void main() {
  late FakeReminders reminders;
  late BillStore store;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    reminders = FakeReminders();
    store = BillStore(onSaved: reminders.reschedule);
  });

  testWidgets('thêm, trả, hoàn tác, xóa', (tester) async {
    await tester.pumpWidget(NhacHanApp(store: store, reminders: reminders));
    await tester.tap(find.text('Thêm'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Nhập tên khoản'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Tiền điện');
    await tester.enterText(find.byType(TextFormField).at(1), '350000');
    expect(find.text('350.000'), findsOneWidget);
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Tiền điện'), findsOneWidget);
    expect(find.text('Hôm nay'), findsOneWidget);
    expect(reminders.scheduled.single.amount, 350000);

    final due = store.bills.single.dueDate;
    await tester.tap(find.text('Đã trả'));
    await tester.pumpAndSettle();
    expect(store.bills.single.dueDate.isAfter(due), isTrue);
    await tester.tap(find.text('Hoàn tác'));
    await tester.pumpAndSettle();
    expect(store.bills.single.dueDate, due);

    // Mở lại app vẫn còn dữ liệu.
    final reopened = BillStore(onSaved: reminders.reschedule);
    await reopened.load();
    expect(reopened.bills.single.name, 'Tiền điện');

    await tester.tap(find.text('Tiền điện'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Xóa'));
    await tester.pumpAndSettle();
    expect(store.bills, isEmpty);
    expect(reminders.scheduled, isEmpty);
  });

  // Chỉ chạy khi cần xem giao diện:
  // SHOTS=1 flutter test --update-goldens test/app_test.dart
  testWidgets('chụp màn hình', skip: Platform.environment['SHOTS'] == null, (
    tester,
  ) async {
    final root = Platform.environment['FLUTTER_ROOT'];
    final fonts = '$root/bin/cache/artifacts/material_fonts';
    for (final (family, file) in [
      ('Roboto', 'Roboto-Regular.ttf'),
      ('MaterialIcons', 'MaterialIcons-Regular.otf'),
    ]) {
      final bytes = File('$fonts/$file').readAsBytesSync();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.8125;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    Bill sample(int id, String name, int days, int amount, Cycle cycle) {
      final due = DateTime(now.year, now.month, now.day + days);
      return Bill(
        id: id,
        name: name,
        dueDate: due,
        anchorDay: due.day,
        amount: amount,
        cycle: cycle,
      );
    }

    await store.replaceAll([
      sample(1, 'Tiền điện', -2, 350000, Cycle.monthly),
      sample(2, 'Tiền trọ', 1, 3500000, Cycle.monthly),
      sample(3, 'Netflix', 5, 260000, Cycle.monthly),
      sample(4, 'Đăng kiểm xe', 40, 0, Cycle.yearly),
    ]);
    await tester.pumpWidget(NhacHanApp(store: store, reminders: reminders));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('shots/list.png'),
    );
    await tester.tap(find.text('Tiền trọ'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('shots/form.png'),
    );
  });
}
