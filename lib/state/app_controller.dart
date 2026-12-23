import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../services/storage_service.dart';
import '../utils/formatters.dart';

class AppController extends ChangeNotifier {
  final StorageService storage;

  AppController({StorageService? storage})
      : storage = storage ?? StorageService();

  bool _loaded = false;
  bool get isLoaded => _loaded;

  List<EntryRecord> _entries = [];
  List<DeliveryApp> _apps = List.of(DeliveryApp.defaults);
  List<ExpenseCategory> _categories = List.of(ExpenseCategory.defaults);
  AppSettings _settings = const AppSettings();

  PeriodFilter _period = PeriodFilter.month;
  DateTimeRange? _customRange;

  // Undo cache
  EntryRecord? _lastDeleted;
  int? _lastDeletedIndex;

  List<EntryRecord> get allEntries => List.unmodifiable(_entries);
  List<DeliveryApp> get apps => List.unmodifiable(_apps);
  List<ExpenseCategory> get categories => List.unmodifiable(_categories);
  AppSettings get settings => _settings;
  PeriodFilter get period => _period;
  DateTimeRange? get customRange => _customRange;

  ThemeMode get themeMode {
    switch (_settings.themePreference) {
      case AppThemePreference.light:
        return ThemeMode.light;
      case AppThemePreference.dark:
        return ThemeMode.dark;
      case AppThemePreference.system:
        return ThemeMode.system;
    }
  }

