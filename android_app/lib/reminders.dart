import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'bill.dart';

class Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'due_dates',
      'Nhắc đến hạn',
      channelDescription: 'Nhắc các khoản sắp đến hạn',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation();

  Future<void> init() => _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
    ),
  );

  Future<bool> isEnabled() async =>
      await _android?.areNotificationsEnabled() ?? true;

  Future<void> requestPermission() async =>
      _android?.requestNotificationsPermission();

  /// Đặt lại toàn bộ thông báo theo dữ liệu hiện tại.
  Future<void> reschedule(List<Bill> bills) async {
    await _plugin.cancelAllPendingNotifications();
    final now = DateTime.now();
    for (final bill in bills) {
      for (final time in bill.reminders(now)) {
        final days = daysBetween(time, bill.dueDate);
        final when = days == 0 ? 'Đến hạn hôm nay' : 'Còn $days ngày nữa';
        await _plugin.zonedSchedule(
          // Mỗi khoản có hai mã: một cho nhắc trước, một cho đúng ngày.
          id: bill.id * 2 + (days == 0 ? 0 : 1),
          title: bill.name,
          body: bill.amount > 0 ? '$when · ${formatVnd(bill.amount)}' : when,
          // Đổi sang UTC vẫn giữ đúng thời điểm nên không cần dữ liệu múi giờ.
          scheduledDate: tz.TZDateTime.from(time, tz.UTC),
          notificationDetails: _details,
          // Có thể trễ một chút, đổi lại không cần xin quyền báo thức chính xác.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
  }

  Future<void> showTest() => _plugin.show(
    id: 0,
    title: 'Nhắc Hạn',
    body: 'Thông báo đang hoạt động.',
    notificationDetails: _details,
  );
}
