import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../address/presentation/cubit/address_book_cubit.dart';
import '../../cart/presentation/cubit/cart_cubit.dart';
import '../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../order/presentation/cubit/courier_chat_cubit.dart';
import '../../order/presentation/cubit/orders_cubit.dart';
import '../../search/presentation/cubit/search_history_cubit.dart';
import 'cubit/auth_cubit.dart';

/// Deletes everything stored for the account on this device and signs
/// out. The single place to extend when new per-account data is added.
///
/// Live builds call this only after `DELETE /v1/me` succeeded (see
/// `PasswordSecurityScreen`), so a failed deletion never looks like success.
void deleteAccountData(BuildContext context) {
  context.read<CartCubit>().clear();
  context.read<OrdersCubit>().clear();
  context.read<FavoritesCubit>().clear();
  context.read<AddressBookCubit>().clear();
  context.read<CourierChatCubit>().clear();
  context.read<SearchHistoryCubit>().clear();
  context.read<AuthCubit>().signOut();
}
