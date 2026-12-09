import 'package:equatable/equatable.dart';
import 'package:flutter/services.dart';

/// Card details entered on the Payment Method screen.
class PaymentCard extends Equatable {
  const PaymentCard({
    required this.number,
    required this.holderName,
    required this.expiry,
    required this.cvv,
  });

  /// Raw text as typed (formatters add spaces / slash).
  final String number;
  final String holderName;
  final String expiry;
  final String cvv;

  static const int minDigits = 13;
  static const int maxDigits = 19;

  String get digits => number.replaceAll(RegExp(r'\D'), '');

  /// Last four digits, for display (e.g. "•••• 0000").
  String get last4 =>
      digits.length >= 4 ? digits.substring(digits.length - 4) : digits;

  bool get isNumberValid =>
      digits.length >= minDigits && digits.length <= maxDigits;

  bool get isHolderValid => holderName.trim().length >= 2;

  bool get isCvvValid => RegExp(r'^\d{3,4}$').hasMatch(cvv);

  /// `MM/YY`, a real month, not before the current month ([now] for tests).
  bool isExpiryValid({DateTime? now}) {
    final m = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(expiry);
    if (m == null) return false;
    final month = int.parse(m.group(1)!);
    final year = 2000 + int.parse(m.group(2)!);
    if (month < 1 || month > 12) return false;
    final today = now ?? DateTime.now();
    return year > today.year || (year == today.year && month >= today.month);
  }

  bool isValid({DateTime? now}) =>
      isNumberValid && isHolderValid && isExpiryValid(now: now) && isCvvValid;

  @override
  List<Object?> get props => [digits, holderName.trim(), expiry, cvv];
}

/// Digits only, grouped in fours: "0000 4444 7777 0000".
class CardNumberInputFormatter extends TextInputFormatter {
  const CardNumberInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > PaymentCard.maxDigits) {
      digits = digits.substring(0, PaymentCard.maxDigits);
    }
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Digits only, "MMYY" → "MM/YY" (slash inserted after the month).
class ExpiryDateInputFormatter extends TextInputFormatter {
  const ExpiryDateInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 4) digits = digits.substring(0, 4);
    // Deleting the slash removes the month's last digit instead.
    final deletingSlash =
        oldValue.text.endsWith('/') &&
        newValue.text.length < oldValue.text.length &&
        digits.length == 2;
    if (deletingSlash) digits = digits.substring(0, 1);
    final text = digits.length > 2
        ? '${digits.substring(0, 2)}/${digits.substring(2)}'
        : (digits.length == 2 && !deletingSlash ? '$digits/' : digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
