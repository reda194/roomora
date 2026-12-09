import 'payment_card.dart';

/// Charges a new card. Local stand-in: every card succeeds except the
/// industry-standard "declined" test number, so the failure path can be
/// exercised end to end.
// TODO: replace with the payment provider's SDK / payments API.
abstract final class PaymentGateway {
  /// Stripe-style test card that always declines.
  static const String declinedTestCard = '4000 0000 0000 0002';

  /// Returns `null` when the charge succeeds, otherwise why it failed.
  static String? charge(PaymentCard card, {required double amount}) {
    final digits = card.number.replaceAll(RegExp(r'\D'), '');
    if (digits == declinedTestCard.replaceAll(' ', '')) {
      return 'Your card was declined.';
    }
    return null;
  }
}
