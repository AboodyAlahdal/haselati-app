import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

Future<void> showEntrySheet(
  BuildContext context, {
  required AppController controller,
  TransactionType initialType = TransactionType.income,
  String? initialCategoryId,
  String? initialAppId,
  EntryRecord? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _EntrySheetBody(
      controller: controller,
      initialType: existing?.type ?? initialType,
      initialCategoryId: existing?.categoryId ?? initialCategoryId,
      initialAppId: existing?.appId ?? initialAppId,
      existing: existing,
    ),
  );
}

class _EntrySheetBody extends StatefulWidget {
  final AppController controller;
  final TransactionType initialType;
  final String? initialCategoryId;
  final String? initialAppId;
  final EntryRecord? existing;

  const _EntrySheetBody({
    required this.controller,
    required this.initialType,
    this.initialCategoryId,
    this.initialAppId,
    this.existing,
  });

  @override
  State<_EntrySheetBody> createState() => _EntrySheetBodyState();
}

class _EntrySheetBodyState extends State<_EntrySheetBody> {
  late TransactionType _type;
  late String _selectedAppId;
  late String _selectedCategoryId;
  late PaymentMethod _paymentMethod;
  late DateTime _selectedDate;

  final _amountCtrl = TextEditingController();
  final _ordersCtrl = TextEditingController();
  final _odometerCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _type = widget.initialType;
    _selectedAppId = widget.initialAppId ??
        (widget.controller.apps.isNotEmpty
            ? widget.controller.apps.first.id
            : 'jahez');
    _selectedCategoryId = widget.initialCategoryId ??
        (widget.controller.categories.isNotEmpty
            ? widget.controller.categories.first.id
            : 'fuel');
    _paymentMethod = ex?.paymentMethod ?? PaymentMethod.wallet;
    _selectedDate = ex?.dateTime ?? DateTime.now();

