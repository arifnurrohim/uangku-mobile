import 'dart:async';

import 'package:flutter/material.dart';

import '../core/i18n.dart';
import '../core/quick_amounts.dart';
import '../data/api_client.dart';
import '../data/repository.dart';
import '../models.dart';

enum AppStatus { loading, loggedOut, loggedIn }

class AppState extends ChangeNotifier with WidgetsBindingObserver {
  final Repository repo = Repository();

  AppStatus status = AppStatus.loading;
  bool syncing = false;
  String? errorMessage;
  DateTime? lastSync;
  int pending = 0;
  int fiscalStartDay = 1;
  bool transactionTimeEnabled = false;
  bool budgetEnabled = false;
  bool vehicleEnabled = false;
  bool isDemo = false;
  String addButtonPosition = 'right';
  String language = 'id';
  List<int> quickAmounts = List<int>.from(defaultQuickAmounts);
  String syncInterval = 'launch';
  String themeName = 'catppuccin';
  String baseUrl = ApiClient.defaultBaseUrl;
  String? username;
  Timer? _syncTimer;

  bool get isLoggedIn => status == AppStatus.loggedIn;

  ThemeMode get themeMode {
    if (themeName == 'light') return ThemeMode.light;
    if (themeName == 'dark' || themeName == 'catppuccin') return ThemeMode.dark;
    return ThemeMode.system;
  }

  Future<void> initialize() async {
    WidgetsBinding.instance.addObserver(this);
    await repo.init();
    baseUrl = repo.baseUrl;
    fiscalStartDay = await repo.fiscalStartDay;
    transactionTimeEnabled = await repo.transactionTimeEnabled;
    budgetEnabled = await repo.budgetEnabled;
    vehicleEnabled = await repo.vehicleEnabled;
    isDemo = repo.isDemo;
    addButtonPosition = await repo.addButtonPosition;
    language = await repo.language;
    AppLocale.language = language;
    quickAmounts = await repo.quickAmounts;
    syncInterval = await repo.syncInterval;
    themeName = await repo.themeMode;
    lastSync = await repo.lastSync;
    pending = await repo.pendingCount();

    if (repo.hasToken) {
      final restored = await repo.restoreSession();
      if (restored) {
        status = AppStatus.loggedIn;
        username = repo.username;
        await _refreshMeta();
        _scheduleTimer();
        notifyListeners();
        unawaited(syncNow(silent: true));
        return;
      }
    }

    status = AppStatus.loggedOut;
    notifyListeners();
  }

  Future<void> login(String url, String user, String password) async {
    errorMessage = null;
    await repo.login(url, user, password);
    baseUrl = repo.baseUrl;
    username = repo.username;
    isDemo = repo.isDemo;
    status = AppStatus.loggedIn;
    await _refreshMeta();
    _scheduleTimer();
    notifyListeners();
  }

  Future<void> demoLogin(String url) async {
    errorMessage = null;
    await repo.demoLogin(url);
    baseUrl = repo.baseUrl;
    username = repo.username;
    isDemo = repo.isDemo;
    status = AppStatus.loggedIn;
    await _refreshMeta();
    _scheduleTimer();
    notifyListeners();
  }

  Future<void> register(String url, String user, String password) async {
    errorMessage = null;
    await repo.register(url, user, password);
    baseUrl = repo.baseUrl;
    username = repo.username;
    isDemo = repo.isDemo;
    status = AppStatus.loggedIn;
    await _refreshMeta();
    _scheduleTimer();
    notifyListeners();
  }

  Future<void> logout() async {
    _syncTimer?.cancel();
    await repo.logout();
    status = AppStatus.loggedOut;
    username = null;
    isDemo = false;
    pending = 0;
    lastSync = null;
    errorMessage = null;
    quickAmounts = List<int>.from(defaultQuickAmounts);
    notifyListeners();
  }

