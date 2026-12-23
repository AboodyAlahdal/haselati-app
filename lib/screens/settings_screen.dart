import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class SettingsScreen extends StatelessWidget {
  final AppController controller;

  const SettingsScreen({super.key, required this.controller});

  static const List<int> _palette = [
    0xFFE63946,
    0xFF0E8A5F,
    0xFF2563EB,
    0xFF7C3AED,
    0xFFD97706,
    0xFFDB2777,
    0xFF0891B2,
    0xFF475569,
  ];

  @override
  Widget build(BuildContext context) {
    final s = controller.settings;
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'الإعدادات',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          // Preferences Card
          _sectionTitle('التخصيص العام'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('العملة'),
                  trailing: DropdownButton<String>(
                    value: s.currency,
                    underline: const SizedBox.shrink(),
                    onChanged: (v) {
                      if (v != null) controller.updateCurrency(v);
                    },
                    items: AppSettings.supportedCurrencies
                        .map((cur) => DropdownMenuItem(
                              value: cur,
                              child: Text(
                                cur,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const Divider(indent: 54),
                ListTile(
                  leading: const Icon(Icons.flag_outlined),
                  title: const Text('الهدف اليومي لصافي الربح'),
                  subtitle: Text(AppFormatters.money(s.dailyGoal, s.currency)),
                  trailing: const Icon(Icons.edit_rounded, size: 19),
                  onTap: () => _editGoalDialog(context),
                ),
                const Divider(indent: 54),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'مظهر التطبيق',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<AppThemePreference>(
                          segments: const [
                            ButtonSegment(
                              value: AppThemePreference.system,
                              label: Text('تلقائي'),
                              icon: Icon(Icons.brightness_auto_rounded,
                                  size: 17),
                            ),
                            ButtonSegment(
                              value: AppThemePreference.light,
                              label: Text('فاتح'),
                              icon: Icon(Icons.light_mode_rounded, size: 17),
                            ),
                            ButtonSegment(
                              value: AppThemePreference.dark,
                              label: Text('داكن'),
                              icon: Icon(Icons.dark_mode_rounded, size: 17),
                            ),
                          ],
                          selected: {s.themePreference},
                          onSelectionChanged: (set) {
                            controller.updateTheme(set.first);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          _sectionTitle('تطبيقات التوصيل'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: controller.apps.map((app) {
                      return Chip(
                        avatar: CircleAvatar(
                          backgroundColor: Color(app.colorValue),
                          radius: 7,
                        ),
                        label: Text(app.name),
                        onDeleted: app.isCustom
                            ? () => controller.removeCustomApp(app.id)
                            : null,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _addAppDialog(context),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('إضافة تطبيق توصيل جديد'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),
          _sectionTitle('فئات المصاريف والخسائر'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: controller.categories.map((cat) {
                      return Chip(
                        avatar: Icon(
                          AppFormatters.categoryIcon(cat.iconKey),
                          size: 16,
                          color: Color(cat.colorValue),
                        ),
                        label: Text(cat.name),
                        onDeleted: cat.isCustom
                            ? () => controller.removeCustomCategory(cat.id)
                            : null,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _addCategoryDialog(context),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('إضافة فئة مصروف جديدة'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),
          _sectionTitle('البيانات والنسخ الاحتياطي'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.backup_outlined),
                  title: const Text('نسخ احتياطي للبيانات (JSON)'),
                  subtitle: const Text('نسخ كل السجلات أو حفظها في ملف'),
                  onTap: () => _backupDialog(context),
                ),
                const Divider(indent: 54),
                ListTile(
                  leading: const Icon(Icons.restore_rounded),
                  title: const Text('استعادة نسخة احتياطية'),
                  subtitle: const Text('الصق نص النسخة الاحتياطية'),
                  onTap: () => _restoreDialog(context),
                ),
                const Divider(indent: 54),
                ListTile(
                  leading: const Icon(Icons.science_outlined),
                  title: const Text('تحميل بيانات تجريبية'),
                  subtitle: const Text('لاستعراض الرسوم البيانية والفرز'),
                  onTap: () async {
                    await controller.loadDemoData();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم تحميل البيانات التجريبية')),
                    );
                  },
                ),
                const Divider(indent: 54),
                ListTile(
                  leading: const Icon(
                    Icons.delete_forever_rounded,
                    color: AppColors.expense,
                  ),
                  title: const Text(
                    'مسح جميع السجلات',
                    style: TextStyle(color: AppColors.expense),
                  ),
                  onTap: () => _confirmReset(context),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          Center(
            child: Column(
              children: [
                const Text(
                  'حصيلتي — الإصدار 1.0.0',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'يعمل بالكامل بدون إنترنت • جميع بياناتك محفوظة على جهازك فقط',
                  style: TextStyle(fontSize: 11.5, color: muted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(right: 6, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
      ),
    );
  }

  Future<void> _editGoalDialog(BuildContext context) async {
    final ctrl = TextEditingController(
      text: controller.settings.dailyGoal.round().toString(),
    );
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('الهدف اليومي لصافي الربح'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            suffixText: controller.settings.currency,
            hintText: 'مثال: 250',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.trim());
              Navigator.pop(ctx, (v != null && v > 0) ? v : null);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (result != null) {
      await controller.updateDailyGoal(result);
    }
  }

  Future<void> _addAppDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    int color = _palette.first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('إضافة تطبيق توصيل'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'اسم التطبيق',
                  hintText: 'مثال: شقردي / وصلني',
                ),
              ),
              const SizedBox(height: 14),
              const Text('اختر اللون', style: TextStyle(fontSize: 12.5)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _palette.map((c) {
                  final selected = c == color;
                  return GestureDetector(
                    onTap: () => setState(() => color = c),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(color: Colors.black, width: 2.5)
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      await controller.addCustomApp(ctrl.text.trim(), color);
    }
  }

  Future<void> _addCategoryDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    int color = _palette[4];
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('إضافة فئة مصروف'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'اسم الفئة',
                  hintText: 'مثال: تأمين السيارة / بطارية',
                ),
              ),
              const SizedBox(height: 14),
              const Text('اختر اللون', style: TextStyle(fontSize: 12.5)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _palette.map((c) {
                  final selected = c == color;
                  return GestureDetector(
                    onTap: () => setState(() => color = c),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(color: Colors.black, width: 2.5)
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      await controller.addCustomCategory(ctrl.text.trim(), color, 'other');
    }
  }

  Future<void> _backupDialog(BuildContext context) async {
    final json = controller.exportJsonBackup();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نسخة احتياطية'),
        content: const Text(
          'يمكنك نسخ البيانات الاحتياطية وحفظها في الملاحظات أو حفظها كملف في التنزيلات.',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: json));
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('تم نسخ النسخة الاحتياطية')),
              );
            },
            child: const Text('نسخ النص'),
          ),
          FilledButton(
            onPressed: () async {
              final stamp = DateTime.now().millisecondsSinceEpoch;
              final path = await controller.storage.saveExportFile(
                fileName: 'haselati_backup_$stamp.json',
                content: json,
                mimeType: 'application/json',
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    path != null
                        ? 'تم حفظ النسخة في: $path'
                        : 'تم نسخ النسخة الاحتياطية',
                  ),
                ),
              );
            },
            child: const Text('حفظ ملف'),
          ),
        ],
      ),
    );
  }

  Future<void> _restoreDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('استعادة نسخة احتياطية'),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'الصق نص JSON هنا...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('استعادة'),
          ),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      final err = await controller.importJsonBackup(ctrl.text.trim());
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'تمت استعادة بياناتك بنجاح'),
        ),
      );
    }
  }

  Future<void> _confirmReset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مسح جميع السجلات؟'),
        content: const Text(
          'سيتم حذف جميع عمليات الدخل والمصاريف نهائياً. يُنصح بأخذ نسخة احتياطية أولاً.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.expense),
            child: const Text('مسح الكل'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await controller.clearAllEntries();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم مسح جميع السجلات')),
      );
    }
  }
}
