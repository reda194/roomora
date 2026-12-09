/// Formats a USD amount as in the designs: `$172.00`.
String formatUsd(double amount) => '\$${amount.toStringAsFixed(2)}';
