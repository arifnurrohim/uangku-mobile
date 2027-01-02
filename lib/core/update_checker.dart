import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_info.dart';

class UpdateCheckException implements Exception {
  final String message;

  const UpdateCheckException(this.message);

  @override
  String toString() => message;
}

class UpdateAsset {
  final String name;
  final String url;

  const UpdateAsset({required this.name, required this.url});
}

class AppUpdateInfo {
  final String version;
  final String releaseName;
  final String releaseNotes;
  final String releaseUrl;
  final List<UpdateAsset> assets;

  const AppUpdateInfo({
    required this.version,
    required this.releaseName,
    required this.releaseNotes,
    required this.releaseUrl,
    required this.assets,
  });

  bool get hasUpdate => compareVersions(version, AppInfo.version) > 0;
}

Future<AppUpdateInfo> checkForAppUpdate() async {
  late http.Response response;
  try {
    response = await http.get(
      Uri.parse(AppInfo.releasesApiUrl),
      headers: const {
        'Accept': 'application/vnd.github+json',
        'User-Agent': 'UangKu-Mobile',
      },
    ).timeout(const Duration(seconds: 15));
  } on TimeoutException {
    throw const UpdateCheckException('Koneksi ke server timeout.');
  } catch (_) {
    throw const UpdateCheckException('Tidak dapat terhubung ke server.');
  }

  if (response.statusCode != 200) {
    throw UpdateCheckException(
      'GitHub mengembalikan status ${response.statusCode}.',
    );
  }

  Map<String, dynamic> data;
  try {
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Not an object');
    }
    data = decoded;
  } catch (_) {
    throw const UpdateCheckException('Respons pembaruan tidak valid.');
  }

  final rawTag = (data['tag_name'] as String?)?.trim() ?? '';
  if (rawTag.isEmpty) {
    throw const UpdateCheckException('Rilis terbaru tidak memiliki tag versi.');
  }

  final version = rawTag.startsWith('v') ? rawTag.substring(1) : rawTag;
  final assets = <UpdateAsset>[];
  final rawAssets = data['assets'];
  if (rawAssets is List) {
    for (final item in rawAssets) {
      if (item is! Map<String, dynamic>) continue;
      final name = (item['name'] as String?)?.trim() ?? '';
      final url = (item['browser_download_url'] as String?)?.trim() ?? '';
      if (name.isNotEmpty && url.isNotEmpty) {
        assets.add(UpdateAsset(name: name, url: url));
      }
    }
  }

  return AppUpdateInfo(
    version: version,
    releaseName: (data['name'] as String?)?.trim() ?? '',
    releaseNotes: (data['body'] as String?)?.trim() ?? '',
    releaseUrl: (data['html_url'] as String?)?.trim() ?? AppInfo.releasesPageUrl,
    assets: assets,
  );
}

int compareVersions(String left, String right) {
  final a = _versionParts(left);
  final b = _versionParts(right);
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i].compareTo(b[i]);
  }
  return 0;
}

List<int> _versionParts(String value) {
  final core = value.split('+').first.split('-').first;
  final parts = core.split('.').map((part) {
    final match = RegExp(r'^\d+').stringMatch(part.trim());
    return int.tryParse(match ?? '') ?? 0;
  }).toList();
  while (parts.length < 3) {
    parts.add(0);
  }
  return parts;
}
