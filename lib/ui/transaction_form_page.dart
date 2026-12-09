import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../models.dart';
import '../state/app_state.dart';
import 'widgets.dart';

class TransactionFormPage extends StatefulWidget {
  final TransactionRecord? existing;

  const TransactionFormPage({super.key, this.existing});

  @override
  State<TransactionFormPage> createState() => _TransactionFormPageState();
}

class _TransactionFormPageState extends State<TransactionFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();

  late String _type;
  late DateTime _date;
  late TimeOfDay _time;
  String? _categoryId;
  bool _busy = false;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _type = existing?.type ?? 'expense';
    _date = DateTime.tryParse(existing?.date ?? '') ?? DateTime.now();
    final timeParts = (existing?.time ?? nowTime()).split(':');
    _time = TimeOfDay(
      hour: int.tryParse(timeParts.first) ?? DateTime.now().hour,
      minute: timeParts.length > 1 ? (int.tryParse(timeParts[1]) ?? 0) : 0,
    );
    _categoryId = existing?.categoryLocalId;
    if (existing != null) {
      _amount.text = existing.amount.toString();
      _note.text = existing.note;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save(List<CategoryRecord> categories) async {
    if (!_formKey.currentState!.validate()) return;
    if (_type == 'expense' && _categoryId == null) {
      _showError('Pilih kategori pengeluaran.');
      return;
    }
    final rawAmount = int.tryParse(_amount.text.replaceAll(RegExp(r'[^0-9]'), ''));
    if (rawAmount == null || rawAmount <= 0) {
      _showError('Nominal harus lebih dari 0.');
      return;
    }

    setState(() => _busy = true);
    try {
      CategoryRecord? category;
      if (_type == 'expense') {
        for (final item in categories) {
          if (item.localId == _categoryId) {
            category = item;
            break;
          }
        }
      }
      final dateString = '${_date.year}-${pad2(_date.month)}-${pad2(_date.day)}';
      final timeString = '${pad2(_time.hour)}:${pad2(_time.minute)}';
      final state = context.read<AppState>();
      if (_editing) {
        await state.updateTransaction(
          widget.existing!,
          type: _type,
          amount: rawAmount,
          note: _note.text.trim(),
          date: dateString,
          time: timeString,
          category: category,
        );
      } else {
        await state.addTransaction(
          type: _type,
          amount: rawAmount,
          note: _note.text.trim(),
          date: dateString,
          time: timeString,
          category: category,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      _showError('Gagal menyimpan: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: const Text('Transaksi ini akan dihapus dari perangkat dan server saat sinkron.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await context.read<AppState>().deleteTransaction(existing);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      _showError('Gagal menghapus: $error');
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit transaksi' : 'Catat transaksi'),
        actions: [
          if (_editing)
            IconButton(
              onPressed: _busy ? null : _delete,
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: 'Hapus',
            ),
        ],
      ),
      body: FutureBuilder<List<CategoryRecord>>(
        future: context.read<AppState>().categories(),
        builder: (context, snapshot) {
          final categories = snapshot.data ?? const <CategoryRecord>[];
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (_type == 'expense' &&
              _categoryId == null &&
              categories.isNotEmpty &&
              !_editing) {
            _categoryId = categories.first.localId;
          }
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'expense',
                      label: Text('Pengeluaran'),
                      icon: Icon(Icons.north_east_rounded),
                    ),
                    ButtonSegment(
                      value: 'income',
                      label: Text('Pemasukan'),
                      icon: Icon(Icons.south_west_rounded),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: (value) {
                    setState(() {
                      _type = value.first;
                      if (_type == 'income') _categoryId = null;
                    });
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _amount,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                  decoration: const InputDecoration(
                    labelText: 'Nominal',
                    prefixText: 'Rp ',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  validator: (value) {
                    final amount = int.tryParse((value ?? '').replaceAll(RegExp(r'[^0-9]'), ''));
                    if (amount == null || amount <= 0) return 'Masukkan nominal yang valid.';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                if (_type == 'expense') ...[
                  DropdownButtonFormField<String>(
                    value: categories.any((item) => item.localId == _categoryId)
                        ? _categoryId
                        : (categories.isEmpty ? null : categories.first.localId),
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Kategori',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: [
                      for (final category in categories)
                        DropdownMenuItem(
                          value: category.localId,
                          child: Row(
                            children: [
                              CategoryAvatar(category: category, size: 30),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(category.name, overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() => _categoryId = value),
                    validator: (value) => value == null ? 'Pilih kategori.' : null,
                  ),
                  if (categories.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Belum ada kategori. Tambahkan lewat menu Lainnya → Kategori.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.error,
                            ),
                      ),
                    ),
                  const SizedBox(height: 14),
                ],
                Row(
                  children: [
                    Expanded(
                      child: _PickerField(
                        label: 'Tanggal',
                        value: dateLabel(
                          '${_date.year}-${pad2(_date.month)}-${pad2(_date.day)}',
                        ),
                        icon: Icons.calendar_today_outlined,
                        onTap: _pickDate,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _PickerField(
                        label: 'Waktu',
                        value: _time.format(context),
                        icon: Icons.schedule_rounded,
                        onTap: _pickTime,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _note,
                  maxLength: 200,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                    prefixIcon: Icon(Icons.notes_rounded),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _busy ? null : () => _save(categories),
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_busy ? 'Menyimpan...' : 'Simpan'),
                ),
                const SizedBox(height: 10),
                Text(
                  'Perubahan disimpan lokal. Jika offline, data dikirim saat koneksi tersedia.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }
}

class _PickerField extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  const _PickerField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}
