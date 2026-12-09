import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency.dart';
import '../../../../core/widgets/summary_row.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../models/checkout_order.dart';

/// Figma Checkout summary (y 652–824): "SubTotal", dashed line, item and
/// delivery rows (+ a discount row while a voucher applies), dashed line,
/// "Order total". Shared by Checkout and Order details.
class OrderSummary extends StatelessWidget {
  const OrderSummary({super.key, required this.order});

  final CheckoutOrder order;

  @override
  Widget build(BuildContext context) {
    final dashed = SvgPicture.asset(
      AppAssets.dividerDashed,
      width: double.infinity,
      height: 1,
      fit: BoxFit.fill,
    );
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
            value: formatUsd(order.subtotal),
          ),
        ),
        TopAlignedBox(
          minHeight: 35.h, // delivery 738 → dashed 773
          child: SummaryRow(
            label: 'Delivery:',
            value: order.deliveryFee == 0
                ? 'FREE'
                : formatUsd(order.deliveryFee),
          ),
        ),
        // Not in Figma: shown only while a voucher takes something off.
        if (order.discount > 0)
          TopAlignedBox(
            minHeight: 35.h,
            child: SummaryRow(
              label: 'Discount (${order.voucher!.code}):',
              value: '-${formatUsd(order.discount)}',
            ),
          ),
        dashed,
        SizedBox(height: 15.h), // dashed 773 → total 789
        TopAlignedBox(
          minHeight: 35.h, // total 789 → button 824
          child: SummaryRow(
            label: 'Order total',
            value: formatUsd(order.total),
            labelStyle: AppTextStyles.summaryStrong,
          ),
        ),
      ],
    );
  }
}
