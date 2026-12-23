import 'dart:convert';

enum TransactionType { income, expense }

enum PeriodFilter { today, week, month, all, custom }

enum SortOption { newest, oldest, highest, lowest }

enum PaymentMethod { wallet, cash, tip }

class DeliveryApp {
  final String id;
  final String name;
  final int colorValue;
  final bool isCustom;

  const DeliveryApp({
    required this.id,
    required this.name,
    required this.colorValue,
    this.isCustom = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'colorValue': colorValue,
        'isCustom': isCustom,
      };

  factory DeliveryApp.fromJson(Map<String, dynamic> json) => DeliveryApp(
        id: json['id'] as String,
        name: json['name'] as String,
        colorValue: (json['colorValue'] as num).toInt(),
        isCustom: json['isCustom'] as bool? ?? false,
      );

  static const List<DeliveryApp> defaults = [
    DeliveryApp(id: 'jahez', name: 'جاهز', colorValue: 0xFFE63946),
    DeliveryApp(id: 'hungerstation', name: 'هنقرستيشن', colorValue: 0xFFEAB308),
    DeliveryApp(id: 'keeta', name: 'كيتا', colorValue: 0xFFF59E0B),
    DeliveryApp(id: 'toyou', name: 'تويو', colorValue: 0xFF7C3AED),
    DeliveryApp(id: 'mrsool', name: 'مرسول', colorValue: 0xFF0EA5E9),
    DeliveryApp(id: 'ninja', name: 'نينجا', colorValue: 0xFF10B981),
    DeliveryApp(id: 'chefz', name: 'ذا شفز', colorValue: 0xFFDB2777),
    DeliveryApp(id: 'careem', name: 'كريم', colorValue: 0xFF16A34A),
    DeliveryApp(id: 'private', name: 'توصيل خاص', colorValue: 0xFF64748B),
  ];
}

class ExpenseCategory {
  final String id;
  final String name;
  final int colorValue;
  final String iconKey;
  final bool isCustom;

  const ExpenseCategory({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.iconKey,
    this.isCustom = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'colorValue': colorValue,
        'iconKey': iconKey,
        'isCustom': isCustom,
      };

  factory ExpenseCategory.fromJson(Map<String, dynamic> json) =>
      ExpenseCategory(
        id: json['id'] as String,
        name: json['name'] as String,
        colorValue: (json['colorValue'] as num).toInt(),
        iconKey: json['iconKey'] as String? ?? 'other',
        isCustom: json['isCustom'] as bool? ?? false,
      );

  static const List<ExpenseCategory> defaults = [
    ExpenseCategory(
      id: 'fuel',
      name: 'بنزين ووقود',
      colorValue: 0xFFD97706,
      iconKey: 'fuel',
    ),
    ExpenseCategory(
      id: 'repair',
      name: 'تصليح وصيانة',
      colorValue: 0xFFDC2626,
      iconKey: 'repair',
    ),
    ExpenseCategory(
      id: 'oil',
      name: 'تغيير زيت وفلاتر',
      colorValue: 0xFF9333EA,
      iconKey: 'oil',
    ),
    ExpenseCategory(
      id: 'tires',
      name: 'إطارات وفرامل',
      colorValue: 0xFF475569,
      iconKey: 'tires',
    ),
    ExpenseCategory(
      id: 'wash',
      name: 'غسيل السيارة',
      colorValue: 0xFF0284C7,
      iconKey: 'wash',
    ),
    ExpenseCategory(
      id: 'internet',
      name: 'إنترنت واتصالات',
      colorValue: 0xFF0D9488,
      iconKey: 'internet',
    ),
    ExpenseCategory(
      id: 'food',
      name: 'أكل وشرب بالدوام',
      colorValue: 0xFFEA580C,
      iconKey: 'food',
    ),
    ExpenseCategory(
      id: 'parking',
      name: 'مواقف ومخالفات',
      colorValue: 0xFFBE123C,
      iconKey: 'parking',
    ),
    ExpenseCategory(
      id: 'rental',
      name: 'إيجار / قسط سيارة',
      colorValue: 0xFF4F46E5,
      iconKey: 'rental',
    ),
    ExpenseCategory(
      id: 'other',
      name: 'مصاريف أخرى',
      colorValue: 0xFF64748B,
      iconKey: 'other',
    ),
  ];
}

class EntryRecord {
  final String id;
  final TransactionType type;
  final double amount;
  final DateTime dateTime;
  final String? appId;
  final String? categoryId;
  final int? orderCount;
  final int? odometerKm;
  final PaymentMethod paymentMethod;
  final String notes;

  const EntryRecord({
    required this.id,
    required this.type,
    required this.amount,
    required this.dateTime,
    this.appId,
    this.categoryId,
    this.orderCount,
    this.odometerKm,
    this.paymentMethod = PaymentMethod.wallet,
    this.notes = '',
  });

