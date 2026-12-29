import 'package:material_ui/material_ui.dart';

import 'bill.dart';
import 'bill_form_page.dart';
import 'bill_store.dart';
import 'reminders.dart';

class BillListPage extends StatefulWidget {
  const BillListPage({super.key, required this.store, required this.reminders});

  final BillStore store;
  final Reminders reminders;

  @override
  State<BillListPage> createState() => _BillListPageState();
}

class _BillListPageState extends State<BillListPage> {
  late final AppLifecycleListener _lifecycle;
  bool _notificationsEnabled = true;

  BillStore get _store => widget.store;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _checkNotifications);
    _checkNotifications();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Cũng vẽ lại màn hình, để số ngày còn lại đúng khi mở app sang ngày mới.
  Future<void> _checkNotifications() async {
    final enabled = await widget.reminders.isEnabled();
    if (mounted) setState(() => _notificationsEnabled = enabled);
  }

  Future<void> _openForm([Bill? bill]) async {
    final result = await Navigator.of(context).push<BillFormResult>(
      MaterialPageRoute(
        builder: (_) => BillFormPage(bill: bill, newId: _store.nextId),
      ),
    );
    switch (result) {
      case null:
        return;
      case BillSaved(bill: final saved):
        await _store.put(saved);
        await widget.reminders.requestPermission();
        await _checkNotifications();
      case BillDeleted():
        _changeWithUndo('Đã xóa ${bill!.name}', () => _store.remove(bill));
    }
  }

  void _markPaid(Bill bill) {
    final next = bill.paid();
    _changeWithUndo(
      next.isDone
          ? 'Đã xong ${bill.name}'
          : '${bill.name}: kỳ tới ${formatDate(next.dueDate)}',
      () => _store.put(next),
    );
  }

  void _changeWithUndo(String message, Future<void> Function() change) {
    final before = _store.bills;
    change();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          persist: false,
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () => _store.replaceAll(before),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nhắc Hạn'),
        actions: [
          IconButton(
            tooltip: 'Thử thông báo',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () async {
              await widget.reminders.requestPermission();
              await widget.reminders.showTest();
              await _checkNotifications();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Thêm'),
      ),
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) => _buildList(context),
      ),
    );
  }

  Widget _buildList(BuildContext context) {
    final now = DateTime.now();
    final bills = _store.bills;
    final active = bills.where((b) => !b.isDone);
    final overdue = active.where((b) => b.daysLeft(now) < 0).toList();
    final later = active.where((b) => b.daysLeft(now) > 7).toList();
    final soon = active
        .where((b) => b.daysLeft(now) >= 0 && b.daysLeft(now) <= 7)
        .toList();
    final total = [...overdue, ...soon].fold(0, (sum, b) => sum + b.amount);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        if (!_notificationsEnabled)
          const Card(
            child: ListTile(
              leading: Icon(Icons.notifications_off_outlined),
              title: Text('Thông báo đang tắt'),
              subtitle: Text(
                'Bật trong Cài đặt > Thông báo > Nhắc Hạn để được nhắc.',
              ),
            ),
          ),
        if (bills.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 120),
            child: Text(
              'Chưa có khoản nào.\nBấm Thêm để tạo khoản đầu tiên.',
              textAlign: TextAlign.center,
            ),
          ),
        if (total > 0)
          Card.filled(
            child: ListTile(
              title: const Text('Cần trả trong 7 ngày tới'),
              subtitle: Text(
                formatVnd(total),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
          ),
        ..._section('Quá hạn', overdue, now),
        ..._section('7 ngày tới', soon, now),
        ..._section('Sau đó', later, now),
        ..._section('Đã xong', bills.where((b) => b.isDone).toList(), now),
      ],
    );
  }

  List<Widget> _section(String title, List<Bill> bills, DateTime now) => [
    if (bills.isNotEmpty)
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 4),
        child: Text(title, style: Theme.of(context).textTheme.titleSmall),
      ),
    for (final bill in bills)
      _BillCard(
        bill: bill,
        daysLeft: bill.daysLeft(now),
        onTap: () => _openForm(bill),
        onPaid: () => _markPaid(bill),
      ),
  ];
}

class _BillCard extends StatelessWidget {
  const _BillCard({
    required this.bill,
    required this.daysLeft,
    required this.onTap,
    required this.onPaid,
  });

  final Bill bill;
  final int daysLeft;
  final VoidCallback onTap;
  final VoidCallback onPaid;

  @override
  Widget build(BuildContext context) {
    final overdue = daysLeft < 0 && !bill.isDone;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        title: Text(bill.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (bill.amount > 0) Text(formatVnd(bill.amount)),
            Text('${formatDate(bill.dueDate)} · ${bill.cycle.label}'),
            if (!bill.isDone)
              Text(
                daysText(daysLeft),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: overdue ? Theme.of(context).colorScheme.error : null,
                ),
              ),
          ],
        ),
        trailing: bill.isDone
            ? const Icon(Icons.check)
            : FilledButton.tonal(
                onPressed: onPaid,
                child: const Text('Đã trả'),
              ),
      ),
    );
  }
}
