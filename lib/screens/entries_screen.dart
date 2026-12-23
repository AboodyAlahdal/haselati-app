import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/entry_sheet.dart';
import '../widgets/shared_widgets.dart';

class EntriesScreen extends StatefulWidget {
  final AppController controller;

  const EntriesScreen({super.key, required this.controller});

  @override
  State<EntriesScreen> createState() => _EntriesScreenState();
}

class _EntriesScreenState extends State<EntriesScreen> {
  final _searchCtrl = TextEditingController();
  TransactionType? _typeFilter; // null = all
  String? _sourceFilterId; // appId or categoryId
  SortOption _sort = SortOption.newest;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<EntryRecord> _filteredEntries() {
    final query = _searchCtrl.text.trim().toLowerCase();
    final list = widget.controller.activeEntries.where((e) {
      if (_typeFilter != null && e.type != _typeFilter) return false;
      if (_sourceFilterId != null) {
        if (e.type == TransactionType.income && e.appId != _sourceFilterId) {
          return false;
        }
        if (e.type == TransactionType.expense &&
            e.categoryId != _sourceFilterId) {
          return false;
        }
      }
      if (query.isNotEmpty) {
        final name = e.type == TransactionType.income
            ? widget.controller.findApp(e.appId).name
            : widget.controller.findCategory(e.categoryId).name;
        final haystack = '$name ${e.notes}'.toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();

    switch (_sort) {
      case SortOption.newest:
        list.sort((a, b) => b.dateTime.compareTo(a.dateTime));
        break;
      case SortOption.oldest:
        list.sort((a, b) => a.dateTime.compareTo(b.dateTime));
        break;
      case SortOption.highest:
        list.sort((a, b) => b.amount.compareTo(a.amount));
        break;
      case SortOption.lowest:
        list.sort((a, b) => a.amount.compareTo(b.amount));
        break;
    }
    return list;
  }

  Future<void> _deleteWithUndo(EntryRecord record) async {
    await widget.controller.deleteEntry(record.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('تم حذف العملية'),
          action: SnackBarAction(
            label: 'تراجع',
            onPressed: () => widget.controller.undoDelete(),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final cur = c.settings.currency;
    final filtered = _filteredEntries();
    final sumIncome = c.totalIncomeOf(filtered);
    final sumExpense = c.totalExpenseOf(filtered);
    final sumNet = sumIncome - sumExpense;
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6);

    // Group by day only when sorting chronologically
    final groupByDay =
        _sort == SortOption.newest || _sort == SortOption.oldest;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'السجل والفرز',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          PopupMenuButton<SortOption>(
            tooltip: 'ترتيب',
            icon: const Icon(Icons.sort_rounded),
            initialValue: _sort,
            onSelected: (opt) => setState(() => _sort = opt),
            itemBuilder: (ctx) => SortOption.values
                .map((o) => PopupMenuItem(
                      value: o,
                      child: Text(AppFormatters.sortLabel(o)),
                    ))
                .toList(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Column(
              children: [
                PeriodFilterBar(controller: c),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'ابحث باسم التطبيق، الفئة، أو الملاحظة...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded, size: 19),
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
                const SizedBox(height: 10),
                // Type filter chips + source chip
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _typeChip('الكل (${c.activeEntries.length})', null,
                          AppColors.primary),
                      _typeChip('أرباح (+)', TransactionType.income,
                          AppColors.income),
                      _typeChip('مصاريف (-)', TransactionType.expense,
                          AppColors.expense),
                      const SizedBox(width: 4),
                      if (_typeFilter == TransactionType.income)
                        ...c.apps.map((app) => _sourceChip(
                              app.name,
                              app.id,
                              Color(app.colorValue),
                            )),
                      if (_typeFilter == TransactionType.expense)
                        ...c.categories.map((cat) => _sourceChip(
                              cat.name,
                              cat.id,
                              Color(cat.colorValue),
                            )),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                // Filtered subtotal strip
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _miniStat('دخل', sumIncome, AppColors.income, cur),
                      _miniStat('مصاريف', sumExpense, AppColors.expense, cur),
                      _miniStat(
                        'صافي (${filtered.length})',
                        sumNet,
                        sumNet >= 0 ? AppColors.primary : AppColors.expense,
                        cur,
                        showSign: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: EmptyStateCard(
                      icon: Icons.filter_list_off_rounded,
                      title: 'لا توجد نتائج مطابقة',
                      subtitle:
                          'جرّب تغيير الفلتر أو الفترة الزمنية، أو أضف عملية جديدة.',
                    ),
                  )
                : groupByDay
                    ? _buildGroupedList(filtered, cur, muted)
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                        itemCount: filtered.length,
                        itemBuilder: (ctx, i) {
                          final e = filtered[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: EntryTile(
                                entry: e,
                                controller: c,
                                onTap: () => showEntrySheet(
                                  context,
                                  controller: c,
                                  existing: e,
                                ),
                                onDelete: () => _deleteWithUndo(e),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupedList(
    List<EntryRecord> items,
    String cur,
    Color muted,
  ) {
    final Map<DateTime, List<EntryRecord>> groups = {};
    for (final e in items) {
      final day = AppFormatters.startOfDay(e.dateTime);
      groups.putIfAbsent(day, () => []).add(e);
    }
    final days = groups.keys.toList();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      itemCount: days.length,
      itemBuilder: (ctx, i) {
        final day = days[i];
        final list = groups[day]!;
        final dayInc = widget.controller.totalIncomeOf(list);
        final dayExp = widget.controller.totalExpenseOf(list);
        final dayNet = dayInc - dayExp;

        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppFormatters.relativeDay(day),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'صافي: ${AppFormatters.money(dayNet, cur, showSign: true)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: dayNet >= 0
                            ? AppColors.income
                            : AppColors.expense,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const Divider(indent: 68),
                  itemBuilder: (_, idx) {
                    final e = list[idx];
                    return EntryTile(
                      entry: e,
                      controller: widget.controller,
                      onTap: () => showEntrySheet(
                        context,
                        controller: widget.controller,
                        existing: e,
                      ),
                      onDelete: () => _deleteWithUndo(e),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _typeChip(String label, TransactionType? value, Color color) {
    final selected = _typeFilter == value;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6),
      child: FilterChip(
        selected: selected,
        label: Text(label),
        showCheckmark: false,
        selectedColor: color.withValues(alpha: 0.18),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? color : null,
        ),
        side: BorderSide(
          color: selected ? color : Colors.transparent,
        ),
        onSelected: (_) {
          setState(() {
            _typeFilter = value;
            _sourceFilterId = null;
          });
        },
      ),
    );
  }

  Widget _sourceChip(String label, String id, Color color) {
    final selected = _sourceFilterId == id;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6),
      child: ChoiceChip(
        selected: selected,
        label: Text(label),
        showCheckmark: false,
        selectedColor: color,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : null,
        ),
        onSelected: (v) {
          setState(() => _sourceFilterId = v ? id : null);
        },
      ),
    );
  }

  Widget _miniStat(
    String label,
    double amount,
    Color color,
    String cur, {
    bool showSign = false,
  }) {
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55);
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: muted)),
        const SizedBox(height: 2),
        Text(
          AppFormatters.money(amount, cur, showSign: showSign),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
