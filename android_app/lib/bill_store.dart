import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bill.dart';

/// Giữ danh sách khoản, lưu xuống máy và báo cho phần nhắc hạn khi có thay đổi.
class BillStore extends ChangeNotifier {
  BillStore({required this.onSaved});

  static const _key = 'bills';

  final Future<void> Function(List<Bill> bills) onSaved;
  final _prefs = SharedPreferencesAsync();

  List<Bill> _bills = const [];

  /// Sắp theo ngày đến hạn.
  List<Bill> get bills => _bills;

  int get nextId =>
      _bills.fold(0, (max, bill) => bill.id > max ? bill.id : max) + 1;

  Future<void> load() async {
    final text = await _prefs.getString(_key);
    if (text != null) {
      _bills = [
        for (final item in jsonDecode(text) as List)
          Bill.fromJson(item as Map<String, dynamic>),
      ];
      notifyListeners();
    }
  }

  Future<void> put(Bill bill) =>
      replaceAll([..._bills.where((b) => b.id != bill.id), bill]);

  Future<void> remove(Bill bill) =>
      replaceAll(_bills.where((b) => b.id != bill.id).toList());

  Future<void> replaceAll(List<Bill> bills) async {
    _bills = [...bills]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    notifyListeners();
    await _prefs.setString(_key, jsonEncode(_bills));
    await onSaved(_bills);
  }
}
