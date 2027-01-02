import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:flutter/material.dart' hide Text;

import '../core/app_text.dart';
import '../core/app_info.dart';
import '../core/i18n.dart';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme.dart';
import '../core/update_checker.dart';
import '../state/app_state.dart';
import 'categories_page.dart';
import 'settings_page.dart';
import 'widgets.dart';

class MorePage extends StatefulWidget {
  const MorePage({super.key});

  @override
  State<MorePage> createState() => _MorePageState();
}

class _MorePageState extends State<MorePage> {
  bool _busy = false;
  bool _checkingUpdate = false;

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
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.isDemo
                          ? 'Akun demo'
                          : (state.username ?? 'Pengguna'),
                      style: Theme.of(context).textTheme.titleMedium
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
          ErrorBanner(
            message: state.errorMessage!,
            onDismiss: state.clearError,
          ),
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
        const SectionHeader(title: 'Lain-lain'),
        const SizedBox(height: 8),
        SurfaceCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              _MenuTile(
                icon: Icons.info_outline_rounded,
                title: 'Tentang UangKu',
                subtitle: tr('Versi {version} · Ketuk untuk cek update')
                    .replaceFirst('{version}', AppInfo.version),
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
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal ekspor: $error')));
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
                    hintText:
                        'tanggal,waktu,jenis,kategori,catatan,nominal\n...',
                  ),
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
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal impor: $error')));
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

  Future<void> _about() async {
    if (_checkingUpdate) return;
    _checkingUpdate = true;
    final navigator = Navigator.of(context, rootNavigator: true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 16),
              Expanded(child: Text(tr('Memeriksa pembaruan...'))),
            ],
          ),
        ),
      ),
    );
    AppUpdateInfo? info;
    Object? error;
    try {
      info = await checkForAppUpdate();
    } catch (caught) {
      error = caught;
    }
    _checkingUpdate = false;
    if (navigator.mounted) navigator.pop();
    if (!mounted) return;
    if (info != null) {
      await _showUpdateInfo(info);
    } else {
      await _showUpdateError(error);
    }
  }

  Future<void> _showUpdateInfo(AppUpdateInfo info) async {
    if (info.hasUpdate) {
      final apk = _recommendedApk(info.assets);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Pembaruan tersedia')),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Versi terpasang: {version}')
                        .replaceFirst('{version}', AppInfo.versionLabel),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr('Versi terbaru: {version}')
                        .replaceFirst('{version}', info.version),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  if (info.releaseName.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      info.releaseName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                  if (info.releaseNotes.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 200),
                      child: SingleChildScrollView(
                        child: Text(
                          info.releaseNotes,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr('Tutup')),
            ),
            if (apk != null)
              TextButton(
                onPressed: () => _openUrl(info.releaseUrl),
                child: Text(tr('Halaman rilis')),
              ),
            FilledButton(
              onPressed: () => _openUrl(apk?.url ?? info.releaseUrl),
              child: Text(
                apk != null ? tr('Unduh APK') : tr('Buka halaman rilis'),
              ),
            ),
          ],
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Tentang UangKu')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.account_balance_wallet_rounded, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'UangKu',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      Text('Versi ${AppInfo.versionLabel}'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              tr(
                'Pencatat keuangan pribadi dengan periode fleksibel, anggaran, kategori, '
                'riwayat, grafik, dan sinkronisasi offline-first.',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              tr('Anda sudah menggunakan versi terbaru.'),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => _openUrl(info.releaseUrl),
            child: Text(tr('Halaman rilis')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('Tutup')),
          ),
        ],
      ),
    );
  }

  Future<void> _showUpdateError(Object? error) async {
    final detail = error is UpdateCheckException ? error.message : '';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Gagal memeriksa pembaruan')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Versi terpasang: {version}')
                  .replaceFirst('{version}', AppInfo.versionLabel),
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'Tidak dapat memeriksa pembaruan. Periksa koneksi internet lalu coba lagi.',
              ),
            ),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(detail, style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('Tutup')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _about();
            },
            child: Text(tr('Coba lagi')),
          ),
        ],
      ),
    );
  }

  UpdateAsset? _recommendedApk(List<UpdateAsset> assets) {
    final abi = Abi.current();
    final preferred =
        abi == Abi.androidArm64 || abi == Abi.iosArm64 || abi == Abi.linuxArm64
        ? 'arm64'
        : abi == Abi.androidArm || abi == Abi.iosArm || abi == Abi.linuxArm
        ? 'arm32'
        : null;
    if (preferred == null) return null;
    for (final asset in assets) {
      final name = asset.name.toLowerCase();
      if (!name.endsWith('.apk')) continue;
      if (preferred == 'arm64' && name.contains('arm64')) return asset;
      if (preferred == 'arm32' &&
          (name.contains('arm32') || name.contains('armeabi-v7a'))) {
        return asset;
      }
    }
    return null;
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    var opened = false;
    if (uri != null) {
      try {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        opened = false;
      }
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Tidak dapat membuka tautan.'))),
      );
    }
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
