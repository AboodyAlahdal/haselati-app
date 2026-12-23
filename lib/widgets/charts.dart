import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class IncomeExpenseRing extends StatelessWidget {
  final double income;
  final double expense;
  final double size;

  const IncomeExpenseRing({
    super.key,
    required this.income,
    required this.expense,
    this.size = 112,
  });

  @override
  Widget build(BuildContext context) {
    final total = income + expense;
    final profitPct = income > 0 ? ((income - expense) / income * 100) : 0.0;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              income: income,
              expense: expense,
              trackColor: isDark
                  ? const Color(0xFF23302B)
                  : const Color(0xFFE6ECE9),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                total <= 0 ? '0%' : '${profitPct.round()}%',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: profitPct >= 0 ? AppColors.income : AppColors.expense,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                'صافي',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double income;
  final double expense;
  final Color trackColor;

  _RingPainter({
    required this.income,
    required this.expense,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 12.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final total = income + expense;
    if (total <= 0) return;

    const startAngle = -math.pi / 2;
    final incSweep = (income / total) * math.pi * 2;
    final expSweep = (expense / total) * math.pi * 2;

    if (income > 0) {
      final incPaint = Paint()
        ..color = AppColors.income
        ..style = PaintingStyle.stroke
        ..strokeCap = expense > 0 ? StrokeCap.butt : StrokeCap.round
        ..strokeWidth = strokeWidth;
      canvas.drawArc(rect, startAngle, incSweep, false, incPaint);
    }
    if (expense > 0) {
      final expPaint = Paint()
        ..color = AppColors.expense
        ..style = PaintingStyle.stroke
        ..strokeCap = income > 0 ? StrokeCap.butt : StrokeCap.round
        ..strokeWidth = strokeWidth;
      canvas.drawArc(rect, startAngle + incSweep, expSweep, false, expPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.income != income || old.expense != expense;
}

class WeeklyBarChart extends StatelessWidget {
  final List<DailyBucket> buckets;
  final String currency;

  const WeeklyBarChart({
    super.key,
    required this.buckets,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final maxVal = buckets.fold<double>(
      1.0,
      (m, b) => math.max(m, math.max(b.income, b.expense)),
    );
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55);

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _legendDot(AppColors.income, 'الدخل'),
            const SizedBox(width: 14),
            _legendDot(AppColors.expense, 'المصاريف'),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 176,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: buckets.map((b) {
              final incH = (b.income / maxVal) * 112.0;
              final expH = (b.expense / maxVal) * 112.0;
              final isToday = AppFormatters.startOfDay(b.date) ==
                  AppFormatters.startOfDay(DateTime.now());
              return Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      b.net == 0
                          ? '-'
                          : AppFormatters.compactNumber(b.net),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: b.net > 0
                            ? AppColors.income
                            : b.net < 0
                                ? AppColors.expense
                                : muted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 114,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOutCubic,
                            width: 10,
                            height: b.income > 0 ? math.max(6, incH) : 3,
                            decoration: BoxDecoration(
                              color: b.income > 0
                                  ? AppColors.income
                                  : AppColors.income.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          const SizedBox(width: 4),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOutCubic,
                            width: 10,
                            height: b.expense > 0 ? math.max(6, expH) : 3,
                            decoration: BoxDecoration(
                              color: b.expense > 0
                                  ? AppColors.expense
                                  : AppColors.expense.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isToday
                            ? AppColors.primary.withValues(alpha: 0.14)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isToday ? 'اليوم' : AppFormatters.weekdayShort(b.date),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              isToday ? FontWeight.w700 : FontWeight.w500,
                          color: isToday ? AppColors.primary : muted,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class BreakdownBarRow extends StatelessWidget {
  final BreakdownItem item;
  final String currency;
  final bool isExpense;
  final double? incomeTotal;

  const BreakdownBarRow({
    super.key,
    required this.item,
    required this.currency,
    required this.isExpense,
    this.incomeTotal,
  });

  @override
  Widget build(BuildContext context) {
    final color = Color(item.colorValue);
    final pct = (item.shareOfGroup * 100).round();
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.58);
    final trackColor = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF23302B)
        : const Color(0xFFEAF0ED);

    String subtitle;
    if (isExpense) {
      final ofIncome = (incomeTotal != null && incomeTotal! > 0)
          ? ' • ${(item.amount / incomeTotal! * 100).round()}% من الدخل'
          : '';
      subtitle = '${item.count} عمليات • $pct% من المصاريف$ofIncome';
    } else {
      final avgOrder = item.orderCount > 0
          ? ' • ${AppFormatters.money(item.amount / item.orderCount, currency)}/طلب'
          : '';
      subtitle = item.orderCount > 0
          ? '${item.orderCount} طلبات$avgOrder'
          : '${item.count} سجلات • $pct% من الدخل';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  isExpense
                      ? AppFormatters.categoryIcon(item.iconKey)
                      : Icons.delivery_dining_rounded,
                  color: color,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 11.5, color: muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AppFormatters.money(item.amount, currency),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: isExpense ? AppColors.expense : AppColors.income,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    '$pct%',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: muted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: item.shareOfGroup.clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: trackColor,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}
