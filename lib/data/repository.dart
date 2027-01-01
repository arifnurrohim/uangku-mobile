import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

import '../core/format.dart';
import '../core/quick_amounts.dart';
import '../models.dart';
import 'api_client.dart';
import 'local_db.dart';

class Repository {
  final LocalDb db = LocalDb();
  final FlutterSecureStorage secure = const FlutterSecureStorage();
  final Uuid _uuid = const Uuid();

  late ApiClient api;
  String _baseUrl = ApiClient.defaultBaseUrl;
  String? _username;
  int _userId = 0;
  bool _isDemo = false;

  String get baseUrl => _baseUrl;
  String? get username => _username;
  int get userId => _userId;
  bool get isDemo => _isDemo;
  bool get hasToken => (api.token ?? '').isNotEmpty;

  Future<void> init() async {
    await db.database;
    _baseUrl = ApiClient.normalizeBaseUrl(
      await db.getMeta('baseUrl') ?? ApiClient.defaultBaseUrl,
    );
    _username = await db.getMeta('username');
    _userId = int.tryParse(await db.getMeta('userId') ?? '') ?? 0;
    _isDemo = await db.getMeta('isDemo') == '1';
    final token = await secure.read(key: 'uangku_token');
    api = ApiClient(baseUrl: _baseUrl, token: token);
  }

