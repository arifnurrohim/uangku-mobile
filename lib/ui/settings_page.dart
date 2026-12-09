import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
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
                  title: Text(state.username ?? 'Pengguna'),
                  subtitle: Text(state.baseUrl, maxLines: 2, overflow: TextOverflow.ellipsis),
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
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.light, label: Text('Terang')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Gelap')),
                ButtonSegment(value: ThemeMode.system, label: Text('Sistem')),
              ],
              selected: {state.themeMode},
              onSelectionChanged: (value) => state.setThemeMode(value.first),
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
        ],
      ),
    );
  }

  String _intervalLabel(String value) {
    if (value == 'hour') return 'Setiap jam saat aplikasi aktif';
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
          decoration: const InputDecoration(
            labelText: 'Tanggal (1–31)',
            helperText: 'Tanggal 29–31 otomatis mengikuti akhir bulan.',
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
          decoration: const InputDecoration(
            hintText: ApiClient.defaultBaseUrl,
            helperText: 'Gunakan URL HTTPS server UangKu.',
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
