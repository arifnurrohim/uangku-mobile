import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/quick_amounts.dart';
import '../models.dart';

class LocalDb {
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final base = await getDatabasesPath();
    _database = await openDatabase(
      p.join(base, 'uangku_mobile.db'),
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE categories (
            local_id TEXT PRIMARY KEY,
            server_id INTEGER UNIQUE,
            name TEXT NOT NULL,
            icon TEXT NOT NULL DEFAULT 'category',
            color TEXT NOT NULL DEFAULT 'primary',
            sort_order INTEGER NOT NULL DEFAULT 0,
            deleted INTEGER NOT NULL DEFAULT 0,
            vehicle_local_id TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE transactions (
            local_id TEXT PRIMARY KEY,
            server_id INTEGER UNIQUE,
            category_local_id TEXT,
            type TEXT NOT NULL,
            amount INTEGER NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            date TEXT NOT NULL,
            time TEXT NOT NULL DEFAULT '',
            deleted INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            vehicle_local_id TEXT,
            vehicle_expense_type TEXT NOT NULL DEFAULT '',
            odometer INTEGER,
            liters REAL,
            full_tank INTEGER NOT NULL DEFAULT 1,
            fuel_level_percent REAL
          )
        ''');
        await db.execute('''
          CREATE TABLE budgets (
            local_id TEXT PRIMARY KEY,
            server_id INTEGER UNIQUE,
            category_local_id TEXT NOT NULL,
            month TEXT NOT NULL,
            amount INTEGER NOT NULL DEFAULT 0,
            deleted INTEGER NOT NULL DEFAULT 0,
            UNIQUE(category_local_id, month)
          )
        ''');
        await db.execute('''
          CREATE TABLE pending_ops (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            entity TEXT NOT NULL,
            op TEXT NOT NULL,
            local_id TEXT NOT NULL,
            payload TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE meta (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE vehicles (
            local_id TEXT PRIMARY KEY,
            server_id INTEGER UNIQUE,
            name TEXT NOT NULL,
            kind TEXT NOT NULL DEFAULT 'car',
            plate TEXT NOT NULL DEFAULT '',
            fuel_type TEXT NOT NULL DEFAULT 'gasoline',
            tank_size REAL NOT NULL DEFAULT 0,
            odometer_start INTEGER NOT NULL DEFAULT 0,
            oil_interval_km INTEGER NOT NULL DEFAULT 5000,
            oil_interval_months INTEGER NOT NULL DEFAULT 6,
            deleted INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('CREATE INDEX idx_transactions_date ON transactions(date)');
        await db.execute('CREATE INDEX idx_pending_local ON pending_ops(local_id)');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE categories ADD COLUMN vehicle_local_id TEXT');
          await db.execute("ALTER TABLE transactions ADD COLUMN vehicle_local_id TEXT");
          await db.execute("ALTER TABLE transactions ADD COLUMN vehicle_expense_type TEXT NOT NULL DEFAULT ''");
          await db.execute('ALTER TABLE transactions ADD COLUMN odometer INTEGER');
          await db.execute('ALTER TABLE transactions ADD COLUMN liters REAL');
          await db.execute('ALTER TABLE transactions ADD COLUMN full_tank INTEGER NOT NULL DEFAULT 1');
          await db.execute('ALTER TABLE transactions ADD COLUMN fuel_level_percent REAL');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS vehicles (
              local_id TEXT PRIMARY KEY,
              server_id INTEGER UNIQUE,
              name TEXT NOT NULL,
              kind TEXT NOT NULL DEFAULT 'car',
              plate TEXT NOT NULL DEFAULT '',
              fuel_type TEXT NOT NULL DEFAULT 'gasoline',
              tank_size REAL NOT NULL DEFAULT 0,
              odometer_start INTEGER NOT NULL DEFAULT 0,
              oil_interval_km INTEGER NOT NULL DEFAULT 5000,
              oil_interval_months INTEGER NOT NULL DEFAULT 6,
              deleted INTEGER NOT NULL DEFAULT 0
            )
          ''');
        }
      },
    );
    return _database!;
  }

  Future<String?> getMeta(String key) async {
    final db = await database;
    final rows = await db.query('meta', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  Future<void> setMeta(String key, String value) async {
    final db = await database;
    await db.insert(
      'meta',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteMeta(String key) async {
    final db = await database;
    await db.delete('meta', where: 'key = ?', whereArgs: [key]);
  }

  Future<Map<String, String>> allMeta() async {
    final db = await database;
    final rows = await db.query('meta');
    return {
      for (final row in rows) row['key'] as String: row['value'] as String,
    };
  }

  Future<void> clearUserData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('budgets');
      await txn.delete('vehicles');
      await txn.delete('categories');
      await txn.delete('pending_ops');
      await txn.delete(
        'meta',
        where: "key IN ('username','userId','lastSync','fiscalStartDay','period','tokenExpires','transactionTimeEnabled','addButtonPosition','budgetEnabled','vehicleEnabled','language','quickAmounts','isDemo')",
      );
    });
  }

  Future<List<CategoryRecord>> categories({bool includeDeleted = false}) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT c.*, v.name AS vehicle_name, v.kind AS vehicle_kind,
             v.tank_size AS vehicle_tank_size, v.fuel_type AS vehicle_fuel_type
        FROM categories c
        LEFT JOIN vehicles v ON v.local_id = c.vehicle_local_id
       ${includeDeleted ? '' : 'WHERE c.deleted = 0'}
       ORDER BY c.sort_order ASC, c.local_id ASC
    ''');
    return rows.map(CategoryRecord.fromMap).toList();
  }

  Future<List<TransactionRecord>> transactions({bool includeDeleted = false}) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT t.*, c.name AS category_name, c.icon, c.color,
             v.name AS vehicle_name
        FROM transactions t
        LEFT JOIN categories c ON c.local_id = t.category_local_id
        LEFT JOIN vehicles v ON v.local_id = t.vehicle_local_id
       ${includeDeleted ? '' : 'WHERE t.deleted = 0'}
       ORDER BY t.date DESC, t.created_at DESC
    ''');
    return rows.map(TransactionRecord.fromMap).toList();
  }

  Future<List<VehicleRecord>> vehicles({bool includeDeleted = false}) async {
    final db = await database;
    final rows = await db.query(
      'vehicles',
      where: includeDeleted ? null : 'deleted = 0',
      orderBy: 'name ASC, local_id ASC',
    );
    return rows.map(VehicleRecord.fromMap).toList();
  }

  Future<VehicleRecord?> vehicleByLocalId(String localId) async {
    final db = await database;
    final rows = await db.query('vehicles', where: 'local_id = ?', whereArgs: [localId], limit: 1);
    return rows.isEmpty ? null : VehicleRecord.fromMap(rows.first);
  }

  Future<void> saveVehicle(VehicleRecord vehicle) async {
    final db = await database;
    await db.insert(
      'vehicles',
      {
        'local_id': vehicle.localId,
        'server_id': vehicle.serverId,
        'name': vehicle.name,
        'kind': vehicle.kind,
        'plate': vehicle.plate,
        'fuel_type': vehicle.fuelType,
        'tank_size': vehicle.tankSize,
        'odometer_start': vehicle.odometerStart,
        'oil_interval_km': vehicle.oilIntervalKm,
        'oil_interval_months': vehicle.oilIntervalMonths,
        'deleted': vehicle.deleted ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> setVehicleDeleted(String localId, bool deleted) async {
    final db = await database;
    await db.update(
      'vehicles',
      {'deleted': deleted ? 1 : 0},
      where: 'local_id = ?',
      whereArgs: [localId],
    );
  }

  Future<void> removeVehicleLinks(String localId) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'categories',
        {'vehicle_local_id': null},
        where: 'vehicle_local_id = ?',
        whereArgs: [localId],
      );
      await txn.delete('transactions', where: 'vehicle_local_id = ?', whereArgs: [localId]);
    });
  }

  Future<void> setCategoryVehicle(String categoryLocalId, String? vehicleLocalId) async {
    final db = await database;
    await db.update(
      'categories',
      {'vehicle_local_id': vehicleLocalId},
      where: 'local_id = ?',
      whereArgs: [categoryLocalId],
    );
  }

  Future<void> replaceVehicles(List<dynamic> data) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('vehicles');
      for (final item in data) {
        final v = item as Map<String, dynamic>;
        final id = v['id'] as int;
        await txn.insert('vehicles', {
          'local_id': 'v$id',
          'server_id': id,
          'name': v['name'] as String? ?? '',
          'kind': v['kind'] as String? ?? 'car',
          'plate': v['plate'] as String? ?? '',
          'fuel_type': v['fuelType'] as String? ?? 'gasoline',
          'tank_size': (v['tankSize'] as num?)?.toDouble() ?? 0,
          'odometer_start': v['odometerStart'] as int? ?? 0,
          'oil_interval_km': v['oilIntervalKm'] as int? ?? 5000,
          'oil_interval_months': v['oilIntervalMonths'] as int? ?? 6,
          'deleted': 0,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<List<BudgetRecord>> budgets({bool includeDeleted = false}) async {
    final db = await database;
    final rows = await db.query(
      'budgets',
      where: includeDeleted ? null : 'deleted = 0',
      orderBy: 'month ASC, category_local_id ASC',
    );
    return rows.map(BudgetRecord.fromMap).toList();
  }

  Future<CategoryRecord?> categoryByLocalId(String localId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT c.*, v.name AS vehicle_name, v.kind AS vehicle_kind,
             v.tank_size AS vehicle_tank_size, v.fuel_type AS vehicle_fuel_type
        FROM categories c
        LEFT JOIN vehicles v ON v.local_id = c.vehicle_local_id
       WHERE c.local_id = ? LIMIT 1
    ''', [localId]);
    return rows.isEmpty ? null : CategoryRecord.fromMap(rows.first);
  }

  Future<CategoryRecord?> categoryByServerId(int serverId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT c.*, v.name AS vehicle_name, v.kind AS vehicle_kind,
             v.tank_size AS vehicle_tank_size, v.fuel_type AS vehicle_fuel_type
        FROM categories c
        LEFT JOIN vehicles v ON v.local_id = c.vehicle_local_id
       WHERE c.server_id = ? LIMIT 1
    ''', [serverId]);
    return rows.isEmpty ? null : CategoryRecord.fromMap(rows.first);
  }

  Future<TransactionRecord?> transactionByLocalId(String localId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT t.*, c.name AS category_name, c.icon, c.color,
             v.name AS vehicle_name
        FROM transactions t
        LEFT JOIN categories c ON c.local_id = t.category_local_id
        LEFT JOIN vehicles v ON v.local_id = t.vehicle_local_id
       WHERE t.local_id = ?
       LIMIT 1
    ''', [localId]);
    return rows.isEmpty ? null : TransactionRecord.fromMap(rows.first);
  }