  Future<bool> restoreSession() async {
    if (!hasToken) return false;
    try {
      final data = await api.me();
      final user = data['user'] as Map<String, dynamic>?;
      if (user != null) {
        _username = user['username'] as String? ?? _username;
        _userId = user['id'] as int? ?? _userId;
        _isDemo = user['isDemo'] == true;
        if (_username != null) await db.setMeta('username', _username!);
        if (_userId > 0) await db.setMeta('userId', _userId.toString());
        await db.setMeta('isDemo', _isDemo ? '1' : '0');
      }
      return true;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await _clearSession();
        return false;
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  Future<void> login(String baseUrl, String username, String password) async {
    final normalized = ApiClient.normalizeBaseUrl(baseUrl);
    final client = ApiClient(baseUrl: normalized);
    final session = await client.login(username.trim(), password);
    client.token = session.token;
    api = client;
    _baseUrl = normalized;
    _username = session.username;
    _userId = session.userId;
    _isDemo = session.isDemo;

    await secure.write(key: 'uangku_token', value: session.token);
    await db.setMeta('baseUrl', normalized);
    await db.setMeta('username', session.username);
    await db.setMeta('userId', session.userId.toString());
    await db.setMeta('isDemo', session.isDemo ? '1' : '0');
    if (session.expiresAt != null) {
      await db.setMeta('tokenExpires', session.expiresAt!.toIso8601String());
    }

    try {
      await pullSnapshot();
    } catch (_) {
      // Login tetap berhasil; data lokal akan disinkronkan saat online.
    }
  }

  Future<void> demoLogin(String baseUrl) async {
    final normalized = ApiClient.normalizeBaseUrl(baseUrl);
    final client = ApiClient(baseUrl: normalized);
    final session = await client.demoLogin();
    client.token = session.token;

    await db.clearUserData();
    api = client;
    _baseUrl = normalized;
    _username = session.username;
    _userId = session.userId;
    _isDemo = true;

    await secure.write(key: 'uangku_token', value: session.token);
    await db.setMeta('baseUrl', normalized);
    await db.setMeta('username', session.username);
    await db.setMeta('userId', session.userId.toString());
    await db.setMeta('isDemo', '1');
    if (session.expiresAt != null) {
      await db.setMeta('tokenExpires', session.expiresAt!.toIso8601String());
    }

    try {
      await pullSnapshot();
    } catch (_) {
      // Akun demo tetap bisa dibuka; snapshot dicoba lagi saat sinkron.
    }
  }

  Future<void> register(String baseUrl, String username, String password) async {
    final normalized = ApiClient.normalizeBaseUrl(baseUrl);
    final client = ApiClient(baseUrl: normalized);
    await client.register(username.trim(), password);
    await login(normalized, username, password);
  }

  Future<void> logout() async {
    try {
      await api.logout();
    } catch (_) {}
    await _clearSession();
  }

  Future<void> _clearSession() async {
    await secure.delete(key: 'uangku_token');
    api.token = null;
    _username = null;
    _userId = 0;
    _isDemo = false;
    await db.clearUserData();
  }

  Future<void> setBaseUrl(String value) async {
    _baseUrl = ApiClient.normalizeBaseUrl(value);
    api.baseUrl = _baseUrl;
    await db.setMeta('baseUrl', _baseUrl);
  }

  Future<void> sync() async {
    if (!hasToken) throw const ApiException('Silakan masuk terlebih dahulu.', 401);
    await _pushPending();
    final pending = await db.pendingCount();
    if (pending == 0) {
      await pullSnapshot();
    }
  }

  Future<void> pullSnapshot() async {
    final data = await api.syncSnapshot();
    await db.replaceSnapshot(data);
    await pullVehicles();
  }

  Future<void> pullVehicles() async {
    final data = await api.vehicles();
    await db.replaceVehicles(data['vehicles'] as List<dynamic>? ?? const []);
  }

  Future<void> _pushPending() async {
    var guard = 0;
    while (true) {
      final ops = await db.pendingOps();
      if (ops.isEmpty) return;
      if (guard++ > 1000) {
        throw const ApiException('Antrean sinkronisasi terlalu panjang.');
      }
      final op = ops.first;
      await _pushOp(op);
      await db.deletePending(op.id);
    }
  }

  Future<void> _pushOp(PendingOp op) async {
    switch (op.entity) {
      case 'category':
        await _pushCategory(op);
        return;
      case 'transaction':
        await _pushTransaction(op);
        return;
      case 'budget':
        await _pushBudget(op);
        return;
      case 'settings':
        await api.updateSettings(Map<String, dynamic>.from(op.payload));
        return;
      case 'vehicle':
        await _pushVehicle(op);
        return;
      default:
        throw ApiException('Jenis antrean tidak dikenal: ${op.entity}.');
    }
  }

  Future<void> _pushVehicle(PendingOp op) async {
    final local = await db.vehicleByLocalId(op.localId);
    if (local == null) return;
    final body = <String, dynamic>{
      'name': local.name,
      'kind': local.kind,
      'plate': local.plate,
      'fuelType': local.fuelType,
      'tankSize': local.tankSize,
      'odometerStart': local.odometerStart,
      'oilIntervalKm': local.oilIntervalKm,
      'oilIntervalMonths': local.oilIntervalMonths,
    };
    if (op.op == 'create') {
      final response = await api.createVehicle(body);
      final vehicle = response['vehicle'] as Map<String, dynamic>?;
      final serverId = vehicle?['id'] as int?;
      if (serverId != null) {
        await db.saveVehicle(local.copyWith(serverId: serverId));
      }
      return;
    }
    final serverId = local.serverId;
    if (serverId == null) {
      throw const ApiException('Kendaraan belum memiliki ID server.');
    }
    if (op.op == 'update') {
      await api.updateVehicle(serverId, body);
      return;
    }
    if (op.op == 'delete') {
      await api.deleteVehicle(serverId);
      await db.setVehicleDeleted(local.localId, true);
    }
  }

  Future<void> _pushCategory(PendingOp op) async {
    final local = await db.categoryByLocalId(op.localId);
    if (local == null) return;

    final body = <String, dynamic>{
      'name': local.name,
      'icon': local.icon,
      'color': local.color,
    };
    if (local.vehicleLocalId != null) {
      final vehicle = await db.vehicleByLocalId(local.vehicleLocalId!);
      if (vehicle?.serverId != null) {
        body['vehicleId'] = vehicle!.serverId;
      } else {
        throw const ApiException('Kendaraan kategori belum tersinkron.');
      }
    } else {
      body['vehicleId'] = null;
    }

    if (op.op == 'create') {
      final response = await api.createCategory(body);
      final category = response['category'] as Map<String, dynamic>?;
      final serverId = category?['id'] as int?;
      if (serverId != null) {
        await db.saveCategory(local.copyWith(serverId: serverId));
      }
      return;
    }

    final serverId = local.serverId;
    if (serverId == null) {
      throw const ApiException('Kategori belum memiliki ID server.');
    }

    if (op.op == 'update') {
      await api.updateCategory(serverId, body);
      return;
    }

    if (op.op == 'delete') {
      await api.deleteCategory(serverId);
      await db.setCategoryDeleted(local.localId, true);
    }
  }

  Future<void> _pushTransaction(PendingOp op) async {
    final local = await db.transactionByLocalId(op.localId);
    if (local == null) return;

    final body = <String, dynamic>{
      'type': local.type,
      'amount': local.amount,
      'note': local.note,
      'date': local.date,
      'time': local.time,
    };
    if (local.type == 'expense' && local.vehicleLocalId != null) {
      body['vehicleExpenseType'] = local.vehicleExpenseType;
      if (local.odometer != null) body['odometer'] = local.odometer;
      if (local.vehicleExpenseType == 'fuel') {
        body['liters'] = local.liters;
        body['fuelLevelPercent'] = local.fuelLevelPercent ?? 100;
        body['fullTank'] = local.fullTank;
      }
    }

    if (local.type == 'expense') {
      if (local.categoryLocalId == null) {
        throw const ApiException('Transaksi pengeluaran belum memiliki kategori.');
      }
      final category = await db.categoryByLocalId(local.categoryLocalId!);
      if (category?.serverId == null) {
        throw const ApiException('Kategori transaksi belum tersinkron.');
      }
      body['categoryId'] = category!.serverId;
    }

    if (op.op == 'create') {
      final response = await api.createTransaction(body);
      final tx = response['transaction'] as Map<String, dynamic>?;
      final serverId = tx?['id'] as int?;
      if (serverId != null) {
        await db.saveTransaction(local.copyWith(serverId: serverId));
      }
      return;
    }

    final serverId = local.serverId;
    if (serverId == null) {
      throw const ApiException('Transaksi belum memiliki ID server.');
    }

    if (op.op == 'update') {
      await api.updateTransaction(serverId, body);
      return;
    }

    if (op.op == 'delete') {
      await api.deleteTransaction(serverId);
      await db.setTransactionDeleted(local.localId, true);
    }
  }

  Future<void> _pushBudget(PendingOp op) async {
    final categoryLocalId = op.payload['categoryLocalId'] as String;
    final category = await db.categoryByLocalId(categoryLocalId);
    if (category?.serverId == null) {
      throw const ApiException('Kategori anggaran belum tersinkron.');
    }

    await api.updateBudget({
      'month': op.payload['month'],
      'categoryId': category!.serverId,
      'amount': op.payload['amount'],
    });
  }

  Future<int> get fiscalStartDay async =>
      int.tryParse(await db.getMeta('fiscalStartDay') ?? '1') ?? 1;

  Future<bool> get transactionTimeEnabled async =>
      (await db.getMeta('transactionTimeEnabled') ?? '0') == '1';

  Future<String> get addButtonPosition async =>
      await db.getMeta('addButtonPosition') ?? 'right';

  Future<bool> get budgetEnabled async =>
      (await db.getMeta('budgetEnabled') ?? '0') == '1';

  Future<bool> get vehicleEnabled async =>
      (await db.getMeta('vehicleEnabled') ?? '0') == '1';

  Future<String> get language async => await db.getMeta('language') ?? 'id';

  Future<List<int>> get quickAmounts async =>
      parseQuickAmounts(await db.getMeta('quickAmounts'));

  Future<void> setFiscalStartDay(int day) async {
    await _saveSettings(fiscalStartDay: day.clamp(1, 31));
  }

  Future<void> setTransactionTimeEnabled(bool value) async {
    await _saveSettings(transactionTimeEnabled: value);
  }

  Future<void> setAddButtonPosition(String value) async {
    if (!const ['header', 'left', 'right'].contains(value)) return;
    await _saveSettings(addButtonPosition: value);
  }

  Future<void> setBudgetEnabled(bool value) async {
    await _saveSettings(budgetEnabled: value);
  }

  Future<void> setVehicleEnabled(bool value) async {
    await _saveSettings(vehicleEnabled: value);
  }

  Future<void> setLanguage(String value) async {
    if (!const ['id', 'en'].contains(value)) return;
    await _saveSettings(language: value);
  }

  Future<void> setQuickAmounts(List<int> values) async {
    await _saveSettings(quickAmounts: normalizeQuickAmounts(values));
  }

  Future<void> _saveSettings({
    int? fiscalStartDay,
    bool? transactionTimeEnabled,
    String? addButtonPosition,
    bool? budgetEnabled,
    bool? vehicleEnabled,
    String? language,
    List<int>? quickAmounts,
  }) async {
    await db.saveSettingsPending(
      fiscalStartDay: fiscalStartDay ?? await this.fiscalStartDay,
      transactionTimeEnabled:
          transactionTimeEnabled ?? await this.transactionTimeEnabled,
      addButtonPosition: addButtonPosition ?? await this.addButtonPosition,
      budgetEnabled: budgetEnabled ?? await this.budgetEnabled,
      vehicleEnabled: vehicleEnabled ?? await this.vehicleEnabled,
      language: language ?? await this.language,
      quickAmounts: quickAmounts ?? await this.quickAmounts,
    );
  }

  Future<String> get syncInterval async =>
      await db.getMeta('syncInterval') ?? 'launch';

  Future<void> setSyncInterval(String value) async {
    if (!const ['launch', 'hour', 'day', 'week'].contains(value)) return;
    await db.setMeta('syncInterval', value);
  }

  Future<String> get themeMode async => await db.getMeta('themeMode') ?? 'catppuccin';

  Future<void> setThemeMode(String value) async {
    if (!const ['system', 'light', 'dark', 'catppuccin'].contains(value)) return;
    await db.setMeta('themeMode', value);
  }

  Future<DateTime?> get lastSync async {
    final value = await db.getMeta('lastSync');
    return value == null ? null : DateTime.tryParse(value);
  }

  Future<int> pendingCount() => db.pendingCount();

  Future<List<CategoryRecord>> categories() => db.categories();

  Future<List<TransactionRecord>> transactions() => db.transactions();

  Future<List<BudgetRecord>> budgets() => db.budgets();

  Future<BudgetRecord?> budgetFor(String categoryLocalId, String month) =>
      db.budgetByCategoryMonth(categoryLocalId, month);

  Future<TransactionRecord> addTransaction({
    required String type,
    required int amount,
    required String note,
    required String date,
    required String time,
    CategoryRecord? category,
    String? vehicleLocalId,
    String vehicleExpenseType = '',
    int? odometer,
    double? liters,
    bool fullTank = true,
    double? fuelLevelPercent,
  }) async {
    final localId = 'u${_uuid.v4()}';
    final tx = TransactionRecord(
      localId: localId,
      categoryLocalId: category?.localId,
      type: type,
      amount: amount,
      note: note,
      date: date,
      time: time,
      categoryName: category?.name ?? (type == 'income' ? 'Pemasukan' : 'Tanpa kategori'),
      icon: category?.icon ?? (type == 'income' ? 'payments' : 'category'),
      color: category?.color ?? (type == 'income' ? 'success' : 'primary'),
      vehicleLocalId: vehicleLocalId,
      vehicleName: category?.vehicleName ?? '',
      vehicleExpenseType: vehicleExpenseType,
      odometer: odometer,
      liters: liters,
      fullTank: fullTank,
      fuelLevelPercent: fuelLevelPercent,
    );
    await db.saveTransaction(tx);
    await db.addPending('transaction', 'create', localId, _transactionPayload(tx));
    return tx;
  }

  Future<void> updateTransaction(
    TransactionRecord existing, {
    required String type,
    required int amount,
    required String note,
    required String date,
    required String time,
    CategoryRecord? category,
    String? vehicleLocalId,
    String vehicleExpenseType = '',
    int? odometer,
    double? liters,
    bool fullTank = true,
    double? fuelLevelPercent,
  }) async {
    final updated = existing.copyWith(
      categoryLocalId: category?.localId,
      type: type,
      amount: amount,
      note: note,
      date: date,
      time: time,
      categoryName: category?.name ?? (type == 'income' ? 'Pemasukan' : 'Tanpa kategori'),
      icon: category?.icon ?? (type == 'income' ? 'payments' : 'category'),
      color: category?.color ?? (type == 'income' ? 'success' : 'primary'),
      vehicleLocalId: vehicleLocalId,
      vehicleName: category?.vehicleName ?? '',
      vehicleExpenseType: vehicleExpenseType,
      odometer: odometer,
      liters: liters,
      fullTank: fullTank,
      fuelLevelPercent: fuelLevelPercent,
      clearVehicle: vehicleLocalId == null,
    );
    await db.saveTransaction(updated);
    final payload = _transactionPayload(updated);
    final pendingCreate = await db.pendingCreateFor('transaction', existing.localId);
    if (pendingCreate != null) {
      await db.updatePendingPayload(pendingCreate, payload);
    } else {
      await db.deletePendingForLocal('transaction', existing.localId);
      await db.addPending('transaction', 'update', existing.localId, payload);
    }
  }

  Future<void> deleteTransaction(TransactionRecord tx) async {
    final pendingCreate = await db.pendingCreateFor('transaction', tx.localId);
    if (pendingCreate != null) {
      await db.deletePendingForLocal('transaction', tx.localId);
      await db.removeTransactionLocal(tx.localId);
      return;
    }
    await db.setTransactionDeleted(tx.localId, true);
    await db.deletePendingForLocal('transaction', tx.localId);
    await db.addPending('transaction', 'delete', tx.localId, const {});
  }

  Map<String, dynamic> _transactionPayload(TransactionRecord tx) => {
        'type': tx.type,
        'amount': tx.amount,
        'note': tx.note,
        'date': tx.date,
        'time': tx.time,
        'categoryLocalId': tx.categoryLocalId,
        'vehicleLocalId': tx.vehicleLocalId,
        'vehicleExpenseType': tx.vehicleExpenseType,
        'odometer': tx.odometer,
        'liters': tx.liters,
        'fullTank': tx.fullTank,
        'fuelLevelPercent': tx.fuelLevelPercent,
      };

  Future<CategoryRecord> addCategory({
    required String name,
    required String icon,
    required String color,
  }) async {
    final localId = 'u${_uuid.v4()}';
    final sortOrder = await db.nextCategorySortOrder();
    final category = CategoryRecord(
      localId: localId,
      name: name,
      icon: icon,
      color: color,
      sortOrder: sortOrder,
    );
    await db.saveCategory(category);
    await db.addPending('category', 'create', localId, _categoryPayload(category));
    return category;
  }

  Future<void> updateCategory(
    CategoryRecord existing, {
    required String name,
    required String icon,
    required String color,
  }) async {
    final updated = existing.copyWith(name: name, icon: icon, color: color);
    await db.saveCategory(updated);
    final payload = _categoryPayload(updated);
    final pendingCreate = await db.pendingCreateFor('category', existing.localId);
    if (pendingCreate != null) {
      await db.updatePendingPayload(pendingCreate, payload);
    } else {
      await db.deletePendingForLocal('category', existing.localId);
      await db.addPending('category', 'update', existing.localId, payload);
    }
  }

  Future<void> deleteCategory(CategoryRecord category) async {
    final pendingCreate = await db.pendingCreateFor('category', category.localId);
    if (pendingCreate != null) {
      await db.deletePendingForLocal('category', category.localId);
      await db.removeCategoryLocal(category.localId);
      return;
    }
    await db.setCategoryDeleted(category.localId, true);
    await db.clearTransactionCategory(category.localId);
    await db.deletePendingForLocal('category', category.localId);
    await db.addPending('category', 'delete', category.localId, const {});
  }

  Map<String, dynamic> _categoryPayload(CategoryRecord category) => {
        'name': category.name,
        'icon': category.icon,
        'color': category.color,
      };

  Future<List<VehicleRecord>> vehicles() => db.vehicles();

  Future<List<VehicleRecord>> vehicleRecords() => db.vehicles();

  Future<VehicleRecord> addVehicle(VehicleRecord draft) async {
    final localId = 'u${_uuid.v4()}';
    final vehicle = VehicleRecord(
      localId: localId,
      name: draft.name,
      kind: draft.kind,
      plate: draft.plate,
      fuelType: draft.fuelType,
      tankSize: draft.tankSize,
      odometerStart: draft.odometerStart,
      oilIntervalKm: draft.oilIntervalKm,
      oilIntervalMonths: draft.oilIntervalMonths,
    );
    await db.saveVehicle(vehicle);
    await db.addPending('vehicle', 'create', localId, _vehiclePayload(vehicle));
    return vehicle;
  }

  Future<void> updateVehicle(VehicleRecord existing, VehicleRecord draft) async {
    final updated = VehicleRecord(
      localId: existing.localId,
      serverId: existing.serverId,
      name: draft.name,
      kind: draft.kind,
      plate: draft.plate,
      fuelType: draft.fuelType,
      tankSize: draft.tankSize,
      odometerStart: draft.odometerStart,
      oilIntervalKm: draft.oilIntervalKm,
      oilIntervalMonths: draft.oilIntervalMonths,
    );
    await db.saveVehicle(updated);
    final pendingCreate = await db.pendingCreateFor('vehicle', existing.localId);
    if (pendingCreate != null) {
      await db.updatePendingPayload(pendingCreate, _vehiclePayload(updated));
    } else {
      await db.deletePendingForLocal('vehicle', existing.localId);
      await db.addPending('vehicle', 'update', existing.localId, _vehiclePayload(updated));
    }
  }

  Future<void> deleteVehicle(VehicleRecord vehicle) async {
    final pendingCreate = await db.pendingCreateFor('vehicle', vehicle.localId);
    if (pendingCreate != null) {
      await db.deletePendingForLocal('vehicle', vehicle.localId);
      await db.removeVehicleLinks(vehicle.localId);
      await db.setVehicleDeleted(vehicle.localId, true);
      return;
    }
    await db.removeVehicleLinks(vehicle.localId);
    await db.setVehicleDeleted(vehicle.localId, true);
    await db.deletePendingForLocal('vehicle', vehicle.localId);
    await db.addPending('vehicle', 'delete', vehicle.localId, const {});
  }

  Future<void> setCategoryVehicle(CategoryRecord category, String? vehicleLocalId) async {
    await db.setCategoryVehicle(category.localId, vehicleLocalId);
    final updated = await db.categoryByLocalId(category.localId);
    if (updated == null) return;
    final payload = _categoryPayload(updated);
    final pendingCreate = await db.pendingCreateFor('category', updated.localId);
    if (pendingCreate != null) {
      await db.updatePendingPayload(pendingCreate, payload);
    } else {
      await db.deletePendingForLocal('category', updated.localId);
      await db.addPending('category', 'update', updated.localId, payload);
    }
  }

  Map<String, dynamic> _vehiclePayload(VehicleRecord vehicle) => {
        'name': vehicle.name,
        'kind': vehicle.kind,
        'plate': vehicle.plate,
        'fuelType': vehicle.fuelType,
        'tankSize': vehicle.tankSize,
        'odometerStart': vehicle.odometerStart,
        'oilIntervalKm': vehicle.oilIntervalKm,
        'oilIntervalMonths': vehicle.oilIntervalMonths,
      };

  DateTime _addMonths(DateTime base, int months) {
    final total = base.month - 1 + months;
    final year = base.year + (total ~/ 12);
    final month = (total % 12) + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, base.day > lastDay ? lastDay : base.day);
  }

  Future<VehicleSummary> vehicleSummary(String vehicleLocalId) async {
    final all = await db.transactions();
    final vehicle = await db.vehicleByLocalId(vehicleLocalId);
    final transactions = all
        .where((tx) => tx.vehicleLocalId == vehicleLocalId)
        .toList()
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        if (byDate != 0) return byDate;
        final byTime = a.time.compareTo(b.time);
        if (byTime != 0) return byTime;
        return a.localId.compareTo(b.localId);
      });

