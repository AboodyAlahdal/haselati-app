import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/charts.dart';
import '../widgets/entry_sheet.dart';
import '../widgets/shared_widgets.dart';

class DashboardScreen extends StatelessWidget {
  final AppController controller;
  final VoidCallback onOpenEntries;
  final VoidCallback onOpenReports;

  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onOpenEntries,
    required this.onOpenReports,
  });

  @override
  Widget build(BuildContext context) {
    final entries = controller.activeEntries;
    final income = controller.totalIncomeOf(entries);
    final expense = controller.totalExpenseOf(entries);
    final net = income - expense;
    final orders = controller.totalOrdersOf(entries);
    final cur = controller.settings.currency;
    final marginPct = income > 0 ? (net / income * 100) : 0.0;
    final goal = controller.settings.dailyGoal;
    final todayNet = controller.todayNetProfit;
    final goalRatio = goal > 0 ? (todayNet / goal).clamp(0.0, 1.0) : 0.0;

    final topAppList = controller.incomeBreakdownByApp(entries);
    final topExpList = controller.expenseBreakdownByCategory(entries);
    final recent = entries.take(5).toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
              sliver: SliverList.list(
                children: [
                  // Branded Top Row
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF10B981), Color(0xFF0A6D49)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.white,
                          size: 23,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'حصيلتي',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                height: 1.1,
                              ),
                            ),
                            Text(
                              'حساب أرباح ومصاريف التوصيل',
                              style: TextStyle(fontSize: 12, color: muted),
                            ),
                          ],
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'تغيير المظهر',
                        onPressed: () {
                          final next = isDark
                              ? AppThemePreference.light
                              : AppThemePreference.dark;
                          controller.updateTheme(next);
                        },
                        icon: Icon(
                          isDark
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          size: 20,
                        ),
                      ),
                    ],
                  ),

                  // Demo Data Notice Banner
                  if (controller.settings.isDemoData) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.warning,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'أنت تتصفح بيانات تجريبية جاهزة.',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _confirmClearDemo(context),
                            style: TextButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'ابدأ من الصفر',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.warning,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),
                  PeriodFilterBar(controller: controller),
                  const SizedBox(height: 14),

                  // Hero Net Profit Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: net >= 0
                            ? const [Color(0xFF0E8A5F), Color(0xFF06563A)]
                            : const [Color(0xFFB91C1C), Color(0xFF7F1D1D)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: (net >= 0
                                  ? AppColors.primary
                                  : AppColors.expense)
                              .withValues(alpha: 0.22),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'صافي الربح (${AppFormatters.periodLabel(controller.period)})',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                income > 0
                                    ? 'الهامش ${marginPct.round()}%'
                                    : 'لا يوجد دخل',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppFormatters.money(net, cur, showSign: true),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (orders > 0) ...[
                          const SizedBox(height: 6),
                          Text(
                            'عدد الطلبات: $orders  •  صافي لكل طلب: ${AppFormatters.money(net / orders, cur)}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        // Daily Goal Progress
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'هدف صافي اليوم: ${AppFormatters.money(goal, cur)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${(goalRatio * 100).round()}% (${AppFormatters.money(todayNet, cur)})',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: goalRatio,
                            minHeight: 7,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.22),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Income & Expense Summary KPI Pair
                  Row(
                    children: [
                      Expanded(
                        child: _summaryKpiCard(
                          context,
                          label: 'إجمالي الدخل',
                          value: AppFormatters.money(income, cur),
                          icon: Icons.arrow_downward_rounded,
                          color: AppColors.income,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _summaryKpiCard(
                          context,
                          label: 'إجمالي الخسائر',
                          value: AppFormatters.money(expense, cur),
                          icon: Icons.arrow_upward_rounded,
                          color: AppColors.expense,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Fast One-Tap Actions
                  Row(
                    children: [
                      Expanded(
                        child: _quickActionTile(
                          context,
                          label: 'تسجيل دخل',
                          icon: Icons.add_circle_rounded,
                          color: AppColors.income,
                          onTap: () => showEntrySheet(
                            context,
                            controller: controller,
                            initialType: TransactionType.income,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _quickActionTile(
                          context,
                          label: 'تعبئة بنزين',
                          icon: Icons.local_gas_station_rounded,
                          color: AppColors.warning,
                          onTap: () => showEntrySheet(
                            context,
                            controller: controller,
                            initialType: TransactionType.expense,
                            initialCategoryId: 'fuel',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _quickActionTile(
                          context,
                          label: 'صيانة / مصروف',
                          icon: Icons.build_rounded,
                          color: AppColors.expense,
                          onTap: () => showEntrySheet(
                            context,
                            controller: controller,
                            initialType: TransactionType.expense,
                            initialCategoryId: 'repair',
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Donut Split + Highlights Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          IncomeExpenseRing(
                            income: income,
                            expense: expense,
                            size: 106,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _highlightItem(
                                  context,
                                  title: 'أعلى تطبيق دخلاً',
                                  value: topAppList.isNotEmpty
                                      ? '${topAppList.first.name} (${AppFormatters.money(topAppList.first.amount, cur)})'
                                      : 'لا يوجد بعد',
                                  color: topAppList.isNotEmpty
                                      ? Color(topAppList.first.colorValue)
                                      : muted,
                                ),
                                const SizedBox(height: 12),
                                _highlightItem(
                                  context,
                                  title: 'أكبر بند مصاريف',
                                  value: topExpList.isNotEmpty
                                      ? '${topExpList.first.name} (${AppFormatters.money(topExpList.first.amount, cur)})'
                                      : 'لا يوجد بعد',
                                  color: topExpList.isNotEmpty
                                      ? Color(topExpList.first.colorValue)
                                      : muted,
                                ),
                                const SizedBox(height: 8),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: TextButton.icon(
                                    onPressed: onOpenReports,
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    icon: const Icon(
                                      Icons.bar_chart_rounded,
                                      size: 17,
                                    ),
                                    label: const Text(
                                      'عرض الفرز والتقارير',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Recent Transactions
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'أحدث العمليات',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextButton(
                        onPressed: onOpenEntries,
                        child: const Text('عرض الكل'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (recent.isEmpty)
                    EmptyStateCard(
                      icon: Icons.receipt_long_rounded,
                      title: 'لا توجد عمليات في هذه الفترة',
                      subtitle:
                          'اضغط زر الإضافة بالأسفل لتسجيل أرباح الطلبات أو مصاريف البنزين والصيانة.',
                      action: FilledButton.icon(
                        onPressed: () => showEntrySheet(
                          context,
                          controller: controller,
                          initialType: TransactionType.income,
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('إضافة أول عملية'),
                      ),
                    )
                  else
                    Card(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: recent.length,
                        separatorBuilder: (_, _) => const Divider(indent: 68),
                        itemBuilder: (ctx, i) {
                          final item = recent[i];
                          return EntryTile(
                            entry: item,
                            controller: controller,
                            onTap: () => showEntrySheet(
                              context,
                              controller: controller,
                              existing: item,
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryKpiCard(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 17),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: muted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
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

  Widget _quickActionTile(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _highlightItem(
    BuildContext context, {
    required String title,
    required String value,
    required Color color,
  }) {
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.58);
    return Row(
      children: [
        Container(
          width: 4,
          height: 34,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 11.5, color: muted),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmClearDemo(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مسح البيانات التجريبية؟'),
        content: const Text(
          'سيتم مسح العمليات التجريبية للبدء بتسجيل أرباحك ومصاريفك الحقيقية.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.expense),
            child: const Text('مسح والبدء'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await controller.clearAllEntries();
    }
  }
}
