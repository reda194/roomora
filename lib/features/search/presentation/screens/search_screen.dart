import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/glass_app_bar.dart';
import '../../../../core/widgets/app_search_field.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../../../favorites/presentation/screens/product_list_screen.dart';
import '../../../home/presentation/cubit/catalog_cubit.dart';
import '../../../home/presentation/models/home_catalog.dart';
import '../cubit/search_history_cubit.dart';

/// Figma: Search (1:8506) — frame 428x926. The keyboard in the frame is the
/// system keyboard, shown by autofocusing the field.
///
/// Note: Figma's header reads "Add to Cart" (a UI-kit slip); the product
/// owner chose "Search".
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  /// Rows shown before "View all search history (n)".
  static const int collapsedCount = 3;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  bool _showAll = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  void _submit(String term) {
    final query = term.trim();
    if (query.isEmpty) return;
    context.read<SearchHistoryCubit>().add(query);
    final catalog = CatalogCubit.maybeOf(context);
    final live = catalog != null && catalog.isLive;
    context.push(
      AppRoutes.products,
      extra: ProductListArgs(
        title: '“$query”',
        // Live: the API searches; demo: the Figma fixtures.
        products: live ? const [] : HomeCatalog.search(query),
        load: live ? () => catalog.search(query) : null,
        emptyMessage:
            'No results for “$query”. Try another word, or ask AI Roomora.',
      ),
    );
  }

  void _useTerm(String term) {
    _query.value = TextEditingValue(
      text: term,
      selection: TextSelection.collapsed(offset: term.length),
    );
    context.read<SearchHistoryCubit>().add(term);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: GlassAppBarOverlay(
          appBar: GlassAppBar(title: 'Search', onBack: _back),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              24.w,
              MediaQuery.paddingOf(context).top + 16.h,
              24.w,
              24.h,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Container: back button top 63.
                GlassAppBar.slot,
                SizedBox(height: 24.h), // header end 111 → field 135
                SizedBox(
                  width: 358.w, // Figma field width (not full 380)
                  child: AppSearchField(
                    controller: _query,
                    autofocus: true,
                    onSubmitted: _submit,
                  ),
                ),
                SizedBox(height: 16.h), // field end 185 → "Recent Search" 201
                BlocBuilder<SearchHistoryCubit, List<String>>(
                  builder: (context, history) => _RecentSearches(
                    history: history,
                    showAll: _showAll,
                    onTapTerm: _useTerm,
                    onRemove: context.read<SearchHistoryCubit>().remove,
                    onRemoveAll: context.read<SearchHistoryCubit>().clear,
                    onViewAll: () => setState(() => _showAll = true),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Figma "Search history item" group: header row, 24px rows 56 apart with
/// black@10% dividers between, then "View all search history (n)".
class _RecentSearches extends StatelessWidget {
  const _RecentSearches({
    required this.history,
    required this.showAll,
    required this.onTapTerm,
    required this.onRemove,
    required this.onRemoveAll,
    required this.onViewAll,
  });

  final List<String> history;
  final bool showAll;
  final ValueChanged<String> onTapTerm;
  final ValueChanged<String> onRemove;
  final VoidCallback onRemoveAll;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) return const SizedBox.shrink();

    final visible = showAll
        ? history
        : history.take(SearchScreen.collapsedCount).toList();
    final hasMore = history.length > visible.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TopAlignedBox(
          minHeight: 41.h, // header 201 → first row 242
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Recent Search', style: AppTextStyles.listHeader),
              const Spacer(),
              Padding(
                padding: EdgeInsets.only(top: 3.h),
                child: _TextAction(
                  label: 'Remove all',
                  style: AppTextStyles.captionAction,
                  onTap: onRemoveAll,
                ),
              ),
            ],
          ),
        ),
        for (var i = 0; i < visible.length; i++) ...[
          if (i > 0) ...[
            SizedBox(height: 16.h),
            SvgPicture.asset(
              AppAssets.listDivider,
              width: double.infinity,
              height: 1,
              fit: BoxFit.fill,
            ),
            SizedBox(height: 15.h),
          ],
          _HistoryRow(
            term: visible[i],
            onTap: () => onTapTerm(visible[i]),
            onRemove: () => onRemove(visible[i]),
          ),
        ],
        if (hasMore) ...[
          SizedBox(height: 16.h), // last row end 378 → link 394
          Align(
            alignment: Alignment.centerLeft,
            child: _TextAction(
              label: 'View all search history (${history.length})',
              style: AppTextStyles.listLink,
              onTap: onViewAll,
            ),
          ),
        ],
      ],
    );
  }
}

/// History icon, term (Regular 14, ellipsized), remove ✕ at the right edge.
class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.term,
    required this.onTap,
    required this.onRemove,
  });

  final String term;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24.w,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Search $term',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Row(
                  children: [
                    SvgPicture.asset(
                      AppAssets.history,
                      width: 24.w,
                      height: 24.w,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        term,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.listItem,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Semantics(
            button: true,
            label: 'Remove $term',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onRemove,
              child: SvgPicture.asset(
                AppAssets.remove,
                width: 24.w,
                height: 24.w,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TextAction extends StatelessWidget {
  const _TextAction({
    required this.label,
    required this.style,
    required this.onTap,
  });

  final String label;
  final TextStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Text(label, style: style),
      ),
    );
  }
}
