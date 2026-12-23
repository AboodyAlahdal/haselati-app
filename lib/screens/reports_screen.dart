import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/charts.dart';
import '../widgets/shared_widgets.dart';

class ReportsScreen extends StatelessWidget {
  final AppController controller;

  const ReportsScreen({super.key, required this.controller});

  Future<void> _shareSummary(BuildContext context) async {
    final text = controller.buildSummaryText(
      controller.activeEntries,
      AppFormatters.periodLabel(controller.period),
    );
    await controller.storage.shareText(text, subject: 'تقرير حصيلتي');
  }

  Future<void> _copySummary(BuildContext context) async {
    final text = controller.buildSummaryText(
      controller.activeEntries,
      AppFormatters.periodLabel(controller.period),
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ ملخص التقرير جاهزاً للمشاركة')),
    );
  }

  Future<void> _exportCsv(BuildContext context) async {
    final csv = controller.buildCsv(controller.activeEntries);
    final stamp =
        '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}';
    final path = await controller.storage.saveExportFile(
      fileName: 'haselati_report_$stamp.csv',
      content: csv,
      mimeType: 'text/csv',
    );
    if (!context.mounted) return;
    if (path != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حفظ الملف بنجاح في: $path')),
      );
    } else {
      await controller.storage.shareText(csv, subject: 'haselati_report.csv');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تمت مشاركة بيانات التقرير')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final entries = c.activeEntries;
    final cur = c.settings.currency;
    final income = c.totalIncomeOf(entries);
    final expense = c.totalExpenseOf(entries);
    final net = income - expense;
    final orders = c.totalOrdersOf(entries);
    final fuelTotal = c.fuelTotalOf(entries);
    final maintTotal = c.maintenanceTotalOf(entries);
    final expPctOfInc = income > 0 ? (expense / income * 100) : 0.0;
    final appItems = c.incomeBreakdownByApp(entries);
    final catItems = c.expenseBreakdownByCategory(entries);
    final weekBuckets = c.last7DaysSeries();
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'التقارير والفرز',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'مشاركة الملخص',
            onPressed: () => _shareSummary(context),
            icon: const Icon(Icons.share_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        children: [
          PeriodFilterBar(controller: c),
          const SizedBox(height: 14),

          // Summary KPI Grid (2x2)
          Row(
            children: [
              Expanded(
                child: _statBox(
                  context,
                  'صافي الربح',
                  AppFormatters.money(net, cur, showSign: true),
                  net >= 0 ? AppColors.income : AppColors.expense,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _statBox(
                  context,
                  'نسبة المصاريف للدخل',
                  income > 0 ? '${expPctOfInc.round()}%' : '0%',
                  expPctOfInc > 45 ? AppColors.expense : AppColors.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _statBox(
                  context,
                  'إجمالي البنزين',
                  AppFormatters.money(fuelTotal, cur),
                  AppColors.warning,
                  icon: Icons.local_gas_station_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _statBox(
                  context,
                  'صيانة وتصليح وزيت',
                  AppFormatters.money(maintTotal, cur),
                  AppColors.expense,
                  icon: Icons.build_rounded,
                ),
              ),
            ],
          ),
          if (orders > 0) ...[
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _metricCol('إجمالي الطلبات', '$orders', AppColors.primary,
                        muted),
                    _metricCol(
                      'متوسط دخل الطلب',
                      AppFormatters.money(income / orders, cur),
                      AppColors.income,
                      muted,
                    ),
                    _metricCol(
                      'متوسط صافي الطلب',
                      AppFormatters.money(net / orders, cur),
                      net >= 0 ? AppColors.primary : AppColors.expense,
                      muted,
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Export & Share Action Strip
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _shareSummary(context),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('مشاركة ملخص'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _exportCsv(context),
                  icon: const Icon(Icons.file_download_outlined, size: 18),
                  label: const Text('تصدير Excel'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'نسخ التقرير',
                onPressed: () => _copySummary(context),
                icon: const Icon(Icons.copy_rounded, size: 19),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 7-day Grouped Bar Chart
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'أداء آخر 7 أيام (الدخل مقابل المصاريف)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'الرقم أعلى الأعمدة يوضح صافي اليوم',
                    style: TextStyle(fontSize: 11.5, color: muted),
                  ),
                  const SizedBox(height: 12),
                  WeeklyBarChart(buckets: weekBuckets, currency: cur),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Income Sorting by App
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'فرز الأرباح حسب التطبيق',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        AppFormatters.money(income, cur),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.income,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (appItems.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text(
                          'لا توجد أرباح مسجلة في هذه الفترة',
                          style: TextStyle(fontSize: 13, color: muted),
                        ),
                      ),
                    )
                  else
                    ...appItems.map((item) => BreakdownBarRow(
                          item: item,
                          currency: cur,
                          isExpense: false,
                        )),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Expense Sorting by Category
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'فرز الخسائر والمصاريف حسب الفئة',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        AppFormatters.money(expense, cur),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.expense,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (catItems.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text(
                          'لا توجد مصاريف مسجلة في هذه الفترة',
                          style: TextStyle(fontSize: 13, color: muted),
                        ),
                      ),
                    )
                  else
                    ...catItems.map((item) => BreakdownBarRow(
                          item: item,
                          currency: cur,
                          isExpense: true,
                          incomeTotal: income,
                        )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBox(
    BuildContext context,
    String title,
    String value,
    Color color, {
    IconData? icon,
  }) {
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.58);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: color),
                  const SizedBox(width: 5),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: muted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricCol(String label, String val, Color color, Color muted) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: muted)),
        const SizedBox(height: 3),
        Text(
          val,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
