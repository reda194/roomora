import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency.dart';
import '../../../../core/widgets/summary_row.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../../../order/presentation/cubit/orders_cubit.dart';
import '../models/checkout_order.dart';

/// Shown instead of a client-side figure when the server decides it.
const String setByStoreLabel = 'Set by the store';

/// Figma Checkout summary (y 652–824): "SubTotal", dashed line, item and
/// delivery rows (+ a discount row while a voucher applies), dashed line,
/// "Order total". Shared by Checkout and Order details.
///
/// For a placed server order ([server]) every figure is the server's. For
/// live products not yet ordered, delivery and the total are left to the
/// server instead of being estimated on the device.
class OrderSummary extends StatelessWidget {
  const OrderSummary({super.key, required this.order, this.server});

  final CheckoutOrder order;
  final ServerOrderInfo? server;

  @override
  Widget build(BuildContext context) {
    final dashed = SvgPicture.asset(
      AppAssets.dividerDashed,
      width: double.infinity,
      height: 1,
      fit: BoxFit.fill,
    );
    final server = this.server;
    final currency = server?.currency ?? order.currency;
    String money(double v) => formatMoney(v, currency);

    final itemsValue = money(server?.subtotal ?? order.subtotal);
    final String deliveryValue;
    final String totalValue;
    final double discount;
    if (server != null) {
      deliveryValue = server.deliveryFee == 0
          ? 'FREE'
          : money(server.deliveryFee);
      discount = server.discountTotal;
      totalValue = money(server.grandTotal);
    } else if (order.isLive) {
      deliveryValue = setByStoreLabel;
      discount = 0;
      totalValue = setByStoreLabel;
    } else {
      deliveryValue = order.deliveryFee == 0
          ? 'FREE'
          : formatUsd(order.deliveryFee);
      discount = order.discount;
      totalValue = formatUsd(order.total);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TopAlignedBox(
          minHeight: 35.h, // "SubTotal" 652 → dashed 687
          child: Text('SubTotal', style: AppTextStyles.summaryStrong),
        ),
        dashed,
        SizedBox(height: 15.h), // dashed 687 → item 703
        TopAlignedBox(
          minHeight: 35.h, // item 703 → delivery 738
          child: SummaryRow(
            label: order.lines.length == 1
                ? 'Item (${order.itemCount}x):'
                : 'Items (${order.itemCount}x):',
            value: itemsValue,
          ),
        ),
        TopAlignedBox(
          minHeight: 35.h, // delivery 738 → dashed 773
          child: SummaryRow(label: 'Delivery:', value: deliveryValue),
        ),
        // Not in Figma: shown only while something is taken off.
        if (discount > 0)
          TopAlignedBox(
            minHeight: 35.h,
            child: SummaryRow(
              label: server != null
                  ? 'Discount:'
                  : 'Discount (${order.voucher!.code}):',
              value: '-${money(discount)}',
            ),
          ),
        if (server != null && server.taxTotal > 0)
          TopAlignedBox(
            minHeight: 35.h,
            child: SummaryRow(label: 'Tax:', value: money(server.taxTotal)),
          ),
        dashed,
        SizedBox(height: 15.h), // dashed 773 → total 789
        TopAlignedBox(
          minHeight: 35.h, // total 789 → button 824
          child: SummaryRow(
            label: 'Order total',
            value: totalValue,
            labelStyle: AppTextStyles.summaryStrong,
          ),
        ),
      ],
    );
  }
}
