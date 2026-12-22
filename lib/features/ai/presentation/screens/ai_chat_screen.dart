import 'dart:io';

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
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/option_card.dart';
import '../../../../core/widgets/top_aligned_box.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../favorites/presentation/widgets/product_grid.dart';
import '../../../home/presentation/models/home_models.dart';
import '../../../home/presentation/widgets/framed_image.dart';
import '../../../profile/presentation/cubit/user_profile_cubit.dart';
import '../models/ai_assistant.dart';
import '../widgets/ai_widgets.dart';
import '../../../home/presentation/cubit/catalog_cubit.dart';

/// Figma: AI Roomora Add Prompt (1:11167) and Search Result (1:11394,
/// 1:11498) — 428x926.
///
/// Before a question: the mark, "👋 Hi, {name}!", "Say anything...", and
/// three Quick Actions. After one: the mark, the answer headline (y 135+)
/// and the results in the 2-column product grid from y 257. The prompt bar
/// (attach a product, type, or speak) is pinned over a white fade.
class AiChatScreen extends StatefulWidget {
  const AiChatScreen({
    super.key,
    this.assistant = const AiAssistant(),
    this.photoPath,
  });

  final AiAssistant assistant;

  /// A scanned photo (from Scan) to answer straight away.
  final String? photoPath;

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  /// Live builds search the real catalog (a local keyword stand-in for
  /// the AI service); demo builds use the Figma fixtures.
  late final AiAssistant _assistant = switch (CatalogCubit.maybeOf(context)) {
    final c? when c.isLive && widget.assistant.catalog.isEmpty => AiAssistant(
      catalog: c.state.all,
    ),
    _ => widget.assistant,
  };

  final _prompt = TextEditingController();
  AiAnswer? _answer;
  Product? _attachment;

  @override
  void initState() {
    super.initState();
    if (widget.photoPath case final path?) {
      _answer = _assistant.searchPhoto(path);
    }
  }

  @override
  void dispose() {
    _prompt.dispose();
    super.dispose();
  }

  void _show(AiAnswer answer) {
    FocusScope.of(context).unfocus();
    setState(() {
      _answer = answer;
      _attachment = null;
    });
    _prompt.clear();
  }

  void _submit() {
    final text = _prompt.text;
    if (text.trim().isEmpty && _attachment == null) return;
    _show(_assistant.search(text, attachment: _attachment));
  }

  void _quickAction(AiQuickAction action) => _show(
    _assistant.quickAction(
      action,
      favorites: context.read<FavoritesCubit>().state,
    ),
  );

  Future<void> _voice() async {
    final heard = await context.push<String>(AppRoutes.aiVoice);
    if (heard == null || heard.trim().isEmpty || !mounted) return;
    _show(_assistant.search(heard));
  }