    var fuelCount = 0;
    var fuelCost = 0;
    var totalCost = 0;
    var totalLiters = 0.0;
    var lastOdometer = vehicle?.odometerStart ?? 0;
    var hasFuelLevel = false;
    TransactionRecord? lastFuel;
    TransactionRecord? lastOil;

    for (final tx in transactions) {
      totalCost += tx.amount;
      if (tx.odometer != null && tx.odometer! > lastOdometer) {
        lastOdometer = tx.odometer!;
      }
      if (tx.vehicleExpenseType == 'oil') lastOil = tx;
      if (tx.vehicleExpenseType != 'fuel') continue;
      fuelCount++;
      fuelCost += tx.amount;
      totalLiters += tx.liters ?? 0;
      lastFuel = tx;
      if (tx.fuelLevelPercent != null) hasFuelLevel = true;
    }

    final fuel = transactions
        .where((tx) => tx.vehicleExpenseType == 'fuel')
        .toList();
    final tankSize = vehicle?.tankSize ?? 0;
    double? averageConsumption;
    double? lastConsumption;
    double? totalBurned;
    int? distanceTracked;

    if (hasFuelLevel && tankSize > 0) {
      int? baselineIndex;
      for (var i = 0; i < fuel.length; i++) {
        final entry = fuel[i];
        if (entry.fuelLevelPercent != null &&
            entry.fuelLevelPercent! >= 100 &&
            entry.odometer != null) {
          baselineIndex = i;
          break;
        }
      }
      if (baselineIndex != null) {
        final baselineOdometer = fuel[baselineIndex].odometer!;
        var fuelAdded = 0.0;
        TransactionRecord? latest;
        for (var i = baselineIndex + 1; i < fuel.length; i++) {
          final entry = fuel[i];
          fuelAdded += entry.liters ?? 0;
          if (entry.odometer != null &&
              (latest == null || entry.odometer! >= latest.odometer!)) {
            latest = entry;
          }
        }
        if (latest != null) {
          final level =
              latest.fuelLevelPercent ?? (latest.fullTank ? 100.0 : 0.0);
          final fuelInTank = tankSize * (level / 100);
          final burned = tankSize + fuelAdded - fuelInTank;
          final distance = latest.odometer! - baselineOdometer;
          if (burned > 0 && distance > 0) {
            averageConsumption =
                double.parse(((burned / distance) * 100).toStringAsFixed(2));
            totalBurned = double.parse(burned.toStringAsFixed(2));
            final tracked =
                latest.odometer! - (vehicle?.odometerStart ?? 0);
            distanceTracked = tracked > 0 ? tracked : null;
          }
        }
      }
    }

