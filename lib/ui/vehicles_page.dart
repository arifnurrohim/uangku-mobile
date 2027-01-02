import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_text.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../core/vehicles.dart';
import '../models.dart';
import '../state/app_state.dart';
import 'transaction_form_page.dart';
import 'widgets.dart';

class VehiclesPage extends StatefulWidget {
  final bool embedded;

  const VehiclesPage({super.key, this.embedded = false});

  @override
  State<VehiclesPage> createState() => VehiclesPageState();
}

class VehiclesPageState extends State<VehiclesPage> {
  int _reload = 0;

  Future<void> openVehicleForm() => _openVehicleForm(context);

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final body = FutureBuilder<List<Object>>(
      key: ValueKey(_reload),
      future: Future.wait<Object>([state.vehicles(), state.categories()]),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final vehicles =
            (snapshot.data?[0] as List<VehicleRecord>?) ??
            const <VehicleRecord>[];
        final categories =
            (snapshot.data?[1] as List<CategoryRecord>?) ??
            const <CategoryRecord>[];
        return ListView(
          padding: EdgeInsets.fromLTRB(16, 12, 16, widget.embedded ? 110 : 40),
          children: [
            if (vehicles.isEmpty)
              SurfaceCard(
                child: Column(
                  children: [
                    const Icon(Icons.directions_car_outlined, size: 42),
                    const SizedBox(height: 10),
                    Text(
                      'Belum ada kendaraan',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tambahkan kendaraan untuk mencatat bahan bakar, servis, dan biaya perawatan.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => _openVehicleForm(context),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Tambah kendaraan'),
                    ),
                  ],
                ),
              )
            else
              for (final vehicle in vehicles) ...[
                _VehicleCard(
                  vehicle: vehicle,
                  onOpen: () => _openDetail(context, vehicle),
                  onEdit: () => _openVehicleForm(context, vehicle: vehicle),
                  onDelete: () => _deleteVehicle(context, vehicle),
                ),
                const SizedBox(height: 10),
              ],
            const SizedBox(height: 14),
            const SectionHeader(title: 'Kategori → Kendaraan'),
            const SizedBox(height: 8),
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Hubungkan kendaraan ke kategori agar transaksi baru di kategori itu bisa mencatat BBM dan odometer.',
                  ),
                  const SizedBox(height: 8),
                  for (final category in categories)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          CategoryAvatar(category: category, size: 34),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  category.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  category.vehicleLocalId == null
                                      ? 'Belum terhubung ke kendaraan.'
                                      : 'Transaksi baru di kategori ini terhubung ke kendaraan.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          DropdownButton<String>(
                            value: category.vehicleLocalId ?? '',
                            underline: const SizedBox.shrink(),
                            items: [
                              DropdownMenuItem(
                                value: '',
                                child: Text(tr('Tanpa kendaraan')),
                              ),
                              for (final vehicle in vehicles)
                                DropdownMenuItem(
                                  value: vehicle.localId,
                                  child: Text(vehicle.name),
                                ),
                            ],
                            onChanged: (value) async {
                              await context.read<AppState>().setCategoryVehicle(
                                category,
                                value == null || value.isEmpty ? null : value,
                              );
                              if (mounted) setState(() => _reload++);
                            },
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kendaraan'),
        actions: [
          IconButton(
            onPressed: openVehicleForm,
            tooltip: tr('Tambah kendaraan'),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: body,
    );
  }

  void _openDetail(BuildContext context, VehicleRecord vehicle) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VehicleDetailPage(vehicle: vehicle),
      ),
    );
  }

  Future<void> _openVehicleForm(
    BuildContext context, {
    VehicleRecord? vehicle,
  }) async {
    final result = await showDialog<VehicleRecord>(
      context: context,
      builder: (_) => _VehicleFormDialog(vehicle: vehicle),
    );
    if (result == null || !context.mounted) return;
    final state = context.read<AppState>();
    if (vehicle == null) {
      await state.addVehicle(result);
    } else {
      await state.updateVehicle(vehicle, result);
    }
    if (mounted) setState(() => _reload++);
  }

  Future<void> _deleteVehicle(
    BuildContext context,
    VehicleRecord vehicle,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus kendaraan?'),
        content: const Text(
          'Hapus kendaraan ini? Semua catatan biaya kendaraan ini juga akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await context.read<AppState>().deleteVehicle(vehicle);
    if (mounted) setState(() => _reload++);
  }
}

