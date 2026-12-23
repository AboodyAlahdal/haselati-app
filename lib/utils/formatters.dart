import 'package:material_ui/material_ui.dart';
import '../models/models.dart';

class AppFormatters {
  static const List<String> _weekdaysAr = [
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const List<String> _monthsAr = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static String money(double value, String currency, {bool showSign = false}) {
    final absVal = value.abs();
    final hasDecimals = (absVal - absVal.round()).abs() > 0.005;
    final formatted = hasDecimals
        ? _withThousands(absVal.toStringAsFixed(2))
        : _withThousands(absVal.round().toString());

    String prefix = '';
    if (value < -0.001) {
      prefix = '-';
    } else if (showSign && value > 0.001) {
      prefix = '+';
    }
    return '$prefix$formatted $currency';
  }

  static String plainNumber(double value) {
    final absVal = value.abs();
    final hasDecimals = (absVal - absVal.round()).abs() > 0.005;
    final str = hasDecimals
        ? _withThousands(absVal.toStringAsFixed(2))
        : _withThousands(absVal.round().toString());
    return value < -0.001 ? '-$str' : str;
  }

  static String compactNumber(double value) {
    if (value.abs() >= 1000) {
      final k = value / 1000;
      return '${k.toStringAsFixed(k.abs() >= 10 ? 0 : 1)}k';
    }
    return value.round().toString();
  }

  static String _withThousands(String numberStr) {
    final parts = numberStr.split('.');
    final intPart = parts[0];
    final buffer = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      final revIndex = intPart.length - i;
      if (i > 0 && revIndex % 3 == 0) buffer.write(',');
      buffer.write(intPart[i]);
    }
    if (parts.length > 1) {
      buffer.write('.${parts[1]}');
    }
    return buffer.toString();
  }

  static String relativeDay(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return 'اليوم';
    if (diff == 1) return 'أمس';
    if (diff == -1) return 'غداً';
    return '${_weekdaysAr[date.weekday - 1]} ${date.day} ${_monthsAr[date.month - 1]}';
  }

  static String shortDate(DateTime date) =>
      '${date.day} ${_monthsAr[date.month - 1]}';

  static String fullDate(DateTime date) =>
      '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';

  static String timeOfDay(DateTime date) {
    final hour = date.hour;
    final period = hour >= 12 ? 'م' : 'ص';
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    return '$h12:${date.minute.toString().padLeft(2, '0')} $period';
  }

  static String weekdayShort(DateTime date) {
    const names = ['إث', 'ثل', 'أر', 'خم', 'جم', 'سب', 'أح'];
    return names[date.weekday - 1];
  }

  static String paymentLabel(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.wallet:
        return 'محفظة / تحويل';
      case PaymentMethod.cash:
        return 'كاش';
      case PaymentMethod.tip:
        return 'إكرامية / بقشيش';
    }
  }

  static String periodLabel(PeriodFilter filter) {
    switch (filter) {
      case PeriodFilter.today:
        return 'اليوم';
      case PeriodFilter.week:
        return 'الأسبوع';
      case PeriodFilter.month:
        return 'الشهر';
      case PeriodFilter.all:
        return 'الكل';
      case PeriodFilter.custom:
        return 'مخصص';
    }
  }

  static String sortLabel(SortOption option) {
    switch (option) {
      case SortOption.newest:
        return 'الأحدث';
      case SortOption.oldest:
        return 'الأقدم';
      case SortOption.highest:
        return 'الأعلى مبلغاً';
      case SortOption.lowest:
        return 'الأقل مبلغاً';
    }
  }

  static IconData categoryIcon(String? key) {
    switch (key) {
      case 'fuel':
        return Icons.local_gas_station_rounded;
      case 'repair':
        return Icons.build_rounded;
      case 'oil':
        return Icons.water_drop_rounded;
      case 'tires':
        return Icons.tire_repair_rounded;
      case 'wash':
        return Icons.local_car_wash_rounded;
      case 'internet':
        return Icons.wifi_rounded;
      case 'food':
        return Icons.restaurant_rounded;
      case 'parking':
        return Icons.local_parking_rounded;
      case 'rental':
        return Icons.directions_car_rounded;
      case 'other':
      default:
        return Icons.receipt_long_rounded;
    }
  }

  static DateTime startOfDay(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static DateTime endOfDay(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day, 23, 59, 59, 999);
}