  EntryRecord copyWith({
    String? id,
    TransactionType? type,
    double? amount,
    DateTime? dateTime,
    String? appId,
    String? categoryId,
    int? orderCount,
    int? odometerKm,
    PaymentMethod? paymentMethod,
    String? notes,
  }) {
    return EntryRecord(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      dateTime: dateTime ?? this.dateTime,
      appId: appId ?? this.appId,
      categoryId: categoryId ?? this.categoryId,
      orderCount: orderCount ?? this.orderCount,
      odometerKm: odometerKm ?? this.odometerKm,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'amount': amount,
        'dateTime': dateTime.toIso8601String(),
        'appId': appId,
        'categoryId': categoryId,
        'orderCount': orderCount,
        'odometerKm': odometerKm,
        'paymentMethod': paymentMethod.name,
        'notes': notes,
      };

  factory EntryRecord.fromJson(Map<String, dynamic> json) => EntryRecord(
        id: json['id'] as String,
        type: (json['type'] as String) == 'expense'
            ? TransactionType.expense
            : TransactionType.income,
        amount: (json['amount'] as num).toDouble(),
        dateTime: DateTime.tryParse(json['dateTime'] as String? ?? '') ??
            DateTime.now(),
        appId: json['appId'] as String?,
        categoryId: json['categoryId'] as String?,
        orderCount: (json['orderCount'] as num?)?.toInt(),
        odometerKm: (json['odometerKm'] as num?)?.toInt(),
        paymentMethod: PaymentMethod.values.firstWhere(
          (e) => e.name == (json['paymentMethod'] as String? ?? 'wallet'),
          orElse: () => PaymentMethod.wallet,
        ),
        notes: json['notes'] as String? ?? '',
      );
}

enum AppThemePreference { system, light, dark }

class AppSettings {
  final String currency;
  final double dailyGoal;
  final AppThemePreference themePreference;
  final bool isDemoData;

  const AppSettings({
    this.currency = 'ر.س',
    this.dailyGoal = 250.0,
    this.themePreference = AppThemePreference.system,
    this.isDemoData = false,
  });

  AppSettings copyWith({
    String? currency,
    double? dailyGoal,
    AppThemePreference? themePreference,
    bool? isDemoData,
  }) =>
      AppSettings(
        currency: currency ?? this.currency,
        dailyGoal: dailyGoal ?? this.dailyGoal,
        themePreference: themePreference ?? this.themePreference,
        isDemoData: isDemoData ?? this.isDemoData,
      );

  Map<String, dynamic> toJson() => {
        'currency': currency,
        'dailyGoal': dailyGoal,
        'themePreference': themePreference.name,
        'isDemoData': isDemoData,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        currency: json['currency'] as String? ?? 'ر.س',
        dailyGoal: (json['dailyGoal'] as num?)?.toDouble() ?? 250.0,
        themePreference: AppThemePreference.values.firstWhere(
          (e) => e.name == (json['themePreference'] as String? ?? 'system'),
          orElse: () => AppThemePreference.system,
        ),
        isDemoData: json['isDemoData'] as bool? ?? false,
      );

  static const List<String> supportedCurrencies = [
    'ر.س',
    'د.إ',
    'د.ك',
    'ر.ق',
    'د.ب',
    'ر.ع',
    'ج.م',
    'د.أ',
    '\$',
  ];
}

class PersistedPayload {
  final List<EntryRecord> entries;
  final List<DeliveryApp> apps;
  final List<ExpenseCategory> categories;
  final AppSettings settings;

  const PersistedPayload({
    required this.entries,
    required this.apps,
    required this.categories,
    required this.settings,
  });

  String encode() => jsonEncode({
        'version': 1,
        'entries': entries.map((e) => e.toJson()).toList(),
        'apps': apps.map((a) => a.toJson()).toList(),
        'categories': categories.map((c) => c.toJson()).toList(),
        'settings': settings.toJson(),
      });

  factory PersistedPayload.decode(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final entriesList = (map['entries'] as List<dynamic>? ?? [])
        .map((e) => EntryRecord.fromJson(e as Map<String, dynamic>))
        .toList();
    final appsList = (map['apps'] as List<dynamic>? ?? [])
        .map((a) => DeliveryApp.fromJson(a as Map<String, dynamic>))
        .toList();
    final catsList = (map['categories'] as List<dynamic>? ?? [])
        .map((c) => ExpenseCategory.fromJson(c as Map<String, dynamic>))
        .toList();
    final settingsMap = map['settings'] as Map<String, dynamic>?;

    return PersistedPayload(
      entries: entriesList,
      apps: appsList.isNotEmpty ? appsList : List.of(DeliveryApp.defaults),
      categories:
          catsList.isNotEmpty ? catsList : List.of(ExpenseCategory.defaults),
      settings: settingsMap != null
          ? AppSettings.fromJson(settingsMap)
          : const AppSettings(),
    );
  }
}

class BreakdownItem {
  final String id;
  final String name;
  final int colorValue;
  final String? iconKey;
  final double amount;
  final int count;
  final int orderCount;
  final double shareOfGroup; // 0..1

  const BreakdownItem({
    required this.id,
    required this.name,
    required this.colorValue,
    this.iconKey,
    required this.amount,
    required this.count,
    this.orderCount = 0,
    required this.shareOfGroup,
  });
}

class DailyBucket {
  final DateTime date;
  final double income;
  final double expense;

  const DailyBucket({
    required this.date,
    required this.income,
    required this.expense,
  });

  double get net => income - expense;
}
