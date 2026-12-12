import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class AuthSession {
  final String token;
  final String username;
  final int userId;
  final DateTime? expiresAt;
  final bool isDemo;
  final DateTime? demoExpiresAt;

  const AuthSession({
    required this.token,
    required this.username,
    required this.userId,
    this.expiresAt,
    this.isDemo = false,
    this.demoExpiresAt,
  });
}

class ApiClient {
  static const defaultBaseUrl = 'https://uangku.arifnurrohim.my.id/api/index.php';

  String baseUrl;
  String? token;

  ApiClient({this.baseUrl = defaultBaseUrl, this.token});

  static String normalizeBaseUrl(String value) {
    var input = value.trim();
    if (input.isEmpty) input = defaultBaseUrl;
    if (!input.startsWith('http://') && !input.startsWith('https://')) {
      input = 'https://$input';
    }
    final uri = Uri.tryParse(input);
    if (uri == null) return defaultBaseUrl;
    if (uri.path.isEmpty || uri.path == '/') {
      return uri.replace(path: '/api/index.php').toString();
    }
    if (uri.path.endsWith('/api')) {
      return uri.replace(path: '${uri.path}/index.php').toString();
    }
    if (uri.path.endsWith('/api/')) {
      return uri.replace(path: '${uri.path}index.php').toString();
    }
    return input.replaceAll(RegExp(r'/+$'), '');
  }

  Uri _uri(String route, [Map<String, String>? query]) {
    final base = Uri.parse(baseUrl);
    final params = <String, String>{...base.queryParameters, 'r': route};
    if (query != null) params.addAll(query);
    return base.replace(queryParameters: params);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String route, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    bool authenticated = true,
    Duration timeout = const Duration(seconds: 25),
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json; charset=utf-8',
      if (authenticated && token != null) 'Authorization': 'Bearer $token',
    };

    late http.Response response;
    try {
      final uri = _uri(route, query);
      final payload = body == null ? null : jsonEncode(body);
      switch (method) {
        case 'POST':
          response = await http.post(uri, headers: headers, body: payload).timeout(timeout);
          break;
        case 'PUT':
          response = await http.put(uri, headers: headers, body: payload).timeout(timeout);
          break;
        case 'DELETE':
          response = await http.delete(uri, headers: headers, body: payload).timeout(timeout);
          break;
        default:
          response = await http.get(uri, headers: headers).timeout(timeout);
      }
    } on TimeoutException {
      throw const ApiException('Koneksi ke server timeout.');
    } catch (error) {
      throw ApiException('Tidak dapat terhubung ke server: $error');
    }

    Map<String, dynamic> decoded = const {};
    if (response.bodyBytes.isNotEmpty) {
      try {
        final value = jsonDecode(utf8.decode(response.bodyBytes));
        if (value is Map<String, dynamic>) {
          decoded = value;
        }
      } catch (_) {
        throw ApiException('Respons server tidak valid.', response.statusCode);
      }
    }

    if (response.statusCode >= 400) {
      final message = decoded['error'] as String? ?? 'Permintaan gagal (${response.statusCode}).';
      throw ApiException(message, response.statusCode);
    }
    return decoded;
  }

  AuthSession _sessionFromData(Map<String, dynamic> data, String fallbackUsername) {
    final tokenValue = data['token'] as String?;
    final user = data['user'] as Map<String, dynamic>?;
    if (tokenValue == null || user == null) {
      throw const ApiException('Respons login tidak valid.');
    }
    return AuthSession(
      token: tokenValue,
      username: user['username'] as String? ?? fallbackUsername,
      userId: user['id'] as int? ?? 0,
      expiresAt: DateTime.tryParse(data['expiresAt'] as String? ?? ''),
      isDemo: user['isDemo'] == true,
      demoExpiresAt: DateTime.tryParse(user['demoExpiresAt'] as String? ?? ''),
    );
  }

  Future<AuthSession> login(String username, String password) async {
    final data = await _request(
      'POST',
      'auth/token',
      body: {
        'username': username,
        'password': password,
        'deviceName': 'android',
      },
      authenticated: false,
    );
    return _sessionFromData(data, username);
  }

  Future<AuthSession> demoLogin() async {
    final data = await _request(
      'POST',
      'auth/demo-token',
      body: const {'deviceName': 'android'},
      authenticated: false,
    );
    return _sessionFromData(data, 'demo');
  }

  Future<void> register(String username, String password) async {
    await _request(
      'POST',
      'auth/register',
      body: {'username': username, 'password': password},
      authenticated: false,
    );
  }

  Future<Map<String, dynamic>> me() => _request('GET', 'auth/me');

  Future<void> logout() async {
    try {
      await _request('POST', 'auth/logout', body: const {});
    } catch (_) {
      // Token lokal tetap dihapus walau server tidak bisa dihubungi.
    }
  }

  Future<Map<String, dynamic>> syncSnapshot() => _request('GET', 'sync');

  Future<Map<String, dynamic>> createCategory(Map<String, dynamic> body) =>
      _request('POST', 'categories', body: body);

  Future<Map<String, dynamic>> updateCategory(int id, Map<String, dynamic> body) =>
      _request('PUT', 'categories/$id', body: body);

  Future<void> deleteCategory(int id) => _request('DELETE', 'categories/$id');

  Future<Map<String, dynamic>> createTransaction(Map<String, dynamic> body) =>
      _request('POST', 'transactions', body: body);

  Future<Map<String, dynamic>> updateTransaction(int id, Map<String, dynamic> body) =>
      _request('PUT', 'transactions/$id', body: body);

  Future<void> deleteTransaction(int id) => _request('DELETE', 'transactions/$id');

  Future<Map<String, dynamic>> updateBudget(Map<String, dynamic> body) =>
      _request('PUT', 'budgets', body: body);

  Future<Map<String, dynamic>> updateSettings(Map<String, dynamic> body) =>
      _request('PUT', 'settings', body: body);

  Future<Map<String, dynamic>> vehicles() => _request('GET', 'vehicles');

  Future<Map<String, dynamic>> createVehicle(Map<String, dynamic> body) =>
      _request('POST', 'vehicles', body: body);

  Future<Map<String, dynamic>> updateVehicle(int id, Map<String, dynamic> body) =>
      _request('PUT', 'vehicles/$id', body: body);

  Future<void> deleteVehicle(int id) => _request('DELETE', 'vehicles/$id');

  Future<Map<String, dynamic>> exportCsv() => _request('GET', 'transactions/export');

  Future<Map<String, dynamic>> importCsv(String csv) => _request(
        'POST',
        'transactions/import',
        body: {'csv': csv},
        timeout: const Duration(seconds: 60),
      );
}