  Future<void> _attach() async {
    // Products the user has shown interest in: liked, then in the cart.
    final seen = <String>{};
    final candidates = [
      for (final p in [
        ...context.read<FavoritesCubit>().state,
        ...context.read<CartCubit>().state.map((i) => i.product),
      ])
        if (seen.add(p.id)) p,
    ];
    final picked = await showAppSheet<Product>(
      context: context,
      barrierLabel: 'Close attachments',
      blurSigma: 2,
      builder: (sheetContext) => OptionSheetBody(
        title: 'Find similar to…',
        children: [
          if (candidates.isEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: 24.h),
              child: Text(
                'Like a product or add one to your cart to attach it here.',
                style: AppTextStyles.bodySecondary,
              ),
            ),
          for (final p in candidates) ...[
            OptionCard(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(12.r),
                child: SizedBox.square(
                  dimension: 50.w,
                  child: FramedImage(
                    asset: p.image,
                    frame: p.imageFrame ?? const Rect.fromLTWH(0, 0, 1, 1),
                  ),
                ),
              ),
              title: p.name,
              detail: p.formattedPrice,
              selected: p.id == _attachment?.id,
              onTap: () => Navigator.of(sheetContext).pop(p),
            ),
            SizedBox(height: 16.h),
          ],
        ],
      ),
    );
    if (picked != null && mounted) setState(() => _attachment = picked);
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final barBottom = (keyboard > 0 ? keyboard + 12.h : bottomInset + 16.h);
    final answer = _answer;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            GlassAppBarOverlay(
              appBar: GlassAppBar(title: 'AI Roomora', onBack: _back),
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 0),
                      child: GlassAppBar.slot,
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        // Unclipped so items slide up under the glass app bar.
                        clipBehavior: Clip.none,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.only(
                          bottom: barBottom + 56.w + 24.h,
                        ),
                        child: answer == null
                            ? _Greeting(onAction: _quickAction)
                            : _Results(answer: answer),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AiBottomFade(height: barBottom + 56.w + 6.h),
            ),
            Positioned(
              left: 20.w,
              right: 20.w,
              bottom: barBottom,
              child: AiPromptBar(
                controller: _prompt,
                attachment: _attachment,
                onRemoveAttachment: () => setState(() => _attachment = null),
                onSubmit: _submit,
                onAttach: _attach,
                onVoice: _voice,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Greeting (mark 133.75, "Hi" 210, "Say anything..." 238), "Quick
/// Actions" at 304, cards from 351, 20 apart.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.onAction});

  final ValueChanged<AiQuickAction> onAction;

  @override
  Widget build(BuildContext context) {
    final name = context.select<UserProfileCubit, String>(
      (c) => c.state.firstName,
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 22.75.h), // header end 111 → mark 133.75
          Center(
            child: SvgPicture.asset(
              AppAssets.aiLogo,
              width: 44.22.w,
              height: 44.5.w,
            ),
          ),
          SizedBox(height: 32.h),
          Text(
            name.isEmpty ? '👋 Hi there!' : '👋 Hi, $name!',
            textAlign: TextAlign.center,
            style: AppTextStyles.aiGreeting,
          ),
          SizedBox(height: 4.h),
          Text(
            'Say anything...',
            textAlign: TextAlign.center,
            style: AppTextStyles.aiHeadline,
          ),
          // Not an AI service yet: say so in live builds.
          if (CatalogCubit.isLiveIn(context))
            Padding(
              padding: EdgeInsets.only(top: 8.h),
              child: Text(
                'Preview: matches your words against the catalog.',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption,
              ),
            ),
          SizedBox(height: 29.75.h), // 274.25 → "Quick Actions" 304
          TopAlignedBox(
            minHeight: 47.h, // 304 → first card 351
            alignment: Alignment.topCenter,
            child: Text('Quick Actions', style: AppTextStyles.aiSection),
          ),
          for (final (i, action) in AiQuickAction.values.indexed) ...[
            if (i > 0) SizedBox(height: 20.h),
            _ActionCard(action: action, onTap: () => onAction(action)),
          ],
        ],
      ),
    );
  }
}

/// Figma quick action: white, radius 12, padding 12, title (Medium 16) and
/// description (Regular 12, 40%) 8 apart.
class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.action, required this.onTap});

  final AiQuickAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: action.title,
      hint: action.description,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(12.w),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(action.title, style: AppTextStyles.aiActionTitle),
              SizedBox(height: 8.h),
              Text(action.description, style: AppTextStyles.aiActionBody),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mark at 135, headline (SemiBold 18/27) 12 below, grid from 257.
class _Results extends StatelessWidget {
  const _Results({required this.answer});

  final AiAnswer answer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 24.h), // header end 111 → mark 135
          Center(
            child: switch (answer.photoPath) {
              // Not in Figma: a scanned photo stands in for the mark.
              final path? => ClipRRect(
                borderRadius: BorderRadius.circular(12.r),
                child: Image.file(
                  File(path),
                  width: 88.w,
                  height: 88.w,
                  fit: BoxFit.cover,
                  semanticLabel: 'Your photo',
                  errorBuilder: (_, __, ___) => SizedBox.square(
                    dimension: 88.w,
                    child: const ColoredBox(color: AppColors.surfaceMuted),
                  ),
                ),
              ),
              null => SvgPicture.asset(
                AppAssets.aiLogo,
                width: 44.22.w,
                height: 44.5.w,
              ),
            },
          ),
          SizedBox(height: 12.h),
          TopAlignedBox(
            minHeight: 65.5.h, // headline 191.5 → grid 257
            alignment: Alignment.topCenter,
            child: Text(
              answer.headline,
              textAlign: TextAlign.center,
              style: AppTextStyles.aiSection,
            ),
          ),
          if (answer.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: 24.h),
              child: Text(
                'Try a quick action, or describe a style, room or budget.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySecondary,
              ),
            )
          else
            ProductGrid(
              products: answer.products,
              onOpen: (p) => context.push(AppRoutes.productDetails, extra: p),
            ),
        ],
      ),
    );
  }
}