  Future<BudgetRecord?> budgetByLocalId(String localId) async {
    final db = await database;
    final rows = await db.query('budgets', where: 'local_id = ?', whereArgs: [localId], limit: 1);
    return rows.isEmpty ? null : BudgetRecord.fromMap(rows.first);
  }

  Future<BudgetRecord?> budgetByCategoryMonth(String categoryLocalId, String month) async {
    final db = await database;
    final rows = await db.query(
      'budgets',
      where: 'category_local_id = ? AND month = ?',
      whereArgs: [categoryLocalId, month],
      limit: 1,
    );
    return rows.isEmpty ? null : BudgetRecord.fromMap(rows.first);
  }

  Future<void> saveCategory(CategoryRecord category) async {
    final db = await database;
    await db.insert(
      'categories',
      {
        'local_id': category.localId,
        'server_id': category.serverId,
        'name': category.name,
        'icon': category.icon,
        'color': category.color,
        'sort_order': category.sortOrder,
        'deleted': category.deleted ? 1 : 0,
        'vehicle_local_id': category.vehicleLocalId,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> saveTransaction(TransactionRecord tx) async {
    final db = await database;
    await db.insert(
      'transactions',
      {
        'local_id': tx.localId,
        'server_id': tx.serverId,
        'category_local_id': tx.categoryLocalId,
        'type': tx.type,
        'amount': tx.amount,
        'note': tx.note,
        'date': tx.date,
        'time': tx.time,
        'deleted': tx.deleted ? 1 : 0,
        'created_at': DateTime.now().toIso8601String(),
        'vehicle_local_id': tx.vehicleLocalId,
        'vehicle_expense_type': tx.vehicleExpenseType,
        'odometer': tx.odometer,
        'liters': tx.liters,
        'full_tank': tx.fullTank ? 1 : 0,
        'fuel_level_percent': tx.fuelLevelPercent,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> saveBudget(BudgetRecord budget) async {
    final db = await database;
    await db.insert(
      'budgets',
      {
        'local_id': budget.localId,
        'server_id': budget.serverId,
        'category_local_id': budget.categoryLocalId,
        'month': budget.month,
        'amount': budget.amount,
        'deleted': budget.deleted ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteBudgetLocal(String localId) async {
    final db = await database;
    await db.delete('budgets', where: 'local_id = ?', whereArgs: [localId]);
  }

  Future<void> removeTransactionLocal(String localId) async {
    final db = await database;
    await db.delete('transactions', where: 'local_id = ?', whereArgs: [localId]);
  }

  Future<void> setTransactionDeleted(String localId, bool deleted) async {
    final db = await database;
    await db.update(
      'transactions',
      {'deleted': deleted ? 1 : 0},
      where: 'local_id = ?',
      whereArgs: [localId],
    );
  }

  Future<void> removeCategoryLocal(String localId) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'transactions',
        {'category_local_id': null},
        where: 'category_local_id = ?',
        whereArgs: [localId],
      );
      await txn.delete('categories', where: 'local_id = ?', whereArgs: [localId]);
    });
  }

  Future<int> nextCategorySortOrder() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT COALESCE(MAX(sort_order), -1) AS max_sort FROM categories');
    return ((rows.first['max_sort'] as int?) ?? -1) + 1;
  }

  Future<void> setCategoryDeleted(String localId, bool deleted) async {
    final db = await database;
    await db.update(
      'categories',
      {'deleted': deleted ? 1 : 0},
      where: 'local_id = ?',
      whereArgs: [localId],
    );
  }

  Future<void> clearTransactionCategory(String categoryLocalId) async {
    final db = await database;
    await db.update(
      'transactions',
      {'category_local_id': null},
      where: 'category_local_id = ?',
      whereArgs: [categoryLocalId],
    );
  }

  Future<List<PendingOp>> pendingOps() async {
    final db = await database;
    final rows = await db.query('pending_ops', orderBy: 'id ASC');
    return rows
        .map((row) => PendingOp(
              id: row['id'] as int,
              entity: row['entity'] as String,
              op: row['op'] as String,
              localId: row['local_id'] as String,
              payload: jsonDecode(row['payload'] as String) as Map<String, dynamic>,
            ))
        .toList();
  }

  Future<int> pendingCount() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM pending_ops');
    return (rows.first['c'] as int?) ?? 0;
  }

  Future<int> addPending(String entity, String op, String localId, Map<String, dynamic> payload) async {
    final db = await database;
    return db.insert('pending_ops', {
      'entity': entity,
      'op': op,
      'local_id': localId,
      'payload': jsonEncode(payload),
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<PendingOp?> pendingCreateFor(String entity, String localId) async {
    final db = await database;
    final rows = await db.query(
      'pending_ops',
      where: 'entity = ? AND local_id = ? AND op = ?',
      whereArgs: [entity, localId, 'create'],
      orderBy: 'id ASC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return PendingOp(
      id: row['id'] as int,
      entity: row['entity'] as String,
      op: row['op'] as String,
      localId: row['local_id'] as String,
      payload: jsonDecode(row['payload'] as String) as Map<String, dynamic>,
    );
  }

  Future<void> updatePendingPayload(PendingOp op, Map<String, dynamic> payload) async {
    final db = await database;
    await db.update(
      'pending_ops',
      {'payload': jsonEncode(payload)},
      where: 'id = ?',
      whereArgs: [op.id],
    );
  }

  Future<void> deletePending(int id) async {
    final db = await database;
    await db.delete('pending_ops', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deletePendingForLocal(String entity, String localId) async {
    final db = await database;
    await db.delete(
      'pending_ops',
      where: 'entity = ? AND local_id = ?',
      whereArgs: [entity, localId],
    );
  }

  Future<void> saveSettingsPending({
    required int fiscalStartDay,
    required bool transactionTimeEnabled,
    required String addButtonPosition,
    required bool budgetEnabled,
    required bool vehicleEnabled,
    required String language,
    required List<int> quickAmounts,
  }) async {
    final db = await database;
    final payload = {
      'fiscalStartDay': fiscalStartDay,
      'transactionTimeEnabled': transactionTimeEnabled,
      'addButtonPosition': addButtonPosition,
      'budgetEnabled': budgetEnabled,
      'vehicleEnabled': vehicleEnabled,
      'language': language,
      'quickAmounts': quickAmounts,
    };
    await db.transaction((txn) async {
      await txn.delete('pending_ops', where: "entity = 'settings'");
      await txn.insert('pending_ops', {
        'entity': 'settings',
        'op': 'update',
        'local_id': 'settings',
        'payload': jsonEncode(payload),
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      for (final entry in payload.entries) {
        await txn.insert(
          'meta',
          {
            'key': entry.key,
            'value': entry.value is List
                ? jsonEncode(entry.value)
                : entry.value.toString(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> replaceSnapshot(Map<String, dynamic> data) async {
    final db = await database;
    final categories = (data['categories'] as List<dynamic>? ?? const []);
    final transactions = (data['transactions'] as List<dynamic>? ?? const []);
    final budgets = (data['budgets'] as List<dynamic>? ?? const []);
    final settings = (data['settings'] as Map<String, dynamic>? ?? const {});

    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('budgets');
      await txn.delete('categories');

      for (final item in categories) {
        final cat = item as Map<String, dynamic>;
        final id = cat['id'] as int;
        await txn.insert('categories', {
          'local_id': 'c$id',
          'server_id': id,
          'name': cat['name'] as String? ?? '',
          'icon': cat['icon'] as String? ?? 'category',
          'color': cat['color'] as String? ?? 'primary',
          'sort_order': cat['sortOrder'] as int? ?? 0,
          'deleted': 0,
          'vehicle_local_id': cat['vehicleId'] == null ? null : 'v${cat['vehicleId']}',
        });
      }

      for (final item in transactions) {
        final tx = item as Map<String, dynamic>;
        final id = tx['id'] as int;
        final categoryId = tx['categoryId'] as int?;
        final createdAt = '${tx['date']}T${(tx['time'] as String? ?? '00:00')}:00';
        await txn.insert('transactions', {
          'local_id': 't$id',
          'server_id': id,
          'category_local_id': categoryId == null ? null : 'c$categoryId',
          'type': tx['type'] as String,
          'amount': tx['amount'] as int,
          'note': tx['note'] as String? ?? '',
          'date': tx['date'] as String,
          'time': tx['time'] as String? ?? '',
          'deleted': 0,
          'created_at': createdAt,
          'vehicle_local_id': tx['vehicleId'] == null ? null : 'v${tx['vehicleId']}',
          'vehicle_expense_type': tx['vehicleExpenseType'] as String? ?? '',
          'odometer': tx['odometer'] as int?,
          'liters': (tx['liters'] as num?)?.toDouble(),
          'full_tank': tx['fullTank'] == false ? 0 : 1,
          'fuel_level_percent': (tx['fuelLevelPercent'] as num?)?.toDouble(),
        });
      }

      for (final item in budgets) {
        final budget = item as Map<String, dynamic>;
        final id = budget['id'] as int;
        final categoryId = budget['categoryId'] as int;
        await txn.insert('budgets', {
          'local_id': 'b$id',
          'server_id': id,
          'category_local_id': 'c$categoryId',
          'month': budget['month'] as String,
          'amount': budget['amount'] as int,
          'deleted': 0,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }

      final fiscalStart = settings['fiscalStartDay'] as int? ?? 1;
      final transactionTimeEnabled = settings['transactionTimeEnabled'] == true;
      final addButtonPosition = settings['addButtonPosition'] as String? ?? 'right';
      final budgetEnabled = settings['budgetEnabled'] == true;
      final vehicleEnabled = settings['vehicleEnabled'] == true;
      final language = settings['language'] == 'en' ? 'en' : 'id';
      final hasQuickAmounts = settings.containsKey('quickAmounts');
      final quickAmounts = normalizeQuickAmounts(settings['quickAmounts']);
      await txn.insert(
        'meta',
        {'key': 'fiscalStartDay', 'value': fiscalStart.toString()},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'meta',
        {'key': 'transactionTimeEnabled', 'value': transactionTimeEnabled ? '1' : '0'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'meta',
        {'key': 'addButtonPosition', 'value': addButtonPosition},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'meta',
        {'key': 'budgetEnabled', 'value': budgetEnabled ? '1' : '0'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'meta',
        {'key': 'vehicleEnabled', 'value': vehicleEnabled ? '1' : '0'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'meta',
        {'key': 'language', 'value': language},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (hasQuickAmounts) {
        await txn.insert(
          'meta',
          {'key': 'quickAmounts', 'value': encodeQuickAmounts(quickAmounts)},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      if (settings['period'] is String) {
        await txn.insert(
          'meta',
          {'key': 'period', 'value': settings['period'] as String},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await txn.insert(
        'meta',
        {'key': 'lastSync', 'value': DateTime.now().toIso8601String()},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }
}
