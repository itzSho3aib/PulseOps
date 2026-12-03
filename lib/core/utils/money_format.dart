import 'package:intl/intl.dart';

/// One money format for the whole app: grouped thousands and the currency in
/// the place each language expects - "48,250 EGP" / "48,250 ج.م".
String moneyLabel(num value, bool isAr, {int decimals = 0}) {
  final pattern = decimals > 0 ? '#,##0.${'0' * decimals}' : '#,##0';
  final digits = NumberFormat(pattern).format(value);
  return '$digits ${isAr ? 'ج.م' : 'EGP'}';
}
