/// The plan that pays for online translation, as GET /subscription returns it.
class TranslationSubscription {
  const TranslationSubscription({
    required this.active,
    required this.charLimit,
    this.charsUsed = 0,
    this.periodEnd,
    this.available = true,
    this.price = 0,
    this.currency = 'INR',
  });

  final bool active;

  /// Characters per 30 days.
  final int charLimit;
  final int charsUsed;
  final DateTime? periodEnd;

  /// Sold in this business's country.
  final bool available;
  final double price;
  final String currency;

  int get remaining => (charLimit - charsUsed).clamp(0, charLimit);
  int? get daysLeft => periodEnd?.difference(DateTime.now()).inDays.clamp(0, 9999);

  /// A new plan can be bought only when the current one is used up or over.
  bool get running => active && remaining > 0;

  String money([double? amount]) {
    const symbols = {'INR': '₹', 'USD': '\$', 'EUR': '€', 'GBP': '£', 'AED': 'AED '};
    final v = amount ?? price;
    return '${symbols[currency] ?? '$currency '}${amount == null && v == v.roundToDouble() ? v.round() : v.toStringAsFixed(currency == 'INR' ? 1 : 2)}';
  }

  String get perDay => money(price / 30);
}

/// 45000 → "45,000".
String groupDigits(int n) => '$n'.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
