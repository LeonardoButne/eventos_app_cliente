import 'package:intl/intl.dart';

class CurrencyFormatter {
  static String formatPrice(double price) {
    if (price == 0) {
      return 'Free';
    }
    return '${NumberFormat.currency(locale: 'pt_MZ', symbol: '').format(price)} MZN';
  }

  static String formatPriceWithoutFree(double price) {
    return '${NumberFormat.currency(locale: 'pt_MZ', symbol: '').format(price)} MZN';
  }
}