    if (averageConsumption == null) {
      int? lastFullOdometer;
      var segmentLiters = 0.0;
      final consume = <double>[];
      for (final entry in fuel) {
        final liters = entry.liters ?? 0;
        final odometer = entry.odometer;
        if (odometer == null || liters <= 0) continue;
        if (lastFullOdometer == null) {
          if (entry.fullTank) {
            lastFullOdometer = odometer;
            segmentLiters = 0;
          }
          continue;
        }
        segmentLiters += liters;
        if (entry.fullTank) {
          final distance = odometer - lastFullOdometer;
          if (distance > 0 && segmentLiters > 0) {
            consume.add((segmentLiters / distance) * 100);
          }
          lastFullOdometer = odometer;
          segmentLiters = 0;
        }
      }
      if (consume.isNotEmpty) {
        final sum = consume.fold<double>(0, (value, item) => value + item);
        averageConsumption =
            double.parse((sum / consume.length).toStringAsFixed(2));
        lastConsumption = double.parse(consume.last.toStringAsFixed(2));
      }
    }

    final oilIntervalKm = vehicle?.oilIntervalKm ?? 0;
    final oilIntervalMonths = vehicle?.oilIntervalMonths ?? 0;
    final oilBaseOdometer = lastOil?.odometer ?? vehicle?.odometerStart ?? 0;
    final oilNextOdometer =
        oilIntervalKm > 0 ? oilBaseOdometer + oilIntervalKm : null;
    final oilRemainingKm =
        oilNextOdometer == null ? null : oilNextOdometer - lastOdometer;

