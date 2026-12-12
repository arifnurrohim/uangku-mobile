class CategoryRecord {
  final String localId;
  final int? serverId;
  final String name;
  final String icon;
  final String color;
  final int sortOrder;
  final bool deleted;
  final String? vehicleLocalId;
  final String vehicleName;
  final String vehicleKind;
  final double vehicleTankSize;
  final String vehicleFuelType;

  const CategoryRecord({
    required this.localId,
    this.serverId,
    required this.name,
    required this.icon,
    required this.color,
    this.sortOrder = 0,
    this.deleted = false,
    this.vehicleLocalId,
    this.vehicleName = '',
    this.vehicleKind = '',
    this.vehicleTankSize = 0,
    this.vehicleFuelType = '',
  });

  factory CategoryRecord.fromMap(Map<String, dynamic> map) => CategoryRecord(
        localId: map['local_id'] as String,
        serverId: map['server_id'] as int?,
        name: map['name'] as String,
        icon: (map['icon'] as String?) ?? 'category',
        color: (map['color'] as String?) ?? 'primary',
        sortOrder: (map['sort_order'] as int?) ?? 0,
        deleted: (map['deleted'] as int? ?? 0) == 1,
        vehicleLocalId: map['vehicle_local_id'] as String?,
        vehicleName: (map['vehicle_name'] as String?) ?? '',
        vehicleKind: (map['vehicle_kind'] as String?) ?? '',
        vehicleTankSize: (map['vehicle_tank_size'] as num?)?.toDouble() ?? 0,
        vehicleFuelType: (map['vehicle_fuel_type'] as String?) ?? '',
      );

  CategoryRecord copyWith({
    String? name,
    String? icon,
    String? color,
    int? sortOrder,
    int? serverId,
    bool? deleted,
    String? vehicleLocalId,
    bool clearVehicle = false,
  }) =>
      CategoryRecord(
        localId: localId,
        serverId: serverId ?? this.serverId,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        color: color ?? this.color,
        sortOrder: sortOrder ?? this.sortOrder,
        deleted: deleted ?? this.deleted,
        vehicleLocalId: clearVehicle ? null : (vehicleLocalId ?? this.vehicleLocalId),
        vehicleName: clearVehicle ? '' : vehicleName,
        vehicleKind: clearVehicle ? '' : vehicleKind,
        vehicleTankSize: clearVehicle ? 0 : vehicleTankSize,
        vehicleFuelType: clearVehicle ? '' : vehicleFuelType,
      );
}

class TransactionRecord {
  final String localId;
  final int? serverId;
  final String? categoryLocalId;
  final String type;
  final int amount;
  final String note;
  final String date;
  final String time;
  final bool deleted;
  final String categoryName;
  final String icon;
  final String color;
  final String? vehicleLocalId;
  final String vehicleName;
  final String vehicleExpenseType;
  final int? odometer;
  final double? liters;
  final bool fullTank;
  final double? fuelLevelPercent;

  const TransactionRecord({
    required this.localId,
    this.serverId,
    this.categoryLocalId,
    required this.type,
    required this.amount,
    this.note = '',
    required this.date,
    this.time = '',
    this.deleted = false,
    this.categoryName = '',
    this.icon = 'category',
    this.color = 'primary',
    this.vehicleLocalId,
    this.vehicleName = '',
    this.vehicleExpenseType = '',
    this.odometer,
    this.liters,
    this.fullTank = true,
    this.fuelLevelPercent,
  });

