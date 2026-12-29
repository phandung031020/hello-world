import 'package:flutter_test/flutter_test.dart';
import 'package:nhachan/bill.dart';

Bill bill(DateTime due, {Cycle cycle = Cycle.monthly, int before = 3}) => Bill(
  id: 1,
  name: 'Tiền điện',
  dueDate: due,
  anchorDay: due.day,
  cycle: cycle,
  remindDaysBefore: before,
);

void main() {
  test('ngày 31 lùi về cuối tháng 2 rồi trở lại 31', () {
    final feb = bill(DateTime(2027, 1, 31)).paid();
    expect(feb.dueDate, DateTime(2027, 2, 28));
    expect(feb.paid().dueDate, DateTime(2027, 3, 31));
  });

  test('chu kỳ qua năm mới', () {
    expect(bill(DateTime(2026, 12, 15)).paid().dueDate, DateTime(2027, 1, 15));
    expect(
      bill(DateTime(2026, 11, 30), cycle: Cycle.quarterly).paid().dueDate,
      DateTime(2027, 2, 28),
    );
    expect(
      bill(DateTime(2028, 2, 29), cycle: Cycle.yearly).paid().dueDate,
      DateTime(2029, 2, 28),
    );
  });

  test('khoản một lần thì đánh dấu xong và không nhắc nữa', () {
    final done = bill(DateTime(2027, 1, 10), cycle: Cycle.once).paid();
    expect(done.isDone, isTrue);
    expect(done.reminders(DateTime(2027)), isEmpty);
  });

  test('nhắc trước hạn và đúng ngày, bỏ qua lúc đã qua', () {
    final b = bill(DateTime(2027, 1, 2));
    expect(b.reminders(DateTime(2026, 12, 1)), [
      DateTime(2026, 12, 30, 9),
      DateTime(2027, 1, 2, 9),
    ]);
    expect(b.reminders(DateTime(2027, 1, 1)), [DateTime(2027, 1, 2, 9)]);
    expect(
      bill(DateTime(2027, 1, 2), before: 0).reminders(DateTime(2026)),
      hasLength(1),
    );
  });

  test('số ngày tính theo lịch', () {
    expect(daysBetween(DateTime(2027, 1, 1, 23, 59), DateTime(2027, 1, 2)), 1);
  });

  test('định dạng tiền', () {
    expect(formatVnd(0), '0 đ');
    expect(formatVnd(500), '500 đ');
    expect(formatVnd(1234567), '1.234.567 đ');
  });

  test('lưu rồi đọc lại', () {
    final b = bill(DateTime(2027, 1, 31), cycle: Cycle.yearly);
    expect(Bill.fromJson(b.toJson()).toJson(), b.toJson());
  });
}
