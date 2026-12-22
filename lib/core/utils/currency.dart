/// Formats a USD amount as in the designs: `$172.00`.
String formatUsd(double amount) => '\$${amount.toStringAsFixed(2)}';

/// Formats [amount] in [currency] (ISO 4217). USD keeps the design's
/// `$172.00`; other currencies render as `SAR 172.00`.
String formatMoney(double amount, String currency) {
  final code = currency.trim().toUpperCase();
  if (code == 'USD') return formatUsd(amount);
  return '$code ${amount.toStringAsFixed(2)}';
}

/// Prefix for whole-number range labels (filters): `$` for USD, else the
/// code and a space, e.g. `SAR `.
String currencyPrefix(String currency) {
  final code = currency.trim().toUpperCase();
  return code == 'USD' ? '\$' : '$code ';
}