  Future<void> init() async {
    final raw = await storage.readRawData();
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final payload = PersistedPayload.decode(raw);
        _entries = payload.entries;
        _apps = payload.apps;
        _categories = payload.categories;
        _settings = payload.settings;
        _sortEntriesInternal();
      } catch (_) {
        _seedDemoData(persist: false);
      }
    } else {
      // Load friendly sample data on first run so charts and totals are immediately clear.
      _seedDemoData(persist: true);
    }
    _loaded = true;
    notifyListeners();
  }

  void _sortEntriesInternal() {
    _entries.sort((a, b) => b.dateTime.compareTo(a.dateTime));
  }

  Future<void> _persist() async {
    final payload = PersistedPayload(
      entries: _entries,
      apps: _apps,
      categories: _categories,
      settings: _settings,
    );
    await storage.writeRawData(payload.encode());
  }

  // ---- Period Filtering ----

  void setPeriod(PeriodFilter filter, {DateTimeRange? range}) {
    _period = filter;
    if (filter == PeriodFilter.custom && range != null) {
      _customRange = range;
    }
    notifyListeners();
  }

  List<EntryRecord> entriesForPeriod(PeriodFilter filter,
      {DateTimeRange? customRange}) {
    final now = DateTime.now();
    final todayStart = AppFormatters.startOfDay(now);
    final todayEnd = AppFormatters.endOfDay(now);

    return _entries.where((e) {
      switch (filter) {
        case PeriodFilter.today:
          return !e.dateTime.isBefore(todayStart) &&
              !e.dateTime.isAfter(todayEnd);
        case PeriodFilter.week:
          final weekStart = todayStart.subtract(const Duration(days: 6));
          return !e.dateTime.isBefore(weekStart) && !e.dateTime.isAfter(todayEnd);
        case PeriodFilter.month:
          final monthStart = DateTime(now.year, now.month, 1);
          return !e.dateTime.isBefore(monthStart) &&
              !e.dateTime.isAfter(todayEnd);
        case PeriodFilter.custom:
          final r = customRange ?? _customRange;
          if (r == null) return true;
          final s = AppFormatters.startOfDay(r.start);
          final end = AppFormatters.endOfDay(r.end);
          return !e.dateTime.isBefore(s) && !e.dateTime.isAfter(end);
        case PeriodFilter.all:
          return true;
      }
    }).toList();
  }

  List<EntryRecord> get activeEntries =>
      entriesForPeriod(_period, customRange: _customRange);

  double totalIncomeOf(List<EntryRecord> list) => list
      .where((e) => e.type == TransactionType.income)
      .fold(0.0, (sum, e) => sum + e.amount);

  double totalExpenseOf(List<EntryRecord> list) => list
      .where((e) => e.type == TransactionType.expense)
      .fold(0.0, (sum, e) => sum + e.amount);

  double netProfitOf(List<EntryRecord> list) =>
      totalIncomeOf(list) - totalExpenseOf(list);

  int totalOrdersOf(List<EntryRecord> list) => list
      .where((e) => e.type == TransactionType.income)
      .fold(0, (sum, e) => sum + (e.orderCount ?? 0));

  double get todayNetProfit =>
      netProfitOf(entriesForPeriod(PeriodFilter.today));

  double get todayIncome => totalIncomeOf(entriesForPeriod(PeriodFilter.today));

  double get todayExpense =>
      totalExpenseOf(entriesForPeriod(PeriodFilter.today));

  double fuelTotalOf(List<EntryRecord> list) => list
      .where(
          (e) => e.type == TransactionType.expense && e.categoryId == 'fuel')
      .fold(0.0, (sum, e) => sum + e.amount);

  double maintenanceTotalOf(List<EntryRecord> list) => list
      .where((e) =>
          e.type == TransactionType.expense &&
          (e.categoryId == 'repair' ||
              e.categoryId == 'oil' ||
              e.categoryId == 'tires'))
      .fold(0.0, (sum, e) => sum + e.amount);

  // ---- Breakdowns ----

  DeliveryApp findApp(String? id) {
    return _apps.firstWhere(
      (a) => a.id == id,
      orElse: () => const DeliveryApp(
        id: 'private',
        name: 'توصيل خاص',
        colorValue: 0xFF64748B,
      ),
    );
  }

  ExpenseCategory findCategory(String? id) {
    return _categories.firstWhere(
      (c) => c.id == id,
      orElse: () => const ExpenseCategory(
        id: 'other',
        name: 'مصاريف أخرى',
        colorValue: 0xFF64748B,
        iconKey: 'other',
      ),
    );
  }

  List<BreakdownItem> incomeBreakdownByApp(List<EntryRecord> list) {
    final incomeEntries =
        list.where((e) => e.type == TransactionType.income).toList();
    final total = totalIncomeOf(incomeEntries);
    if (total <= 0) return [];

    final Map<String, List<EntryRecord>> grouped = {};
    for (final e in incomeEntries) {
      final key = e.appId ?? 'private';
      grouped.putIfAbsent(key, () => []).add(e);
    }

    final items = grouped.entries.map((entry) {
      final app = findApp(entry.key);
      final sum = entry.value.fold(0.0, (s, r) => s + r.amount);
      final orders = entry.value.fold(0, (s, r) => s + (r.orderCount ?? 0));
      return BreakdownItem(
        id: app.id,
        name: app.name,
        colorValue: app.colorValue,
        amount: sum,
        count: entry.value.length,
        orderCount: orders,
        shareOfGroup: sum / total,
      );
    }).toList();

    items.sort((a, b) => b.amount.compareTo(a.amount));
    return items;
  }

  List<BreakdownItem> expenseBreakdownByCategory(List<EntryRecord> list) {
    final expEntries =
        list.where((e) => e.type == TransactionType.expense).toList();
    final total = totalExpenseOf(expEntries);
    if (total <= 0) return [];

    final Map<String, List<EntryRecord>> grouped = {};
    for (final e in expEntries) {
      final key = e.categoryId ?? 'other';
      grouped.putIfAbsent(key, () => []).add(e);
    }

    final items = grouped.entries.map((entry) {
      final cat = findCategory(entry.key);
      final sum = entry.value.fold(0.0, (s, r) => s + r.amount);
      return BreakdownItem(
        id: cat.id,
        name: cat.name,
        colorValue: cat.colorValue,
        iconKey: cat.iconKey,
        amount: sum,
        count: entry.value.length,
        shareOfGroup: sum / total,
      );
    }).toList();

    items.sort((a, b) => b.amount.compareTo(a.amount));
    return items;
  }

  List<DailyBucket> last7DaysSeries() {
    final now = DateTime.now();
    final today = AppFormatters.startOfDay(now);
    final List<DailyBucket> result = [];
    for (int i = 6; i >= 0; i--) {
      final day = today.subtract(Duration(days: i));
      final dayEnd = AppFormatters.endOfDay(day);
      final dayEntries = _entries
          .where((e) => !e.dateTime.isBefore(day) && !e.dateTime.isAfter(dayEnd))
          .toList();
      result.add(DailyBucket(
        date: day,
        income: totalIncomeOf(dayEntries),
        expense: totalExpenseOf(dayEntries),
      ));
    }
    return result;
  }

  // ---- CRUD Operations ----

  Future<void> addEntry(EntryRecord record) async {
    _entries.add(record);
    _sortEntriesInternal();
    notifyListeners();
    await _persist();
  }

  Future<void> updateEntry(EntryRecord updated) async {
    final idx = _entries.indexWhere((e) => e.id == updated.id);
    if (idx != -1) {
      _entries[idx] = updated;
      _sortEntriesInternal();
      notifyListeners();
      await _persist();
    }
  }

  Future<void> deleteEntry(String id) async {
    final idx = _entries.indexWhere((e) => e.id == id);
    if (idx != -1) {
      _lastDeleted = _entries[idx];
      _lastDeletedIndex = idx;
      _entries.removeAt(idx);
      notifyListeners();
      await _persist();
    }
  }

  Future<void> undoDelete() async {
    if (_lastDeleted != null) {
      final targetIndex = (_lastDeletedIndex ?? 0).clamp(0, _entries.length);
      _entries.insert(targetIndex, _lastDeleted!);
      _lastDeleted = null;
      _lastDeletedIndex = null;
      _sortEntriesInternal();
      notifyListeners();
      await _persist();
    }
  }

  String generateId() {
    final rand = Random().nextInt(999999).toString().padLeft(6, '0');
    return '${DateTime.now().microsecondsSinceEpoch}_$rand';
  }

  // ---- Custom Apps & Categories ----

  Future<void> addCustomApp(String name, int colorValue) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    _apps.add(DeliveryApp(
      id: 'app_${generateId()}',
      name: clean,
      colorValue: colorValue,
      isCustom: true,
    ));
    notifyListeners();
    await _persist();
  }

  Future<void> removeCustomApp(String id) async {
    _apps.removeWhere((a) => a.id == id && a.isCustom);
    notifyListeners();
    await _persist();
  }

  Future<void> addCustomCategory(
    String name,
    int colorValue,
    String iconKey,
  ) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    _categories.add(ExpenseCategory(
      id: 'cat_${generateId()}',
      name: clean,
      colorValue: colorValue,
      iconKey: iconKey,
      isCustom: true,
    ));
    notifyListeners();
    await _persist();
  }

  Future<void> removeCustomCategory(String id) async {
    _categories.removeWhere((c) => c.id == id && c.isCustom);
    notifyListeners();
    await _persist();
  }

  // ---- Settings ----

  Future<void> updateCurrency(String currency) async {
    _settings = _settings.copyWith(currency: currency);
    notifyListeners();
    await _persist();
  }

  Future<void> updateDailyGoal(double goal) async {
    _settings = _settings.copyWith(dailyGoal: goal.clamp(1, 100000));
    notifyListeners();
    await _persist();
  }

  Future<void> updateTheme(AppThemePreference pref) async {
    _settings = _settings.copyWith(themePreference: pref);
    notifyListeners();
    await _persist();
  }

  Future<void> clearAllEntries() async {
    _entries.clear();
    _settings = _settings.copyWith(isDemoData: false);
    notifyListeners();
    await _persist();
  }

  Future<void> loadDemoData() async {
    _seedDemoData(persist: true);
    notifyListeners();
  }

  void _seedDemoData({required bool persist}) {
    final now = DateTime.now();
    DateTime at(int daysAgo, int hour, int minute) {
      final d = now.subtract(Duration(days: daysAgo));
      return DateTime(d.year, d.month, d.day, hour, minute);
    }

    _apps = List.of(DeliveryApp.defaults);
    _categories = List.of(ExpenseCategory.defaults);
    _entries = [
      EntryRecord(
        id: 'demo_1',
        type: TransactionType.income,
        amount: 165,
        dateTime: at(0, 13, 30),
        appId: 'jahez',
        orderCount: 9,
        paymentMethod: PaymentMethod.wallet,
        notes: 'ذروة الغداء - شمال الرياض',
      ),
      EntryRecord(
        id: 'demo_2',
        type: TransactionType.income,
        amount: 112,
        dateTime: at(0, 11, 15),
        appId: 'hungerstation',
        orderCount: 6,
        paymentMethod: PaymentMethod.wallet,
        notes: 'طلبات الصباح',
      ),
      EntryRecord(
        id: 'demo_3',
        type: TransactionType.expense,
        amount: 55,
        dateTime: at(0, 9, 40),
        categoryId: 'fuel',
        odometerKm: 84520,
        notes: 'تعبئة بنزين 91 فل',
      ),
      EntryRecord(
        id: 'demo_4',
        type: TransactionType.expense,
        amount: 22,
        dateTime: at(0, 14, 10),
        categoryId: 'food',
        notes: 'وجبة غداء ومويه',
      ),
      EntryRecord(
        id: 'demo_5',
        type: TransactionType.income,
        amount: 210,
        dateTime: at(1, 21, 50),
        appId: 'keeta',
        orderCount: 12,
        paymentMethod: PaymentMethod.wallet,
        notes: 'مكافأة الذروة المسائية',
      ),
      EntryRecord(
        id: 'demo_6',
        type: TransactionType.income,
        amount: 95,
        dateTime: at(1, 16, 20),
        appId: 'toyou',
        orderCount: 5,
        paymentMethod: PaymentMethod.cash,
        notes: 'تحصيل كاش',
      ),
      EntryRecord(
        id: 'demo_7',
        type: TransactionType.expense,
        amount: 35,
        dateTime: at(1, 12, 0),
        categoryId: 'wash',
        notes: 'غسيل خارجي وداخلي',
      ),
      EntryRecord(
        id: 'demo_8',
        type: TransactionType.income,
        amount: 245,
        dateTime: at(2, 22, 10),
        appId: 'jahez',
        orderCount: 14,
        paymentMethod: PaymentMethod.wallet,
        notes: 'يوم مزدحم ممتاز',
      ),
      EntryRecord(
        id: 'demo_9',
        type: TransactionType.expense,
        amount: 140,
        dateTime: at(2, 15, 30),
        categoryId: 'oil',
        odometerKm: 84200,
        notes: 'تغيير زيت 5W30 + فلتر',
      ),
      EntryRecord(
        id: 'demo_10',
        type: TransactionType.income,
        amount: 180,
        dateTime: at(3, 20, 45),
        appId: 'mrsool',
        orderCount: 7,
        paymentMethod: PaymentMethod.cash,
        notes: 'توصيلات طرود سريعة',
      ),
      EntryRecord(
        id: 'demo_11',
        type: TransactionType.expense,
        amount: 60,
        dateTime: at(3, 10, 5),
        categoryId: 'fuel',
        odometerKm: 84010,
        notes: 'بنزين 91',
      ),
      EntryRecord(
        id: 'demo_12',
        type: TransactionType.income,
        amount: 155,
        dateTime: at(4, 19, 15),
        appId: 'ninja',
        orderCount: 10,
        paymentMethod: PaymentMethod.wallet,
        notes: 'طلبات مقاضي',
      ),
      EntryRecord(
        id: 'demo_13',
        type: TransactionType.expense,
        amount: 195,
        dateTime: at(4, 11, 20),
        categoryId: 'repair',
        odometerKm: 83890,
        notes: 'تصليح رمان كفر أمامي + ميزان',
      ),
      EntryRecord(
        id: 'demo_14',
        type: TransactionType.income,
        amount: 230,
        dateTime: at(5, 22, 30),
        appId: 'hungerstation',
        orderCount: 13,
        paymentMethod: PaymentMethod.wallet,
        notes: 'جمعة - طلبات عالية',
      ),
      EntryRecord(
        id: 'demo_15',
        type: TransactionType.income,
        amount: 45,
        dateTime: at(5, 19, 0),
        appId: 'chefz',
        orderCount: 2,
        paymentMethod: PaymentMethod.tip,
        notes: 'إكرامية عميل ممتازة',
      ),
      EntryRecord(
        id: 'demo_16',
        type: TransactionType.expense,
        amount: 58,
        dateTime: at(5, 8, 45),
        categoryId: 'fuel',
        odometerKm: 83700,
        notes: 'تعبئة بنزين',
      ),
      EntryRecord(
        id: 'demo_17',
        type: TransactionType.expense,
        amount: 85,
        dateTime: at(6, 17, 10),
        categoryId: 'internet',
        notes: 'تجديد باقة الإنترنت الشهرية',
      ),
      EntryRecord(
        id: 'demo_18',
        type: TransactionType.income,
        amount: 190,
        dateTime: at(6, 21, 0),
        appId: 'jahez',
        orderCount: 11,
        paymentMethod: PaymentMethod.wallet,
        notes: 'عمل مسائي',
      ),
    ];
    _settings = _settings.copyWith(isDemoData: true);
    _sortEntriesInternal();
    if (persist) {
      _persist();
    }
  }

  // ---- Export & Backup ----

  String buildSummaryText(List<EntryRecord> list, String periodTitle) {
    final inc = totalIncomeOf(list);
    final exp = totalExpenseOf(list);
    final net = inc - exp;
    final orders = totalOrdersOf(list);
    final cur = _settings.currency;
    final appItems = incomeBreakdownByApp(list);
    final catItems = expenseBreakdownByCategory(list);

    final buf = StringBuffer();
    buf.writeln('📊 تقرير أرباحي ومصاريفي — حصيلتي');
    buf.writeln('الفترة: $periodTitle');
    buf.writeln('━━━━━━━━━━━━━━');
    buf.writeln('💰 إجمالي الدخل: ${AppFormatters.money(inc, cur)}');
    buf.writeln('🔻 إجمالي الخسائر والمصاريف: ${AppFormatters.money(exp, cur)}');
    buf.writeln('✅ صافي الربح: ${AppFormatters.money(net, cur, showSign: true)}');
    if (orders > 0) {
      buf.writeln(
          '📦 عدد الطلبات: $orders (متوسط صافي للطلب: ${AppFormatters.money(net / orders, cur)})');
    }

    if (appItems.isNotEmpty) {
      buf.writeln('\n🏆 فرز الأرباح حسب التطبيق:');
      for (final item in appItems) {
        final pct = (item.shareOfGroup * 100).round();
        buf.writeln('• ${item.name}: ${AppFormatters.money(item.amount, cur)} ($pct%)');
      }
    }

    if (catItems.isNotEmpty) {
      buf.writeln('\n🧾 فرز المصاريف حسب الفئة:');
      for (final item in catItems) {
        final pct = (item.shareOfGroup * 100).round();
        buf.writeln('• ${item.name}: ${AppFormatters.money(item.amount, cur)} ($pct%)');
      }
    }
    return buf.toString().trim();
  }

  String buildCsv(List<EntryRecord> list) {
    final buf = StringBuffer();
    // UTF-8 BOM so Microsoft Excel / Sheets open Arabic cleanly
    buf.write('\uFEFF');
    buf.writeln('التاريخ,الوقت,النوع,التطبيق/الفئة,المبلغ,العملة,عدد الطلبات,طريقة الدفع,عداد كم,ملاحظات');
    for (final e in list) {
      final typeLabel = e.type == TransactionType.income ? 'دخل' : 'مصروف';
      final source = e.type == TransactionType.income
          ? findApp(e.appId).name
          : findCategory(e.categoryId).name;
      final pay = e.type == TransactionType.income
          ? AppFormatters.paymentLabel(e.paymentMethod)
          : '';
      String esc(String s) => '"${s.replaceAll('"', '""')}"';
      buf.writeln([
        AppFormatters.fullDate(e.dateTime),
        AppFormatters.timeOfDay(e.dateTime),
        typeLabel,
        esc(source),
        e.amount.toStringAsFixed(2),
        _settings.currency,
        e.orderCount?.toString() ?? '',
        esc(pay),
        e.odometerKm?.toString() ?? '',
        esc(e.notes),
      ].join(','));
    }
    return buf.toString();
  }

  String exportJsonBackup() {
    final payload = PersistedPayload(
      entries: _entries,
      apps: _apps,
      categories: _categories,
      settings: _settings.copyWith(isDemoData: false),
    );
    return payload.encode();
  }

  Future<String?> importJsonBackup(String rawJson) async {
    try {
      final payload = PersistedPayload.decode(rawJson);
      _entries = payload.entries;
      _apps = payload.apps;
      _categories = payload.categories;
      _settings = payload.settings;
      _sortEntriesInternal();
      notifyListeners();
      await _persist();
      return null;
    } catch (e) {
      return 'صيغة النسخة الاحتياطية غير صحيحة';
    }
  }
}
