import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'bill.dart';

sealed class BillFormResult {}

class BillSaved extends BillFormResult {
  BillSaved(this.bill);
  final Bill bill;
}

class BillDeleted extends BillFormResult {}

class BillFormPage extends StatefulWidget {
  const BillFormPage({super.key, this.bill, required this.newId});

  /// null khi thêm mới.
  final Bill? bill;
  final int newId;

  @override
  State<BillFormPage> createState() => _BillFormPageState();
}

class _BillFormPageState extends State<BillFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.bill?.name);
  late final _amount = TextEditingController(
    text: (widget.bill?.amount ?? 0) > 0
        ? groupDigits(widget.bill!.amount)
        : '',
  );
  late final _note = TextEditingController(text: widget.bill?.note);
  late DateTime _dueDate =
      widget.bill?.dueDate ?? DateUtils.dateOnly(DateTime.now());
  late Cycle _cycle = widget.bill?.cycle ?? Cycle.monthly;
  late int _remindDaysBefore = widget.bill?.remindDaysBefore ?? 3;
  late bool _isDone = widget.bill?.isDone ?? false;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final old = widget.bill;
    Navigator.of(context).pop(
      BillSaved(
        Bill(
          id: old?.id ?? widget.newId,
          name: _name.text.trim(),
          dueDate: _dueDate,
          // Chỉ đổi khi người dùng đổi ngày, để khoản ngày 31 vẫn giữ ngày 31.
          anchorDay: old != null && old.dueDate == _dueDate
              ? old.anchorDay
              : _dueDate.day,
          amount: int.tryParse(_amount.text.replaceAll('.', '')) ?? 0,
          cycle: _cycle,
          remindDaysBefore: _remindDaysBefore,
          note: _note.text.trim(),
          isDone: _isDone,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.bill == null ? 'Thêm khoản' : 'Sửa khoản'),
        actions: [
          if (widget.bill != null)
            IconButton(
              tooltip: 'Xóa',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => Navigator.of(context).pop(BillDeleted()),
            ),
          TextButton(onPressed: _save, child: const Text('Lưu')),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              autofocus: widget.bill == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Tên',
                hintText: 'Ví dụ: Tiền điện',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Nhập tên khoản' : null,
            ),
            gap,
            TextFormField(
              controller: _amount,
              keyboardType: TextInputType.number,
              inputFormatters: [_ThousandsFormatter()],
              decoration: const InputDecoration(
                labelText: 'Số tiền (không bắt buộc)',
                suffixText: 'đ',
                border: OutlineInputBorder(),
              ),
            ),
            gap,
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event),
              title: const Text('Ngày đến hạn'),
              trailing: Text(
                formatDate(_dueDate),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              onTap: _pickDate,
            ),
            gap,
            DropdownButtonFormField<Cycle>(
              initialValue: _cycle,
              decoration: const InputDecoration(
                labelText: 'Lặp lại',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final cycle in Cycle.values)
                  DropdownMenuItem(value: cycle, child: Text(cycle.label)),
              ],
              onChanged: (value) => setState(() => _cycle = value!),
            ),
            gap,
            DropdownButtonFormField<int>(
              initialValue: _remindDaysBefore,
              decoration: const InputDecoration(
                labelText: 'Nhắc trước',
                helperText:
                    'Nhắc khoảng 9 giờ sáng, và nhắc lại vào đúng ngày.',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final days in const [0, 1, 3, 7, 14, 30])
                  DropdownMenuItem(
                    value: days,
                    child: Text(days == 0 ? 'Chỉ đúng ngày' : '$days ngày'),
                  ),
              ],
              onChanged: (value) => setState(() => _remindDaysBefore = value!),
            ),
            gap,
            TextFormField(
              controller: _note,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Ghi chú',
                border: OutlineInputBorder(),
              ),
            ),
            if (widget.bill?.isDone ?? false)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Đã xong'),
                value: _isDone,
                onChanged: (value) => setState(() => _isDone = value),
              ),
          ],
        ),
      ),
    );
  }
}

/// Thêm dấu chấm hàng nghìn trong lúc gõ, tối đa 12 chữ số.
class _ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 12) return oldValue;
    final text = digits.isEmpty ? '' : groupDigits(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