    if (ex != null) {
      _amountCtrl.text = ex.amount == ex.amount.roundToDouble()
          ? ex.amount.round().toString()
          : ex.amount.toStringAsFixed(2);
      if (ex.orderCount != null && ex.orderCount! > 0) {
        _ordersCtrl.text = ex.orderCount.toString();
      }
      if (ex.odometerKm != null && ex.odometerKm! > 0) {
        _odometerCtrl.text = ex.odometerKm.toString();
      }
      _notesCtrl.text = ex.notes;
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _ordersCtrl.dispose();
    _odometerCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _addQuickAmount(double delta) {
    final current = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    final next = current + delta;
    _amountCtrl.text = next == next.roundToDouble()
        ? next.round().toString()
        : next.toStringAsFixed(2);
    setState(() => _error = null);
    HapticFeedback.selectionClick();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    final raw = _amountCtrl.text.trim().replaceAll(',', '.');
    final amount = double.tryParse(raw);
    if (amount == null || amount <= 0) {
      setState(() => _error = 'يرجى إدخال مبلغ صحيح أكبر من صفر');
      return;
    }

    final orders = _type == TransactionType.income
        ? int.tryParse(_ordersCtrl.text.trim())
        : null;
    final odo = _type == TransactionType.expense
        ? int.tryParse(_odometerCtrl.text.trim())
        : null;

    final record = EntryRecord(
      id: widget.existing?.id ?? widget.controller.generateId(),
      type: _type,
      amount: amount,
      dateTime: _selectedDate,
      appId: _type == TransactionType.income ? _selectedAppId : null,
      categoryId:
          _type == TransactionType.expense ? _selectedCategoryId : null,
      orderCount: (orders != null && orders > 0) ? orders : null,
      odometerKm: (odo != null && odo > 0) ? odo : null,
      paymentMethod:
          _type == TransactionType.income ? _paymentMethod : PaymentMethod.cash,
      notes: _notesCtrl.text.trim(),
    );

    if (widget.existing != null) {
      await widget.controller.updateEntry(record);
    } else {
      await widget.controller.addEntry(record);
    }

    HapticFeedback.lightImpact();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = _type == TransactionType.income;
    final accent = isIncome ? AppColors.income : AppColors.expense;
    final cur = widget.controller.settings.currency;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final surface = Theme.of(context).colorScheme.surface;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.existing != null
                      ? 'تعديل العملية'
                      : isIncome
                          ? 'إضافة دخل / أرباح'
                          : 'إضافة مصروف / خسارة',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text(AppFormatters.relativeDay(_selectedDate)),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Toggle Income vs Expense
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1C2723)
                    : const Color(0xFFEEF3F0),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _typeToggleButton(
                      selected: isIncome,
                      color: AppColors.income,
                      icon: Icons.trending_up_rounded,
                      label: 'دخل / ربح (+)',
                      onTap: () =>
                          setState(() => _type = TransactionType.income),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _typeToggleButton(
                      selected: !isIncome,
                      color: AppColors.expense,
                      icon: Icons.trending_down_rounded,
                      label: 'مصروف / خسارة (-)',
                      onTap: () =>
                          setState(() => _type = TransactionType.expense),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Amount input
            TextField(
              controller: _amountCtrl,
              autofocus: widget.existing == null,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              decoration: InputDecoration(
                hintText: '0',
                suffixText: cur,
                suffixStyle: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
                errorText: _error,
              ),
            ),
            const SizedBox(height: 10),

            // Quick increment chips
            Row(
              children: [10.0, 20.0, 50.0, 100.0].map((v) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: OutlinedButton(
                      onPressed: () => _addQuickAmount(v),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        '+${v.round()}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // App selector or Category selector
            Text(
              isIncome ? 'تطبيق التوصيل' : 'فئة المصروف / الخسارة',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: isIncome
                  ? widget.controller.apps.map((app) {
                      final selected = _selectedAppId == app.id;
                      final c = Color(app.colorValue);
                      return ChoiceChip(
                        selected: selected,
                        label: Text(app.name),
                        avatar: CircleAvatar(
                          backgroundColor: selected ? Colors.white : c,
                          radius: 7,
                        ),
                        selectedColor: c,
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : null,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedAppId = app.id),
                      );
                    }).toList()
                  : widget.controller.categories.map((cat) {
                      final selected = _selectedCategoryId == cat.id;
                      final c = Color(cat.colorValue);
                      return ChoiceChip(
                        selected: selected,
                        label: Text(cat.name),
                        avatar: Icon(
                          AppFormatters.categoryIcon(cat.iconKey),
                          size: 16,
                          color: selected ? Colors.white : c,
                        ),
                        selectedColor: c,
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : null,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedCategoryId = cat.id),
                      );
                    }).toList(),
            ),
            const SizedBox(height: 16),

            // Contextual extra fields
            if (isIncome) ...[
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ordersCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'عدد الطلبات (اختياري)',
                        prefixIcon: Icon(Icons.shopping_bag_outlined, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'طريقة الاستلام',
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: PaymentMethod.values.map((m) {
                  final selected = _paymentMethod == m;
                  return ChoiceChip(
                    selected: selected,
                    label: Text(AppFormatters.paymentLabel(m)),
                    onSelected: (_) => setState(() => _paymentMethod = m),
                  );
                }).toList(),
              ),
            ] else ...[
              TextField(
                controller: _odometerCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'قراءة العداد بالـ كم (اختياري)',
                  prefixIcon: Icon(Icons.speed_rounded, size: 20),
                ),
              ),
            ],
            const SizedBox(height: 12),

            TextField(
              controller: _notesCtrl,
              maxLines: 2,
              minLines: 1,
              decoration: InputDecoration(
                labelText: 'ملاحظات (اختياري)',
                hintText: isIncome
                    ? 'مثال: ذروة العشاء، حي الياسمين'
                    : 'مثال: تعبئة بنزين 91 أو تغيير فحمات',
                prefixIcon: const Icon(Icons.notes_rounded, size: 20),
              ),
            ),
            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.check_circle_rounded),
              label: Text(
                widget.existing != null
                    ? 'حفظ التعديلات'
                    : isIncome
                        ? 'حفظ الأرباح'
                        : 'حفظ المصروف',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _typeToggleButton({
    required bool selected,
    required Color color,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: selected ? Colors.white : null),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
