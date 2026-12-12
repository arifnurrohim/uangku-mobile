import 'package:flutter/material.dart' hide Text;
import '../core/app_text.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../data/api_client.dart';
import '../state/app_state.dart';
import 'widgets.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final lastSync = state.lastSync;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
        children: [
          if (state.errorMessage != null) ...[
            ErrorBanner(message: state.errorMessage!, onDismiss: state.clearError),
            const SizedBox(height: 12),
          ],
          SurfaceCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline_rounded),
                  title: Text(
                    state.isDemo ? 'Akun demo' : (state.username ?? 'Pengguna'),
                  ),
                  subtitle: Text(
                    state.isDemo
                        ? '${tr('Data demo direset otomatis setelah 24 jam.')}\n${state.baseUrl}'
                        : state.baseUrl,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.sync_rounded),
                  title: const Text('Sinkronisasi'),
                  subtitle: Text(
                    lastSync == null
                        ? 'Belum pernah sinkron'
                        : 'Terakhir: ${_dateTime(lastSync)}',
                  ),
                  trailing: state.syncing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : TextButton(
                          onPressed: () => state.syncNow(),
                          child: const Text('Sekarang'),
                        ),
                ),
                if (state.pending > 0)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.cloud_upload_outlined),
                    title: Text('${state.pending} perubahan menunggu'),
                    subtitle: const Text('Akan dikirim otomatis saat online.'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Tampilan'),
          const SizedBox(height: 8),
          SurfaceCard(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in const [
                  ('system', 'Sistem'),
                  ('light', 'Terang'),
                  ('dark', 'Gelap'),
                  ('catppuccin', 'Catppuccin'),
                ])
                  ChoiceChip(
                    label: Text(option.$2),
                    selected: state.themeName == option.$1,
                    onSelected: (_) => state.setThemeName(option.$1),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Bahasa'),
          const SizedBox(height: 8),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pilih bahasa tampilan aplikasi.'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in const [
                      ('id', 'Indonesia'),
                      ('en', 'English'),
                    ])
                      ChoiceChip(
                        label: Text(option.$2),
                        selected: state.language == option.$1,
                        onSelected: (_) => state.setLanguage(option.$1),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Fitur'),
          const SizedBox(height: 8),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  secondary: const Icon(Icons.schedule_rounded),
                  title: const Text('Input waktu transaksi'),
                  subtitle: const Text('Tampilkan kolom waktu saat mencatat transaksi baru.'),
                  value: state.transactionTimeEnabled,
                  onChanged: state.setTransactionTimeEnabled,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  secondary: const Icon(Icons.savings_outlined),
                  title: const Text('Anggaran'),
                  subtitle: const Text('Tampilkan menu Anggaran di navigasi.'),
                  value: state.budgetEnabled,
                  onChanged: state.setBudgetEnabled,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  secondary: const Icon(Icons.directions_car_outlined),
                  title: const Text('Kendaraan'),
                  subtitle: const Text('Tampilkan menu kendaraan dan biaya kendaraan.'),
                  value: state.vehicleEnabled,
                  onChanged: state.setVehicleEnabled,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Tombol tambah transaksi'),
          const SizedBox(height: 8),
          SurfaceCard(
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: 'header',
                  icon: Icon(Icons.view_headline_rounded),
                  label: Text('Header'),
                ),
                ButtonSegment(
                  value: 'left',
                  icon: Icon(Icons.arrow_back_rounded),
                  label: Text('Kiri'),
                ),
                ButtonSegment(
                  value: 'right',
                  icon: Icon(Icons.arrow_forward_rounded),
                  label: Text('Kanan'),
                ),
              ],
              selected: {state.addButtonPosition},
              onSelectionChanged: (value) => state.setAddButtonPosition(value.first),
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Periode & sinkronisasi'),
          const SizedBox(height: 8),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_month_outlined),
                  title: const Text('Tanggal mulai periode'),
                  subtitle: Text(
                    'Tanggal ${state.fiscalStartDay} · ${periodRangeLabel(currentPeriod(state.fiscalStartDay), state.fiscalStartDay)}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _editFiscalStart(context, state),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule_rounded),
                  title: const Text('Jadwal sinkron'),
                  subtitle: Text(_intervalLabel(state.syncInterval)),
                  trailing: DropdownButton<String>(
                    value: state.syncInterval,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 'launch', child: Text('Saat dibuka')),
                      DropdownMenuItem(value: 'hour', child: Text('Tiap jam')),
                      DropdownMenuItem(value: 'day', child: Text('Tiap hari')),
                      DropdownMenuItem(value: 'week', child: Text('Tiap minggu')),
                    ],
                    onChanged: (value) {
                      if (value != null) state.setSyncInterval(value);
                    },
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.dns_outlined),
                  title: const Text('Server API'),
                  subtitle: Text(state.baseUrl, maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => _editServer(context, state),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Perubahan tanggal periode memengaruhi ringkasan, riwayat, anggaran, dan grafik. Tanggal 29–31 mengikuti akhir bulan bila bulan lebih pendek.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => state.syncNow(),
            icon: const Icon(Icons.sync_rounded),
            label: const Text('Sinkron sekarang'),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Sesi'),
          const SizedBox(height: 8),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: ListTile(
              leading: Icon(
                Icons.logout_rounded,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                'Logout',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
              subtitle: const Text('Keluar dari akun ini di perangkat ini.'),
              onTap: () => _logout(context),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun ini?'),
        content: const Text(
          'Data lokal di perangkat akan dihapus. Pastikan semua perubahan sudah tersinkron.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Tidak'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<AppState>().logout();
      if (context.mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  String _intervalLabel(String value) {
    if (value == 'hour') return 'Setiap jam saat aplikasi aktif';
    if (value == 'day') return 'Setiap hari saat aplikasi aktif';
    if (value == 'week') return 'Setiap minggu saat aplikasi aktif';
    return 'Setiap aplikasi dibuka';
  }

  String _dateTime(DateTime value) {
    final local = value.toLocal();
    return '${local.day} ${monthShortNames[local.month - 1]} ${local.year}, '
        '${pad2(local.hour)}:${pad2(local.minute)}';
  }

  Future<void> _editFiscalStart(BuildContext context, AppState state) async {
    final controller = TextEditingController(text: state.fiscalStartDay.toString());
    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tanggal mulai periode'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: tr('Tanggal (1–31)'),
            helperText: tr('Tanggal 29–31 otomatis mengikuti akhir bulan.'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              final day = int.tryParse(controller.text);
              if (day != null && day >= 1 && day <= 31) {
                Navigator.pop(context, day);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null) await state.setFiscalStartDay(result);
  }

  Future<void> _editServer(BuildContext context, AppState state) async {
    final controller = TextEditingController(text: state.baseUrl);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Server API'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            hintText: ApiClient.defaultBaseUrl,
            helperText: tr('Gunakan URL HTTPS server UangKu.'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.pop(context, value);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null) await state.setBaseUrl(result);
  }
}