class _VehicleCard extends StatelessWidget {
  final VehicleRecord vehicle;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _VehicleCard({
    required this.vehicle,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final plate = vehicle.plate.isEmpty ? '' : ' · ${vehicle.plate}';
    return SurfaceCard(
      child: Column(
        children: [
          InkWell(
            onTap: onOpen,
            child: Row(
              children: [
                CircleAvatar(
                  child: Icon(
                    vehicle.kind == 'motorcycle'
                        ? Icons.two_wheeler_rounded
                        : Icons.directions_car_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle.name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${vehicleKindLabel(vehicle.kind)} · ${vehicleFuelLabel(vehicle.fuelType)}$plate',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const Divider(height: 20),
          FutureBuilder<VehicleSummary>(
            future: context.read<AppState>().vehicleSummary(vehicle.localId),
            builder: (context, snapshot) {
              final summary = snapshot.data;
              return Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      label: 'Total BBM',
                      value: summary == null ? '-' : rupiah(summary.fuelCost),
                    ),
                  ),
                  Expanded(
                    child: _MiniStat(
                      label: 'Odometer saat ini',
                      value: summary == null
                          ? '-'
                          : '${decimalNumber(summary.lastOdometer)} km',
                    ),
                  ),
                  Expanded(
                    child: _MiniStat(
                      label: 'Terakhir isi',
                      value: summary == null
                          ? '-'
                          : '${summary.lastFuelLevel}%',
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'edit', child: Text(tr('Edit'))),
                      PopupMenuItem(value: 'delete', child: Text(tr('Hapus'))),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class VehicleDetailPage extends StatelessWidget {
  final VehicleRecord vehicle;

  const VehicleDetailPage({super.key, required this.vehicle});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(vehicle.name)),
      body: FutureBuilder<List<Object>>(
        future: Future.wait<Object>([
          state.vehicleSummary(vehicle.localId),
          state.vehicleTransactions(vehicle.localId),
        ]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final summary =
              snapshot.data?[0] as VehicleSummary? ?? const VehicleSummary();
          final transactions =
              (snapshot.data?[1] as List<TransactionRecord>?) ??
              const <TransactionRecord>[];
          final recent = transactions.take(20).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            children: [
              SurfaceCard(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      child: Icon(
                        vehicle.kind == 'motorcycle'
                            ? Icons.two_wheeler_rounded
                            : Icons.directions_car_rounded,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vehicle.name,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${vehicleKindLabel(vehicle.kind)} · ${vehicleFuelLabel(vehicle.fuelType)}'
                            '${vehicle.plate.isEmpty ? '' : ' · ${vehicle.plate}'}',
                          ),
                          if (vehicle.tankSize > 0)
                            Text('${vehicle.tankSize.toStringAsFixed(2)} L'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Total biaya',
                      value: rupiah(summary.totalCost),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      label: 'Total BBM',
                      value: rupiah(summary.fuelCost),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Jumlah isi',
                      value: '${summary.fuelCount}x',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      label: 'Total liter',
                      value: '${summary.totalLiters.toStringAsFixed(2)} L',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Odometer saat ini',
                      value: '${decimalNumber(summary.lastOdometer)} km',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      label: 'Odometer awal',
                      value: '${decimalNumber(vehicle.odometerStart)} km',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Rata-rata konsumsi',
                      value: summary.averageConsumption == null
                          ? '—'
                          : '${summary.averageConsumption!.toStringAsFixed(2)} L/100km',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      label: 'Konsumsi terakhir',
                      value: summary.lastConsumption == null
                          ? '—'
                          : '${summary.lastConsumption!.toStringAsFixed(2)} L/100km',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SurfaceCard(
                child: Row(
                  children: [
                    Icon(
                      Icons.build_circle_outlined,
                      color: summary.oilStatus == 'critical'
                          ? Theme.of(context).colorScheme.error
                          : summary.oilStatus == 'warning'
                          ? warningColor(context)
                          : Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pengingat perawatan',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(_oilTitle(summary)),
                          if (_oilDetail(summary).isNotEmpty)
                            Text(
                              _oilDetail(summary),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const SectionHeader(title: 'Riwayat biaya'),
              const SizedBox(height: 8),
              if (recent.isEmpty)
                const SurfaceCard(child: Text('Belum ada biaya kendaraan.'))
              else
                SurfaceCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final tx in recent)
                        ListTile(
                          leading: CircleAvatar(
                            child: Icon(
                              tx.vehicleExpenseType == 'fuel'
                                  ? Icons.local_gas_station_rounded
                                  : Icons.build_rounded,
                            ),
                          ),
                          title: Text(
                            vehicleExpenseLabel(tx.vehicleExpenseType),
                          ),
                          subtitle: Text(
                            '${dateLabel(tx.date)}'
                            '${tx.odometer == null ? '' : ' · ${decimalNumber(tx.odometer!)} km'}'
                            '${tx.liters == null ? '' : ' · ${tx.liters!.toStringAsFixed(2)} L'}'
                            '${_fuelLevelDetail(tx, vehicle.tankSize)}',
                          ),
                          trailing: Text(
                            rupiah(tx.amount),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => TransactionFormPage(existing: tx),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  String _fuelLevelDetail(TransactionRecord tx, double tankSize) {
    if (tx.vehicleExpenseType != 'fuel') return '';
    if (tx.fuelLevelPercent != null) {
      if (tankSize > 0) {
        final liters = tankSize * tx.fuelLevelPercent! / 100;
        return ' · ${litersText(liters)} L ${tr('setelah')}';
      }
      return ' · ${tx.fuelLevelPercent!.round()}% ${tr('setelah')}';
    }
    if (tx.fullTank) return ' · ${tr('tangki penuh')}';
    return '';
  }

  String _oilTitle(VehicleSummary summary) {
    if (summary.oilStatus == 'none') return tr('Atur interval oli');
    if (summary.oilRemainingKm != null && summary.oilRemainingKm! <= 0) {
      return tr('Ganti oli');
    }
    if (summary.oilRemainingKm != null) {
      return tr('{km} km lagi')
          .replaceFirst('{km}', decimalNumber(summary.oilRemainingKm!));
    }
    if (summary.oilDaysRemaining != null && summary.oilDaysRemaining! <= 0) {
      return tr('Ganti oli');
    }
    if (summary.oilDaysRemaining != null) {
      return tr('{days} hari lagi')
          .replaceFirst('{days}', summary.oilDaysRemaining.toString());
    }
    return tr('Jadwal oli');
  }

  String _oilDetail(VehicleSummary summary) {
    final parts = <String>[];
    if (summary.oilNextOdometer != null) {
      parts.add(
        tr('Target {km} km')
            .replaceFirst('{km}', decimalNumber(summary.oilNextOdometer!)),
      );
    }
    if (summary.oilNextDate.isNotEmpty) {
      parts.add(dateLabel(summary.oilNextDate));
    }
    return parts.join(' · ');
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;

  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _VehicleFormDialog extends StatefulWidget {
  final VehicleRecord? vehicle;

  const _VehicleFormDialog({this.vehicle});

  @override
  State<_VehicleFormDialog> createState() => _VehicleFormDialogState();
}

class _VehicleFormDialogState extends State<_VehicleFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _plate;
  late final TextEditingController _tank;
  late final TextEditingController _odometer;
  late final TextEditingController _oilKm;
  late final TextEditingController _oilMonths;
  late String _kind;
  late String _fuelType;

  @override
  void initState() {
    super.initState();
    final v = widget.vehicle;
    _name = TextEditingController(text: v?.name ?? '');
    _plate = TextEditingController(text: v?.plate ?? '');
    _tank = TextEditingController(text: v == null ? '' : v.tankSize.toString());
    _odometer = TextEditingController(
      text: v == null ? '0' : v.odometerStart.toString(),
    );
    _oilKm = TextEditingController(text: v?.oilIntervalKm.toString() ?? '5000');
    _oilMonths = TextEditingController(
      text: v?.oilIntervalMonths.toString() ?? '6',
    );
    _kind = v?.kind ?? 'car';
    _fuelType = v?.fuelType ?? 'gasoline';
  }

  @override
  void dispose() {
    _name.dispose();
    _plate.dispose();
    _tank.dispose();
    _odometer.dispose();
    _oilKm.dispose();
    _oilMonths.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.vehicle != null;
    return AlertDialog(
      title: Text(editing ? 'Edit kendaraan' : 'Tambah kendaraan'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                decoration: InputDecoration(labelText: tr('Nama kendaraan')),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? tr('Nama kendaraan wajib diisi.')
                    : null,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _kind,
                decoration: InputDecoration(labelText: tr('Jenis kendaraan')),
                items: [
                  DropdownMenuItem(value: 'car', child: Text(tr('Mobil'))),
                  DropdownMenuItem(
                    value: 'motorcycle',
                    child: Text(tr('Motor')),
                  ),
                  DropdownMenuItem(value: 'other', child: Text(tr('Lainnya'))),
                ],
                onChanged: (value) => setState(() => _kind = value ?? 'car'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _fuelType,
                decoration: InputDecoration(labelText: tr('Jenis bahan bakar')),
                items: [
                  DropdownMenuItem(
                    value: 'gasoline',
                    child: Text(tr('Bensin')),
                  ),
                  DropdownMenuItem(value: 'diesel', child: Text(tr('Diesel'))),
                  DropdownMenuItem(
                    value: 'electric',
                    child: Text(tr('Listrik')),
                  ),
                  DropdownMenuItem(value: 'hybrid', child: Text(tr('Hybrid'))),
                  DropdownMenuItem(value: 'other', child: Text(tr('Lainnya'))),
                ],
                onChanged: (value) =>
                    setState(() => _fuelType = value ?? 'gasoline'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _plate,
                decoration: InputDecoration(labelText: tr('Plat nomor')),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _tank,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: InputDecoration(
                  labelText: tr('Kapasitas tangki (L)'),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _odometer,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: tr('Odometer awal (km)'),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _oilKm,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: tr('Interval oli (km)'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _oilMonths,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: tr('Interval oli (bulan)'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            final draft = VehicleRecord(
              localId: widget.vehicle?.localId ?? '',
              name: _name.text.trim(),
              kind: _kind,
              plate: _plate.text.trim(),
              fuelType: _fuelType,
              tankSize: double.tryParse(_tank.text.replaceAll(',', '.')) ?? 0,
              odometerStart: int.tryParse(_odometer.text) ?? 0,
              oilIntervalKm: int.tryParse(_oilKm.text) ?? 5000,
              oilIntervalMonths: int.tryParse(_oilMonths.text) ?? 6,
            );
            Navigator.pop(context, draft);
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
