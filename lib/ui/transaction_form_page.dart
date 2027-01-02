import 'package:flutter/material.dart' hide Text;

import '../core/app_text.dart';
import '../core/i18n.dart';

import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/vehicles.dart';
import '../models.dart';
import '../state/app_state.dart';
import 'amount_calculator.dart';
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
  final _odometer = TextEditingController();
  final _liters = TextEditingController();
  final _tankLevel = TextEditingController();

  late String _type;
  late DateTime _date;
  late TimeOfDay _time;
  String? _categoryId;
  String _vehicleExpenseType = 'other';
  double _fuelLevelPercent = 100;
  double _fuelLevelLiters = 0;
  String? _tankKey;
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
      _vehicleExpenseType = existing.vehicleExpenseType.isEmpty
          ? 'other'
          : existing.vehicleExpenseType;
      _odometer.text = existing.odometer?.toString() ?? '';
      _liters.text = existing.liters?.toString() ?? '';
      _fuelLevelPercent =
          existing.fuelLevelPercent ?? (existing.fullTank ? 100 : 0);
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _odometer.dispose();
    _liters.dispose();
    _tankLevel.dispose();
    super.dispose();
  }

  double _round2(double value) => (value * 100).round() / 100;

  void _configureTank(CategoryRecord? category, {bool reset = false}) {
    final tankSize = category?.vehicleTankSize ?? 0;
    final key = '${category?.vehicleLocalId ?? ''}:${_round2(tankSize)}';
    if (!reset && _tankKey == key) return;
    _tankKey = key;
    if (tankSize <= 0) {
      _fuelLevelLiters = 0;
      _tankLevel.text = '';
      return;
    }
    if (reset) _fuelLevelPercent = 100;
    _fuelLevelLiters = _round2(tankSize * _fuelLevelPercent / 100);
    _tankLevel.text = litersText(_fuelLevelLiters);
  }

  Future<void> _save(List<CategoryRecord> categories) async {
    if (!_formKey.currentState!.validate()) return;
    if (_type == 'expense' && _categoryId == null) {
      _showError('Pilih kategori pengeluaran.');
      return;
    }
    final rawAmount = int.tryParse(
      _amount.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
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
      final dateString =
          '${_date.year}-${pad2(_date.month)}-${pad2(_date.day)}';
      final timeString = '${pad2(_time.hour)}:${pad2(_time.minute)}';
      final showVehicle =
          _type == 'expense' && category?.vehicleLocalId != null;
      double? fuelLevelPercent;
      var fullTank = true;
      if (showVehicle && _vehicleExpenseType == 'fuel') {
        final litersValue =
            double.tryParse(_liters.text.replaceAll(',', '.')) ?? 0;
        if (litersValue <= 0) {
          _showError('Jumlah liter wajib diisi untuk bahan bakar.');
          setState(() => _busy = false);
          return;
        }
        final tankSize = category!.vehicleTankSize;
        if (tankSize <= 0) {
          _showError(
            tr(
              'Atur kapasitas tangki kendaraan di menu Kendaraan untuk mencatat level tangki dalam liter.',
            ),
          );
          setState(() => _busy = false);
          return;
        }
        final rawLevel = _tankLevel.text.trim().replaceAll(',', '.');
        final levelLiters = double.tryParse(rawLevel);
        if (rawLevel.isEmpty ||
            levelLiters == null ||
            !levelLiters.isFinite ||
            levelLiters < 0 ||
            levelLiters > tankSize) {
          _showError(
            tr('Level tangki harus antara 0 dan {max} liter.')
                .replaceFirst('{max}', litersText(tankSize)),
          );
          setState(() => _busy = false);
          return;
        }
        final percent = ((levelLiters / tankSize) * 100).clamp(0.0, 100.0);
        fuelLevelPercent = _round2(percent);
        fullTank = levelLiters >= tankSize - 0.005;
      }
      final odometer = int.tryParse(_odometer.text);
      final liters = double.tryParse(_liters.text.replaceAll(',', '.'));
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
          vehicleLocalId: showVehicle ? category!.vehicleLocalId : null,
          vehicleExpenseType: showVehicle ? _vehicleExpenseType : '',
          odometer: showVehicle ? odometer : null,
          liters: showVehicle && _vehicleExpenseType == 'fuel' ? liters : null,
          fullTank: fullTank,
          fuelLevelPercent: fuelLevelPercent,
        );
      } else {
        await state.addTransaction(
          type: _type,
          amount: rawAmount,
          note: _note.text.trim(),
          date: dateString,
          time: timeString,
          category: category,
          vehicleLocalId: showVehicle ? category!.vehicleLocalId : null,
          vehicleExpenseType: showVehicle ? _vehicleExpenseType : '',
          odometer: showVehicle ? odometer : null,
          liters: showVehicle && _vehicleExpenseType == 'fuel' ? liters : null,
          fullTank: fullTank,
          fuelLevelPercent: fuelLevelPercent,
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
        content: const Text(
          'Transaksi ini akan dihapus dari perangkat dan server saat sinkron.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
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
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.read<AppState>();
    final showTime = _editing || appState.transactionTimeEnabled;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit transaksi' : 'Catat transaksi'),
        actions: [
          if (_editing)
            IconButton(
              onPressed: _busy ? null : _delete,
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: tr('Hapus'),
            ),
        ],
      ),
      body: FutureBuilder<List<CategoryRecord>>(
        future: appState.categories(),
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
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: InputDecoration(
                    labelText: tr('Nominal'),
                    prefixText: 'Rp ',
                    prefixIcon: Icon(Icons.payments_outlined),
                    suffixIcon: amountCalculatorButton(context, _amount),
                  ),
                  validator: (value) {
                    final amount = int.tryParse(
                      (value ?? '').replaceAll(RegExp(r'[^0-9]'), ''),
                    );
                    if (amount == null || amount <= 0)
                      return tr('Masukkan nominal yang valid.');
                    return null;
                  },
                ),
                if (appState.quickAmounts.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final amount in appState.quickAmounts)
                        ActionChip(
                          label: Text(rupiah(amount)),
                          onPressed: () {
                            _amount.text = amount.toString();
                            _amount.selection = TextSelection.collapsed(
                              offset: _amount.text.length,
                            );
                          },
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                if (_type == 'expense') ...[
                  DropdownButtonFormField<String>(
                    value: categories.any((item) => item.localId == _categoryId)
                        ? _categoryId
                        : (categories.isEmpty
                              ? null
                              : categories.first.localId),
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: tr('Kategori'),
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
                                child: Text(
                                  category.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      CategoryRecord? chosen;
                      for (final item in categories) {
                        if (item.localId == value) {
                          chosen = item;
                          break;
                        }
                      }
                      setState(() {
                        _categoryId = value;
                        if (chosen != null) {
                          _vehicleExpenseType = vehicleExpenseFromCategory(
                            chosen.name,
                          );
                        }
                      });
                      _configureTank(chosen, reset: true);
                    },
                    validator: (value) =>
                        value == null ? tr('Pilih kategori.') : null,
                  ),
                  if (categories.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Belum ada kategori. Tambahkan lewat menu Pengaturan → Kategori.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  if (appState.vehicleEnabled)
                    Builder(
                      builder: (context) {
                        CategoryRecord? selected;
                        for (final item in categories) {
                          if (item.localId == _categoryId) {
                            selected = item;
                            break;
                          }
                        }
                        final vehicle = selected;
                        if (vehicle == null || vehicle.vehicleLocalId == null) {
                          return const SizedBox.shrink();
                        }
                        _configureTank(vehicle);
                        final tankSize = vehicle.vehicleTankSize;
                        final fuel = _vehicleExpenseType == 'fuel';
                        final levelLiters = _fuelLevelLiters
                            .clamp(0.0, tankSize > 0 ? tankSize : 0.0)
                            .toDouble();
                        final percent = tankSize > 0
                            ? (levelLiters / tankSize * 100)
                                  .clamp(0.0, 100.0)
                                  .toDouble()
                            : 0.0;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: SurfaceCard(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      vehicle.vehicleKind == 'motorcycle'
                                          ? Icons.two_wheeler_rounded
                                          : Icons.directions_car_rounded,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Kendaraan terhubung',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(vehicle.vehicleName),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                DropdownButtonFormField<String>(
                                  value:
                                      vehicleExpenseTypes.contains(
                                        _vehicleExpenseType,
                                      )
                                      ? _vehicleExpenseType
                                      : 'other',
                                  decoration: InputDecoration(
                                    labelText: tr('Jenis biaya kendaraan'),
                                  ),
                                  items: [
                                    for (final type in vehicleExpenseTypes)
                                      DropdownMenuItem(
                                        value: type,
                                        child: Text(vehicleExpenseLabel(type)),
                                      ),
                                  ],
                                  onChanged: (value) => setState(
                                    () =>
                                        _vehicleExpenseType = value ?? 'other',
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _odometer,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: InputDecoration(
                                    labelText: tr('Odometer (km)'),
                                  ),
                                ),
                                if (fuel) ...[
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    controller: _liters,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9.]'),
                                      ),
                                    ],
                                    decoration: InputDecoration(
                                      labelText: tr('Jumlah liter'),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          tr('Level tangki setelah isi'),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (tankSize > 0)
                                        Text(
                                          '${percent.round()}%',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                    ],
                                  ),
                                  if (tankSize > 0) ...[
                                    Slider(
                                      value: levelLiters,
                                      min: 0,
                                      max: tankSize,
                                      label: '${litersText(levelLiters)} L',
                                      onChanged: (value) {
                                        final rounded = _round2(value);
                                        setState(() {
                                          _fuelLevelLiters = rounded;
                                          _fuelLevelPercent =
                                              (rounded / tankSize * 100)
                                                  .clamp(0.0, 100.0)
                                                  .toDouble();
                                          _tankLevel.text = litersText(rounded);
                                          _tankLevel.selection =
                                              TextSelection.collapsed(
                                                offset: _tankLevel.text.length,
                                              );
                                        });
                                      },
                                    ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '0 L',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                        Text(
                                          '${litersText(tankSize / 2)} L',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                        Text(
                                          '${litersText(tankSize)} L',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: _tankLevel,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(
                                          RegExp(r'[0-9.,]'),
                                        ),
                                      ],
                                      decoration: InputDecoration(
                                        labelText: tr(
                                          'Level tangki setelah isi (L)',
                                        ),
                                        suffixText: 'L',
                                      ),
                                      onChanged: (raw) {
                                        final value = double.tryParse(
                                          raw.replaceAll(',', '.'),
                                        );
                                        if (value == null || !value.isFinite)
                                          return;
                                        final clamped = value
                                            .clamp(0.0, tankSize)
                                            .toDouble();
                                        setState(() {
                                          _fuelLevelLiters = clamped;
                                          _fuelLevelPercent =
                                              (clamped / tankSize * 100)
                                                  .clamp(0.0, 100.0)
                                                  .toDouble();
                                        });
                                      },
                                    ),
                                  ] else
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        tr(
                                          'Atur kapasitas tangki kendaraan di menu Kendaraan untuk mencatat level tangki dalam liter.',
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
                if (showTime)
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
                  )
                else
                  _PickerField(
                    label: 'Tanggal',
                    value: dateLabel(
                      '${_date.year}-${pad2(_date.month)}-${pad2(_date.day)}',
                    ),
                    icon: Icons.calendar_today_outlined,
                    onTap: _pickDate,
                  ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _note,
                  maxLength: 200,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: tr('Catatan (opsional)'),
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
                  _editing
                      ? tr(
                          'Perubahan disimpan lokal. Jika offline, data dikirim saat koneksi tersedia.',
                        )
                      : tr(
                          'Transaksi baru disimpan lokal dan dikirim saat sinkron berikutnya.',
                        ),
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
        decoration: InputDecoration(
          labelText: tr(label),
          prefixIcon: Icon(icon),
        ),
        child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}