  Future<void> syncNow({bool silent = false}) async {
    if (!isLoggedIn || syncing) return;
    syncing = true;
    if (!silent) errorMessage = null;
    notifyListeners();
    try {
      await repo.sync();
      errorMessage = null;
      await _refreshMeta();
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await repo.logout();
        status = AppStatus.loggedOut;
        username = null;
        errorMessage = 'Sesi berakhir. Silakan masuk kembali.';
      } else {
        errorMessage = error.message;
      }
    } catch (error) {
      errorMessage = 'Sinkronisasi gagal: $error';
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  Future<void> _refreshMeta() async {
    fiscalStartDay = await repo.fiscalStartDay;
    transactionTimeEnabled = await repo.transactionTimeEnabled;
    budgetEnabled = await repo.budgetEnabled;
    vehicleEnabled = await repo.vehicleEnabled;
    isDemo = repo.isDemo;
    addButtonPosition = await repo.addButtonPosition;
    language = await repo.language;
    AppLocale.language = language;
    quickAmounts = await repo.quickAmounts;
    lastSync = await repo.lastSync;
    pending = await repo.pendingCount();
  }

  void _scheduleTimer() {
    _syncTimer?.cancel();
    if (!isLoggedIn || syncInterval == 'launch') return;
    _syncTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (status != AppStatus.loggedIn || syncing) return;
      final due = _isSyncDue();
      if (due) unawaited(syncNow(silent: true));
    });
  }

  bool _isSyncDue() {
    final last = lastSync;
    if (last == null) return true;
    final elapsed = DateTime.now().difference(last);
    if (syncInterval == 'hour') return elapsed >= const Duration(hours: 1);
    if (syncInterval == 'day') return elapsed >= const Duration(days: 1);
    if (syncInterval == 'week') return elapsed >= const Duration(days: 7);
    return false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && isLoggedIn) {
      if (syncInterval == 'launch' || _isSyncDue()) {
        unawaited(syncNow(silent: true));
      }
    }
  }

  Future<void> setSyncInterval(String value) async {
    syncInterval = value;
    await repo.setSyncInterval(value);
    _scheduleTimer();
    notifyListeners();
  }

  Future<void> setThemeName(String value) async {
    if (!const ['system', 'light', 'dark', 'catppuccin'].contains(value)) return;
    themeName = value;
    await repo.setThemeMode(value);
    notifyListeners();
  }

  Future<void> setFiscalStartDay(int day) async {
    fiscalStartDay = day.clamp(1, 31);
    await repo.setFiscalStartDay(fiscalStartDay);
    pending = await repo.pendingCount();
    notifyListeners();
    unawaited(syncNow(silent: true));
  }

  Future<void> setTransactionTimeEnabled(bool value) async {
    transactionTimeEnabled = value;
    await repo.setTransactionTimeEnabled(value);
    pending = await repo.pendingCount();
    notifyListeners();
    unawaited(syncNow(silent: true));
  }

  Future<void> setAddButtonPosition(String value) async {
    if (!const ['header', 'left', 'right'].contains(value)) return;
    addButtonPosition = value;
    await repo.setAddButtonPosition(value);
    pending = await repo.pendingCount();
    notifyListeners();
    unawaited(syncNow(silent: true));
  }

  Future<void> setQuickAmounts(List<int> values) async {
    quickAmounts = normalizeQuickAmounts(values);
    await repo.setQuickAmounts(quickAmounts);
    pending = await repo.pendingCount();
    notifyListeners();
    unawaited(syncNow(silent: true));
  }

  Future<void> setBudgetEnabled(bool value) async {
    budgetEnabled = value;
    await repo.setBudgetEnabled(value);
    pending = await repo.pendingCount();
    notifyListeners();
    unawaited(syncNow(silent: true));
  }

  Future<void> setVehicleEnabled(bool value) async {
    vehicleEnabled = value;
    await repo.setVehicleEnabled(value);
    pending = await repo.pendingCount();
    notifyListeners();
    unawaited(syncNow(silent: true));
  }

  Future<void> setLanguage(String value) async {
    if (!const ['id', 'en'].contains(value)) return;
    language = value;
    AppLocale.language = value;
    await repo.setLanguage(value);
    pending = await repo.pendingCount();
    notifyListeners();
    unawaited(syncNow(silent: true));
  }

  Future<void> setBaseUrl(String value) async {
    await repo.setBaseUrl(value);
    baseUrl = repo.baseUrl;
    notifyListeners();
    unawaited(syncNow(silent: true));
  }

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  Future<List<CategoryRecord>> categories() => repo.categories();
  Future<List<TransactionRecord>> transactions() => repo.transactions();
  Future<List<BudgetRecord>> budgets() => repo.budgets();
  Future<BudgetRecord?> budgetFor(String categoryLocalId, String month) =>
      repo.budgetFor(categoryLocalId, month);
  Future<PeriodSummary> summary(String month) => repo.summary(month);
  Future<List<MonthlyStat>> monthlyStats({String? endMonth, int count = 6}) =>
      repo.monthlyStats(endMonth: endMonth, count: count);
  Future<Map<String, int>> categoryTotals(String month) => repo.categoryTotals(month);

  Future<void> addTransaction({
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
    await repo.addTransaction(
      type: type,
      amount: amount,
      note: note,
      date: date,
      time: time,
      category: category,
      vehicleLocalId: vehicleLocalId,
      vehicleExpenseType: vehicleExpenseType,
      odometer: odometer,
      liters: liters,
      fullTank: fullTank,
      fuelLevelPercent: fuelLevelPercent,
    );
    await _afterMutation(sync: false);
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
    await repo.updateTransaction(
      existing,
      type: type,
      amount: amount,
      note: note,
      date: date,
      time: time,
      category: category,
      vehicleLocalId: vehicleLocalId,
      vehicleExpenseType: vehicleExpenseType,
      odometer: odometer,
      liters: liters,
      fullTank: fullTank,
      fuelLevelPercent: fuelLevelPercent,
    );
    await _afterMutation();
  }

  Future<void> deleteTransaction(TransactionRecord tx) async {
    await repo.deleteTransaction(tx);
    await _afterMutation();
  }

  Future<List<VehicleRecord>> vehicles() => repo.vehicles();
  Future<VehicleSummary> vehicleSummary(String localId) => repo.vehicleSummary(localId);
  Future<List<TransactionRecord>> vehicleTransactions(String localId) =>
      repo.vehicleTransactions(localId);

  Future<VehicleRecord> addVehicle(VehicleRecord draft) async {
    final vehicle = await repo.addVehicle(draft);
    await _afterMutation();
    return vehicle;
  }

  Future<void> updateVehicle(VehicleRecord existing, VehicleRecord draft) async {
    await repo.updateVehicle(existing, draft);
    await _afterMutation();
  }

  Future<void> deleteVehicle(VehicleRecord vehicle) async {
    await repo.deleteVehicle(vehicle);
    await _afterMutation();
  }

  Future<void> setCategoryVehicle(CategoryRecord category, String? vehicleLocalId) async {
    await repo.setCategoryVehicle(category, vehicleLocalId);
    await _afterMutation();
  }

  Future<CategoryRecord> addCategory({
    required String name,
    required String icon,
    required String color,
  }) async {
    final category = await repo.addCategory(name: name, icon: icon, color: color);
    await _afterMutation();
    return category;
  }

  Future<void> updateCategory(
    CategoryRecord existing, {
    required String name,
    required String icon,
    required String color,
  }) async {
    await repo.updateCategory(existing, name: name, icon: icon, color: color);
    await _afterMutation();
  }

  Future<void> deleteCategory(CategoryRecord category) async {
    await repo.deleteCategory(category);
    await _afterMutation();
  }

  Future<void> setBudget({
    required CategoryRecord category,
    required String month,
    required int amount,
  }) async {
    await repo.setBudget(category: category, month: month, amount: amount);
    await _afterMutation();
  }

  Future<void> _afterMutation({bool sync = true}) async {
    pending = await repo.pendingCount();
    notifyListeners();
    if (sync && isLoggedIn) {
      unawaited(syncNow(silent: true));
    }
  }

  Future<String> exportCsv() => repo.exportCsv();
  Future<String> exportFilename() => repo.exportFilename();

  Future<int> importCsv(String csv) async {
    final count = await repo.importCsv(csv);
    await _refreshMeta();
    notifyListeners();
    return count;
  }

}
