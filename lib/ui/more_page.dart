import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart' hide Text;
import '../core/app_text.dart';
import '../core/i18n.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/theme.dart';
import '../state/app_state.dart';
import 'categories_page.dart';
import 'settings_page.dart';
import 'vehicles_page.dart';
import 'widgets.dart';

class MorePage extends StatefulWidget {
  const MorePage({super.key});

  @override
  State<MorePage> createState() => _MorePageState();
}

class _MorePageState extends State<MorePage> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        SurfaceCard(
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                child: Text(
                  (state.isDemo ? 'D' : (state.username ?? 'U'))
                      .characters
                      .first
                      .toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.isDemo ? 'Akun demo' : (state.username ?? 'Pengguna'),
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    if (state.isDemo) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Data demo direset otomatis setelah 24 jam.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      state.pending > 0
                          ? '${state.pending} perubahan menunggu sinkron'
                          : 'Semua perubahan tersinkron',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: state.pending > 0
                                ? warningColor(context)
                                : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: state.syncing ? null : () => state.syncNow(),
                icon: state.syncing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync_rounded),
                tooltip: tr('Sinkron sekarang'),
              ),
            ],
          ),
        ),
        if (state.errorMessage != null) ...[
          const SizedBox(height: 10),
          ErrorBanner(message: state.errorMessage!, onDismiss: state.clearError),
        ],
        const SizedBox(height: 18),
        const SectionHeader(title: 'Kelola'),
        const SizedBox(height: 8),
        SurfaceCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              _MenuTile(
                icon: Icons.category_outlined,
                title: 'Kategori',
                subtitle: 'Atur ikon dan warna kategori',
                onTap: () => _push(const CategoriesPage()),
              ),
              if (state.vehicleEnabled)
                _MenuTile(
                  icon: Icons.directions_car_outlined,
                  title: 'Kendaraan',
                  subtitle: 'Catat bahan bakar, servis, dan biaya perawatan',
                  onTap: () => _push(const VehiclesPage()),
                ),
              _MenuTile(
                icon: Icons.settings_outlined,
                title: 'Pengaturan',
                subtitle: 'Tema, periode, jadwal sinkron, server',
                onTap: () => _push(const SettingsPage()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SectionHeader(title: 'Data'),
        const SizedBox(height: 8),
        SurfaceCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              _MenuTile(
                icon: Icons.file_download_outlined,
                title: 'Ekspor CSV',
                subtitle: 'Bagikan seluruh transaksi sebagai CSV',
                onTap: _busy ? null : _export,
              ),
              _MenuTile(
                icon: Icons.file_upload_outlined,
                title: 'Impor CSV',
                subtitle: 'Ganti transaksi server dari berkas CSV',
                onTap: _busy ? null : _import,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SectionHeader(title: 'Lainnya'),
        const SizedBox(height: 8),
        SurfaceCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              _MenuTile(
                icon: Icons.info_outline_rounded,
                title: 'Tentang UangKu',
                subtitle: 'Versi 0.2.5 · offline-first',
                onTap: _about,
              ),
              _MenuTile(
                icon: Icons.logout_rounded,
                title: 'Logout',
                subtitle: 'Keluar dari akun ini di perangkat ini.',
                destructive: true,
                onTap: _logout,
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _export() async {
    final state = context.read<AppState>();
    setState(() => _busy = true);
    try {
      final csv = await state.exportCsv();
      final filename = await state.exportFilename();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$filename');
      await file.writeAsString(csv, encoding: utf8);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          subject: 'UangKu - Ekspor transaksi',
          text: 'Ekspor transaksi UangKu',
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal ekspor: $error')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final state = context.read<AppState>();
    final controller = TextEditingController();
    final content = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Impor CSV'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Seluruh transaksi di server akan diganti dengan isi CSV. '
                  'Sertakan baris header hasil ekspor. Kategori dengan nama sama akan dipakai.',
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () async {
                      final data = await Clipboard.getData('text/plain');
                      if (data?.text != null) controller.text = data!.text!;
                    },
                    icon: const Icon(Icons.content_paste_rounded),
                    label: const Text('Tempel dari clipboard'),
                  ),
                ),
                TextField(
                  controller: controller,
                  minLines: 6,
                  maxLines: 10,
                  decoration: const InputDecoration(
                    hintText: 'tanggal,waktu,jenis,kategori,catatan,nominal\n...',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(context, controller.text);
              }
            },
            child: const Text('Impor'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (content == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final count = await state.importCsv(content);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$count transaksi berhasil diimpor.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal impor: $error')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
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
    if (confirmed != true || !mounted) return;
    await context.read<AppState>().logout();
  }

  void _about() {
    showAboutDialog(
      context: context,
      applicationName: 'UangKu',
      applicationVersion: '0.2.5',
      applicationIcon: const Icon(Icons.account_balance_wallet_rounded, size: 40),
      children: const [
        Text(
          'Pencatat keuangan pribadi dengan periode fleksibel, anggaran, kategori, '
          'riwayat, grafik, dan sinkronisasi offline-first.',
        ),
      ],
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool destructive;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = destructive ? Theme.of(context).colorScheme.error : null;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w600, color: color),
      ),
      subtitle: Text(subtitle),
      trailing: Icon(Icons.chevron_right_rounded, color: color),
      onTap: onTap,
    );
  }
}