    final oilBaseDate =
        (lastOil?.date ?? '').trim().isEmpty ? todayString() : lastOil!.date;
    var oilNextDate = '';
    int? oilDaysRemaining;
    if (oilIntervalMonths > 0) {
      final base = DateTime.tryParse(oilBaseDate);
      if (base != null) {
        final next = _addMonths(base, oilIntervalMonths);
        oilNextDate =
            '${next.year}-${pad2(next.month)}-${pad2(next.day)}';
        final now = DateTime.now();
        oilDaysRemaining = next
            .difference(DateTime(now.year, now.month, now.day))
            .inDays;
      }
    }

    var oilStatus = 'ok';
    if ((oilRemainingKm != null && oilRemainingKm <= 0) ||
        (oilDaysRemaining != null && oilDaysRemaining <= 0)) {
      oilStatus = 'critical';
    } else if ((oilRemainingKm != null && oilRemainingKm <= 500) ||
        (oilDaysRemaining != null && oilDaysRemaining <= 30)) {
      oilStatus = 'warning';
    }
    if (oilRemainingKm == null && oilDaysRemaining == null) {
      oilStatus = 'none';
    }

    return VehicleSummary(
      fuelCount: fuelCount,
      fuelCost: fuelCost,
      totalCost: totalCost,
      lastOdometer: lastOdometer,
      lastFuelOdometer: lastFuel?.odometer ?? 0,
      totalLiters: totalLiters,
      lastFuelLevel:
          lastFuel?.fuelLevelPercent?.round() ??
              (lastFuel != null && lastFuel.fullTank ? 100 : 0),
      averageConsumption: averageConsumption,
      lastConsumption: lastConsumption,
      totalBurned: totalBurned,
      distanceTracked: distanceTracked,
      oilNextOdometer: oilNextOdometer,
      oilRemainingKm: oilRemainingKm,
      oilNextDate: oilNextDate,
      oilDaysRemaining: oilDaysRemaining,
      oilStatus: oilStatus,
    );
  }

  Future<List<TransactionRecord>> vehicleTransactions(String vehicleLocalId) async {
    final all = await db.transactions();
    return all.where((tx) => tx.vehicleLocalId == vehicleLocalId).toList();
  }

  Future<void> setBudget({
    required CategoryRecord category,
    required String month,
    required int amount,
  }) async {
    final existing = await db.budgetByCategoryMonth(category.localId, month);
    final localId = existing?.localId ?? 'u${_uuid.v4()}';

    if (amount <= 0) {
      final hadServer = existing?.serverId != null;
      if (existing != null) {
        await db.deleteBudgetLocal(localId);
      }
      await db.deletePendingForLocal('budget', localId);
      if (hadServer) {
        await db.addPending('budget', 'update', localId, {
          'categoryLocalId': category.localId,
          'month': month,
          'amount': 0,
        });
      }
      return;
    }

    final budget = BudgetRecord(
      localId: localId,
      serverId: existing?.serverId,
      categoryLocalId: category.localId,
      month: month,
      amount: amount,
    );
    await db.saveBudget(budget);
    await db.deletePendingForLocal('budget', localId);
    await db.addPending('budget', 'update', localId, {
      'categoryLocalId': category.localId,
      'month': month,
      'amount': amount,
    });
  }

  Future<PeriodSummary> summary(String month) async {
    final startDay = await fiscalStartDay;
    final bounds = periodBounds(month, startDay);
    final allTx = await db.transactions();
    final cats = await db.categories();
    final monthBudgets = (await db.budgets()).where((b) => b.month == month).toList();

    var balanceIncome = 0;
    var balanceExpense = 0;
    var monthIncome = 0;
    var monthExpense = 0;
    final spentByCategory = <String, int>{};
    final weekByDate = <String, int>{};
    final weekStart = shiftDate(todayString(), -6);

    for (final tx in allTx) {
      if (tx.type == 'income') {
        balanceIncome += tx.amount;
      } else {
        balanceExpense += tx.amount;
      }

      if (tx.date.compareTo(bounds.startString) >= 0 && tx.date.compareTo(bounds.endString) <= 0) {
        if (tx.type == 'income') {
          monthIncome += tx.amount;
        } else {
          monthExpense += tx.amount;
          if (tx.categoryLocalId != null) {
            spentByCategory.update(
              tx.categoryLocalId!,
              (value) => value + tx.amount,
              ifAbsent: () => tx.amount,
            );
          }
        }
      }

      if (tx.type == 'expense' &&
          tx.date.compareTo(weekStart) >= 0 &&
          tx.date.compareTo(todayString()) <= 0) {
        weekByDate.update(tx.date, (value) => value + tx.amount, ifAbsent: () => tx.amount);
      }
    }

    final budgetByCategory = {
      for (final budget in monthBudgets) budget.categoryLocalId: budget.amount,
    };

    final progress = <CategoryProgress>[];
    for (final category in cats) {
      final spent = spentByCategory[category.localId] ?? 0;
      final budget = budgetByCategory[category.localId] ?? 0;
      if (spent > 0 || budget > 0) {
        progress.add(CategoryProgress(category: category, spent: spent, budget: budget));
      }
    }
    progress.sort((a, b) => b.spent.compareTo(a.spent));

    final week = buildWeekDays(weekByDate);
    final monthTx = allTx.where(
      (tx) => tx.date.compareTo(bounds.startString) >= 0 && tx.date.compareTo(bounds.endString) <= 0,
    );

    return PeriodSummary(
      month: month,
      balance: balanceIncome - balanceExpense,
      income: monthIncome,
      expense: monthExpense,
      budgetTotal: monthBudgets.fold<int>(0, (sum, item) => sum + item.amount),
      budgetSpent: progress.fold<int>(0, (sum, item) => sum + item.spent),
      week: week,
      categories: progress,
      recent: monthTx.take(5).toList(),
    );
  }

  Future<List<MonthlyStat>> monthlyStats({String? endMonth, int count = 6}) async {
    final startDay = await fiscalStartDay;
    final months = recentMonths(count, endMonth: endMonth);
    final stats = <String, MonthlyStat>{
      for (final month in months) month: MonthlyStat(month, shortMonthLabel(month), 0, 0),
    };
    final allTx = await db.transactions();
    for (final tx in allTx) {
      final key = periodKeyForDate(tx.date, startDay);
      final existing = stats[key];
      if (existing == null) continue;
      stats[key] = MonthlyStat(
        existing.month,
        existing.label,
        existing.income + (tx.type == 'income' ? tx.amount : 0),
        existing.expense + (tx.type == 'expense' ? tx.amount : 0),
      );
    }
    return months.map((month) => stats[month]!).toList();
  }

  Future<Map<String, int>> categoryTotals(String month) async {
    final startDay = await fiscalStartDay;
    final bounds = periodBounds(month, startDay);
    final allTx = await db.transactions();
    final totals = <String, int>{};
    for (final tx in allTx) {
      if (tx.type != 'expense') continue;
      if (tx.date.compareTo(bounds.startString) < 0 || tx.date.compareTo(bounds.endString) > 0) {
        continue;
      }
      if (tx.categoryLocalId == null) continue;
      totals.update(tx.categoryLocalId!, (value) => value + tx.amount, ifAbsent: () => tx.amount);
    }
    return totals;
  }

  Future<String> exportCsv() async {
    final response = await api.exportCsv();
    final csv = response['csv'];
    if (csv is! String) throw const ApiException('Ekspor CSV tidak valid.');
    return csv;
  }

  Future<int> importCsv(String csv) async {
    final response = await api.importCsv(csv);
    await pullSnapshot();
    return response['transactionsImported'] as int? ?? 0;
  }

  Future<String> exportFilename() async {
    final now = DateTime.now();
    final stamp =
        '${now.year}${pad2(now.month)}${pad2(now.day)}-${pad2(now.hour)}${pad2(now.minute)}${pad2(now.second)}';
    return 'uangku-transaksi-$stamp.csv';
  }
}
