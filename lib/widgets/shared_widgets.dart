import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class PeriodFilterBar extends StatelessWidget {
  final AppController controller;

  const PeriodFilterBar({super.key, required this.controller});

  Future<void> _pickCustomRange(BuildContext context) async {
    final now = DateTime.now();
    final initial = controller.customRange ??
        DateTimeRange(
          start: now.subtract(const Duration(days: 14)),
          end: now,
        );
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now.add(const Duration(days: 1)),
      initialDateRange: initial,
      helpText: 'اختر فترة الحساب',
      saveText: 'تطبيق',
      cancelText: 'إلغاء',
    );
    if (picked != null) {
      controller.setPeriod(PeriodFilter.custom, range: picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: PeriodFilter.values.map((f) {
          final selected = controller.period == f;
          String label = AppFormatters.periodLabel(f);
          if (f == PeriodFilter.custom &&
              selected &&
              controller.customRange != null) {
            final r = controller.customRange!;
            label =
                '${AppFormatters.shortDate(r.start)} - ${AppFormatters.shortDate(r.end)}';
          }
          return Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: ChoiceChip(
              selected: selected,
              label: Text(label),
              selectedColor: AppColors.primary,
              backgroundColor:
                  isDark ? const Color(0xFF18231F) : Colors.white,
              side: BorderSide(
                color: selected
                    ? AppColors.primary
                    : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
              ),
              labelStyle: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? Colors.white : null,
              ),
              showCheckmark: false,
              onSelected: (_) {
                if (f == PeriodFilter.custom) {
                  _pickCustomRange(context);
                } else {
                  controller.setPeriod(f);
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}

class EntryTile extends StatelessWidget {
  final EntryRecord entry;
  final AppController controller;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const EntryTile({
    super.key,
    required this.entry,
    required this.controller,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = entry.type == TransactionType.income;
    final app = isIncome ? controller.findApp(entry.appId) : null;
    final cat = !isIncome ? controller.findCategory(entry.categoryId) : null;
    final color = Color(isIncome ? app!.colorValue : cat!.colorValue);
    final title = isIncome ? app!.name : cat!.name;
    final cur = controller.settings.currency;
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.58);

    final metaParts = <String>[
      AppFormatters.timeOfDay(entry.dateTime),
    ];
    if (isIncome && entry.orderCount != null && entry.orderCount! > 0) {
      metaParts.add('${entry.orderCount} طلبات');
    }
    if (isIncome) {
      metaParts.add(AppFormatters.paymentLabel(entry.paymentMethod));
    }
    if (!isIncome && entry.odometerKm != null && entry.odometerKm! > 0) {
      metaParts.add('${entry.odometerKm} كم');
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                isIncome
                    ? Icons.delivery_dining_rounded
                    : AppFormatters.categoryIcon(cat!.iconKey),
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    metaParts.join(' • '),
                    style: TextStyle(fontSize: 11.5, color: muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (entry.notes.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      entry.notes,
                      style: TextStyle(fontSize: 11.5, color: muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  AppFormatters.money(
                    isIncome ? entry.amount : -entry.amount,
                    cur,
                    showSign: true,
                  ),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: isIncome ? AppColors.income : AppColors.expense,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (onDelete != null)
                  InkWell(
                    onTap: onDelete,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4, right: 2, left: 2),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        size: 17,
                        color: muted.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.58);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 28, color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12.5, color: muted),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: 14),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