  factory TransactionRecord.fromMap(Map<String, dynamic> map) => TransactionRecord(
        localId: map['local_id'] as String,
        serverId: map['server_id'] as int?,
        categoryLocalId: map['category_local_id'] as String?,
        type: map['type'] as String,
        amount: map['amount'] as int,
        note: (map['note'] as String?) ?? '',
        date: map['date'] as String,
        time: (map['time'] as String?) ?? '',
        deleted: (map['deleted'] as int? ?? 0) == 1,
        categoryName: (map['category_name'] as String?) ?? '',
        icon: (map['icon'] as String?) ?? 'category',
        color: (map['color'] as String?) ?? 'primary',
        vehicleLocalId: map['vehicle_local_id'] as String?,
        vehicleName: (map['vehicle_name'] as String?) ?? '',
        vehicleExpenseType: (map['vehicle_expense_type'] as String?) ?? '',
        odometer: (map['odometer'] as num?)?.toInt(),
        liters: (map['liters'] as num?)?.toDouble(),
        fullTank: (map['full_tank'] as int? ?? 1) == 1,
        fuelLevelPercent: (map['fuel_level_percent'] as num?)?.toDouble(),
      );

  bool get isIncome => type == 'income';

  TransactionRecord copyWith({
    String? categoryLocalId,
    String? type,
    int? amount,
    String? note,
    String? date,
    String? time,
    int? serverId,
    bool? deleted,
    String? categoryName,
    String? icon,
    String? color,
    String? vehicleLocalId,
    String? vehicleName,
    String? vehicleExpenseType,
    int? odometer,
    double? liters,
    bool? fullTank,
    double? fuelLevelPercent,
    bool clearVehicle = false,
  }) =>
      TransactionRecord(
        localId: localId,
        serverId: serverId ?? this.serverId,
        categoryLocalId: categoryLocalId ?? this.categoryLocalId,
        type: type ?? this.type,
        amount: amount ?? this.amount,
        note: note ?? this.note,
        date: date ?? this.date,
        time: time ?? this.time,
        deleted: deleted ?? this.deleted,
        categoryName: categoryName ?? this.categoryName,
        icon: icon ?? this.icon,
        color: color ?? this.color,
        vehicleLocalId: clearVehicle ? null : (vehicleLocalId ?? this.vehicleLocalId),
        vehicleName: clearVehicle ? '' : (vehicleName ?? this.vehicleName),
        vehicleExpenseType: clearVehicle ? '' : (vehicleExpenseType ?? this.vehicleExpenseType),
        odometer: clearVehicle ? null : (odometer ?? this.odometer),
        liters: clearVehicle ? null : (liters ?? this.liters),
        fullTank: clearVehicle ? true : (fullTank ?? this.fullTank),
        fuelLevelPercent: clearVehicle ? null : (fuelLevelPercent ?? this.fuelLevelPercent),
      );
}

class VehicleRecord {
  final String localId;
  final int? serverId;
  final String name;
  final String kind;
  final String plate;
  final String fuelType;
  final double tankSize;
  final int odometerStart;
  final int oilIntervalKm;
  final int oilIntervalMonths;
  final bool deleted;

  const VehicleRecord({
    required this.localId,
    this.serverId,
    required this.name,
    this.kind = 'car',
    this.plate = '',
    this.fuelType = 'gasoline',
    this.tankSize = 0,
    this.odometerStart = 0,
    this.oilIntervalKm = 5000,
    this.oilIntervalMonths = 6,
    this.deleted = false,
  });

  factory VehicleRecord.fromMap(Map<String, dynamic> map) => VehicleRecord(
        localId: map['local_id'] as String,
        serverId: map['server_id'] as int?,
        name: (map['name'] as String?) ?? '',
        kind: (map['kind'] as String?) ?? 'car',
        plate: (map['plate'] as String?) ?? '',
        fuelType: (map['fuel_type'] as String?) ?? 'gasoline',
        tankSize: (map['tank_size'] as num?)?.toDouble() ?? 0,
        odometerStart: (map['odometer_start'] as int?) ?? 0,
        oilIntervalKm: (map['oil_interval_km'] as int?) ?? 5000,
        oilIntervalMonths: (map['oil_interval_months'] as int?) ?? 6,
        deleted: (map['deleted'] as int? ?? 0) == 1,
      );

