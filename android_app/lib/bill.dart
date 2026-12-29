/// Chu kỳ lặp lại của một khoản.
enum Cycle {
  once('Một lần', 0),
  monthly('Hàng tháng', 1),
  quarterly('Mỗi 3 tháng', 3),
  yearly('Hàng năm', 12);

  const Cycle(this.label, this.months);

  final String label;

  /// Số tháng của một chu kỳ, 0 nếu không lặp lại.
  final int months;
}

class Bill {
  const Bill({
    required this.id,
    required this.name,
    required this.dueDate,
    required this.anchorDay,
    this.amount = 0,
    this.cycle = Cycle.monthly,
    this.remindDaysBefore = 3,
    this.note = '',
    this.isDone = false,
  });

  factory Bill.fromJson(Map<String, dynamic> json) => Bill(
    id: json['id'] as int,
    name: json['name'] as String,
    dueDate: DateTime.parse(json['dueDate'] as String),
    anchorDay: json['anchorDay'] as int,
    amount: json['amount'] as int,
    cycle: Cycle.values.byName(json['cycle'] as String),
    remindDaysBefore: json['remindDaysBefore'] as int,
    note: json['note'] as String,
    isDone: json['isDone'] as bool,
  );

  final int id;
  final String name;

  /// Ngày đến hạn, lúc 0 giờ theo giờ máy.
  final DateTime dueDate;

  /// Ngày trong tháng mà người dùng đã chọn, để khoản đến hạn ngày 31
  /// không bị kẹt ở ngày 28 sau tháng 2.
  final int anchorDay;

  /// Số tiền (đồng), 0 nếu không có.
  final int amount;
  final Cycle cycle;
  final int remindDaysBefore;
  final String note;
  final bool isDone;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'dueDate': dueDate.toIso8601String(),
    'anchorDay': anchorDay,
    'amount': amount,
    'cycle': cycle.name,
    'remindDaysBefore': remindDaysBefore,
    'note': note,
    'isDone': isDone,
  };

  Bill copyWith({DateTime? dueDate, bool? isDone}) => Bill(
    id: id,
    name: name,
    dueDate: dueDate ?? this.dueDate,
    anchorDay: anchorDay,
    amount: amount,
    cycle: cycle,
    remindDaysBefore: remindDaysBefore,
    note: note,
    isDone: isDone ?? this.isDone,
  );

  int daysLeft(DateTime now) => daysBetween(now, dueDate);

  /// Chuyển sang kỳ kế tiếp, hoặc đánh dấu xong nếu chỉ có một lần.
  Bill paid() {
    if (cycle.months == 0) return copyWith(isDone: true);
    final month = dueDate.month + cycle.months;
    // Ngày 0 của tháng sau là ngày cuối của tháng này.
    final lastDay = DateTime(dueDate.year, month + 1, 0).day;
    return copyWith(
      dueDate: DateTime(
        dueDate.year,
        month,
        anchorDay < lastDay ? anchorDay : lastDay,
      ),
    );
  }

  /// Các thời điểm cần nhắc còn ở tương lai: trước hạn vài ngày và đúng ngày.
  List<DateTime> reminders(DateTime now, {int hour = 9}) {
    if (isDone) return const [];
    return [
      for (final offset in {remindDaysBefore, 0})
        DateTime(dueDate.year, dueDate.month, dueDate.day - offset, hour),
    ].where((time) => time.isAfter(now)).toList();
  }
}

/// Số ngày theo lịch từ [from] đến [to], không phụ thuộc vào giờ.
int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

String daysText(int days) => switch (days) {
  < 0 => 'Quá hạn ${-days} ngày',
  0 => 'Hôm nay',
  1 => 'Ngày mai',
  _ => 'Còn $days ngày',
};

/// 1234567 -> 1.234.567
String groupDigits(int value) => value.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+$)'),
  (match) => '${match[1]}.',
);

String formatVnd(int value) => '${groupDigits(value)} đ';

String formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';
