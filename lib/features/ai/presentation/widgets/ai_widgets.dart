import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../home/presentation/models/home_models.dart';
import '../../../home/presentation/widgets/framed_image.dart';

/// Figma "AnimatedCircle": the radial burst around the Roomora mark.
/// [breathing] adds a slow pulse (Voice, while listening).
class AiBurst extends StatefulWidget {
  const AiBurst({super.key, required this.size, this.breathing = false});

  final double size;
  final bool breathing;

  @override
  State<AiBurst> createState() => _AiBurstState();
}

class _AiBurstState extends State<AiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.breathing) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(AiBurst old) {
    super.didUpdateWidget(old);
    if (widget.breathing && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.breathing && _pulse.isAnimating) {
      _pulse.animateTo(0);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ScaleTransition(
        scale: Tween(
          begin: 1.0,
          end: 1.05,
        ).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
        child: Image.asset(
          AppAssets.aiBurst,
          width: widget.size,
          height: widget.size,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

/// Figma "Message Input" (1:11192): a white 56px pill (attach icon, an
/// attached-product chip when set, the text field) and a 56px black mic
/// button. Not in Figma: the button becomes "send" once text is typed.
class AiPromptBar extends StatelessWidget {
  const AiPromptBar({
    super.key,
    required this.controller,
    required this.onSubmit,
    required this.onAttach,
    required this.onVoice,
    this.attachment,
    this.onRemoveAttachment,
  });

  final TextEditingController controller;
  final VoidCallback onSubmit;
  final VoidCallback onAttach;
  final VoidCallback onVoice;
  final Product? attachment;
  final VoidCallback? onRemoveAttachment;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 56.w,
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(82.r),
            ),
            child: Row(
              children: [
                _IconTap(
                  label: 'Attach a product',
                  onTap: onAttach,
                  child: SvgPicture.asset(
                    AppAssets.aiAttach,
                    width: 24.w,
                    height: 24.w,
                  ),
                ),
                SizedBox(width: 8.w),
                if (attachment case final p?) ...[
                  _AttachmentChip(product: p, onRemove: onRemoveAttachment),
                  SizedBox(width: 8.w),
                ],
                Expanded(
                  child: TextField(
                    controller: controller,
                    style: AppTextStyles.aiPrompt,
                    cursorColor: AppColors.primary,
                    textInputAction: TextInputAction.search,
                    textCapitalization: TextCapitalization.sentences,
                    onSubmitted: (_) => onSubmit(),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: 'Ask me anything...',
                      hintStyle: AppTextStyles.aiPrompt.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: 8.w),
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final typing =
                controller.text.trim().isNotEmpty || attachment != null;
            return _IconTap(
              label: typing ? 'Send' : 'Speak to AI Roomora',
              onTap: typing ? onSubmit : onVoice,
              child: Container(
                width: 56.w,
                height: 56.w,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: typing
                    ? SvgPicture.asset(
                        AppAssets.chevronRight,
                        width: 24.w,
                        height: 24.w,
                        colorFilter: const ColorFilter.mode(
                          AppColors.onPrimary,
                          BlendMode.srcIn,
                        ),
                      )
                    : SvgPicture.asset(
                        AppAssets.aiMic,
                        width: 24.w,
                        height: 24.w,
                      ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Figma 1:11597: a 28px product thumbnail (#F2F2F2, radius 4) with a 12px
/// black remove badge at its top-right.
class _AttachmentChip extends StatelessWidget {
  const _AttachmentChip({required this.product, this.onRemove});

  final Product product;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 31.w,
      height: 35.w,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: 3.5.w,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4.r),
              child: Container(
                width: 28.w,
                height: 28.w,
                color: const Color(0xFFF2F2F2),
                child: FramedImage(
                  asset: product.image,
                  frame: product.imageFrame ?? const Rect.fromLTWH(0, 0, 1, 1),
                ),
              ),
            ),
          ),
          Positioned(
            left: 19.w,
            top: 0,
            child: _IconTap(
              label: 'Remove ${product.name}',
              onTap: onRemove ?? () {},
              child: SvgPicture.asset(
                AppAssets.aiAttachmentRemove,
                width: 12.w,
                height: 12.w,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IconTap extends StatelessWidget {
  const _IconTap({
    required this.label,
    required this.onTap,
    required this.child,
  });

  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: child,
      ),
    );
  }
}

/// Figma "Balance Container": a 112px white fade behind the prompt bar.
class AiBottomFade extends StatelessWidget {
  const AiBottomFade({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        height: height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00FFFFFF), Color(0xCCFFFFFF), Color(0xFFFFFFFF)],
            stops: [0, 0.579, 0.896],
          ),
        ),
      ),
    );
  }
}
