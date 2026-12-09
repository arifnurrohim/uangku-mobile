class CategoryRecord {
  final String localId;
  final int? serverId;
  final String name;
  final String icon;
  final String color;
  final int sortOrder;
  final bool deleted;

  const CategoryRecord({
    required this.localId,
    this.serverId,
    required this.name,
    required this.icon,
    required this.color,
    this.sortOrder = 0,
    this.deleted = false,
  });

  factory CategoryRecord.fromMap(Map<String, dynamic> map) => CategoryRecord(
        localId: map['local_id'] as String,
        serverId: map['server_id'] as int?,
        name: map['name'] as String,
        icon: (map['icon'] as String?) ?? 'category',
        color: (map['color'] as String?) ?? 'primary',
        sortOrder: (map['sort_order'] as int?) ?? 0,
        deleted: (map['deleted'] as int? ?? 0) == 1,
      );

  CategoryRecord copyWith({
    String? name,
    String? icon,
    String? color,
    int? sortOrder,
    int? serverId,
    bool? deleted,
  }) =>
      CategoryRecord(
        localId: localId,
        serverId: serverId ?? this.serverId,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        color: color ?? this.color,
        sortOrder: sortOrder ?? this.sortOrder,
        deleted: deleted ?? this.deleted,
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
      );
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
