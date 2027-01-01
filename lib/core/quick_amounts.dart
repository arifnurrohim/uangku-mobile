import 'dart:convert';

const List<int> defaultQuickAmounts = [25000, 50000, 100000, 250000];
const int maxQuickAmounts = 12;

List<int> normalizeQuickAmounts(dynamic value) {
  if (value is! List) return List<int>.from(defaultQuickAmounts);
  final amounts = <int>[];
  for (final item in value) {
    final amount = item is int ? item : int.tryParse('$item');
    if (amount == null || amount <= 0 || amount > 999999999999999) continue;
    if (amounts.contains(amount)) continue;
    amounts.add(amount);
    if (amounts.length >= maxQuickAmounts) break;
  }
  return amounts;
}

List<int> parseQuickAmounts(String? raw) {
  if (raw == null || raw.isEmpty) return List<int>.from(defaultQuickAmounts);
  try {
    return normalizeQuickAmounts(jsonDecode(raw));
  } catch (_) {
    return List<int>.from(defaultQuickAmounts);
  }
}

String encodeQuickAmounts(List<int> amounts) => jsonEncode(amounts);
