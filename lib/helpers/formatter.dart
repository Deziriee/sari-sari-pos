import 'package:intl/intl.dart';

String formatPeso(double amount) {
  final formatter = NumberFormat.currency(
    locale: 'en_PH',
    symbol: '₱',
    decimalDigits: 2,
  );
  return formatter.format(amount);
}

String formatDate(DateTime date) {
  return DateFormat('MMM dd, yyyy').format(date);
}

String formatDateTime(DateTime date) {
  return DateFormat('MMM dd, yyyy hh:mm a').format(date);
}

String formatTime(DateTime date) {
  return DateFormat('hh:mm a').format(date);
}
