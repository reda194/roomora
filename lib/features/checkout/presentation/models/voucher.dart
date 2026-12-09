import 'package:equatable/equatable.dart';

import '../../../../core/utils/currency.dart';

/// How a voucher reduces the order total.
enum VoucherKind { percentOff, amountOff, freeDelivery }

/// A promo code the user can apply on Checkout.
class Voucher extends Equatable {
  const Voucher({
    required this.code,
    required this.title,
    required this.kind,
    this.value = 0,
    this.minSpend = 0,
  });

  /// e.g. "WELCOME10" (also what the user types to redeem it).
  final String code;

  /// e.g. "10% off your order".
  final String title;
  final VoucherKind kind;

  /// Percent (0–100) for [VoucherKind.percentOff]; dollars for amountOff.
  final double value;

  /// Minimum item subtotal for the voucher to apply.
  final double minSpend;

  bool isEligible(double subtotal) => subtotal >= minSpend;

  /// The condition line under the title, e.g. "Min. spend $300.00".
  String get condition =>
      minSpend > 0 ? 'Min. spend ${formatUsd(minSpend)}' : 'No minimum spend';

  /// How much this voucher takes off; 0 when not eligible. Never more
  /// than the subtotal + delivery it applies to.
  double discountFor({required double subtotal, required double delivery}) {
    if (!isEligible(subtotal)) return 0;
    final raw = switch (kind) {
      VoucherKind.percentOff => subtotal * value / 100,
      VoucherKind.amountOff => value,
      VoucherKind.freeDelivery => delivery,
    };
    final cap = subtotal + delivery;
    return raw > cap ? cap : raw;
  }

  /// Looks up a code typed by the user (case/space-insensitive).
  static Voucher? byCode(String input) {
    final code = input.trim().toUpperCase();
    for (final v in available) {
      if (v.code == code) return v;
    }
    return null;
  }

  // TODO: fetch the user's vouchers from the promotions API. Placeholder
  // offers — Figma's Checkout only shows an empty "Select voucher" field.
  static const List<Voucher> available = [
    Voucher(
      code: 'WELCOME10',
      title: '10% off your order',
      kind: VoucherKind.percentOff,
      value: 10,
    ),
    Voucher(
      code: 'FREESHIP',
      title: 'Free delivery',
      kind: VoucherKind.freeDelivery,
    ),
    Voucher(
      code: 'SAVE50',
      title: r'$50 off',
      kind: VoucherKind.amountOff,
      value: 50,
      minSpend: 300,
    ),
  ];

  @override
  List<Object?> get props => [code, title, kind, value, minSpend];
}