  VehicleRecord copyWith({
    int? serverId,
    String? name,
    String? kind,
    String? plate,
    String? fuelType,
    double? tankSize,
    int? odometerStart,
    int? oilIntervalKm,
    int? oilIntervalMonths,
    bool? deleted,
  }) =>
      VehicleRecord(
        localId: localId,
        serverId: serverId ?? this.serverId,
        name: name ?? this.name,
        kind: kind ?? this.kind,
        plate: plate ?? this.plate,
        fuelType: fuelType ?? this.fuelType,
        tankSize: tankSize ?? this.tankSize,
        odometerStart: odometerStart ?? this.odometerStart,
        oilIntervalKm: oilIntervalKm ?? this.oilIntervalKm,
        oilIntervalMonths: oilIntervalMonths ?? this.oilIntervalMonths,
        deleted: deleted ?? this.deleted,
      );
}

class VehicleSummary {
  final int fuelCount;
  final int fuelCost;
  final int totalCost;
  final int lastOdometer;
  final int lastFuelOdometer;
  final double totalLiters;
  final int lastFuelLevel;
  final double? averageConsumption;
  final double? lastConsumption;
  final double? totalBurned;
  final int? distanceTracked;
  final int? oilNextOdometer;
  final int? oilRemainingKm;
  final String oilNextDate;
  final int? oilDaysRemaining;
  final String oilStatus;

  const VehicleSummary({
    this.fuelCount = 0,
    this.fuelCost = 0,
    this.totalCost = 0,
    this.lastOdometer = 0,
    this.lastFuelOdometer = 0,
    this.totalLiters = 0,
    this.lastFuelLevel = 0,
    this.averageConsumption,
    this.lastConsumption,
    this.totalBurned,
    this.distanceTracked,
    this.oilNextOdometer,
    this.oilRemainingKm,
    this.oilNextDate = '',
    this.oilDaysRemaining,
    this.oilStatus = 'none',
  });
}

class BudgetRecord {
  final String localId;
  final int? serverId;
  final String categoryLocalId;
  final String month;
  final int amount;
  final bool deleted;

  const BudgetRecord({
    required this.localId,
    this.serverId,
    required this.categoryLocalId,
    required this.month,
    required this.amount,
    this.deleted = false,
  });

  factory BudgetRecord.fromMap(Map<String, dynamic> map) => BudgetRecord(
        localId: map['local_id'] as String,
        serverId: map['server_id'] as int?,
        categoryLocalId: map['category_local_id'] as String,
        month: map['month'] as String,
        amount: map['amount'] as int,
        deleted: (map['deleted'] as int? ?? 0) == 1,
      );
}

class PendingOp {
  final int id;
  final String entity;
  final String op;
  final String localId;
  final Map<String, dynamic> payload;

  const PendingOp({
    required this.id,
    required this.entity,
    required this.op,
    required this.localId,
    required this.payload,
  });
}

class CategoryProgress {
  final CategoryRecord category;
  final int spent;
  final int budget;

  const CategoryProgress({
    required this.category,
    required this.spent,
    required this.budget,
  });

  int get remaining => budget - spent;
  double get ratio => budget > 0 ? spent / budget : (spent > 0 ? 1 : 0);
  String get status => ratio > 1 ? 'over' : (ratio >= 0.8 ? 'warning' : 'safe');
}

class WeekDay {
  final String date;
  final String label;
  final int total;

  const WeekDay(this.date, this.label, this.total);
}

class PeriodSummary {
  final String month;
  final int balance;
  final int income;
  final int expense;
  final int budgetTotal;
  final int budgetSpent;
  final List<WeekDay> week;
  final List<CategoryProgress> categories;
  final List<TransactionRecord> recent;

  const PeriodSummary({
    required this.month,
    required this.balance,
    required this.income,
    required this.expense,
    required this.budgetTotal,
    required this.budgetSpent,
    required this.week,
    required this.categories,
    required this.recent,
  });
}

class MonthlyStat {
  final String month;
  final String label;
  final int income;
  final int expense;

  const MonthlyStat(this.month, this.label, this.income, this.expense);

  int get net => income - expense;
}
