import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/widgets/glass_surface.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../models/voice_input.dart';
import '../widgets/ai_widgets.dart';

/// Figma: AI Roomora Voice (1:11216) — 428x926.
///
/// "AI Roomora is Listening..." pill (y 71), earlier phrases faded in
/// quotes (y 165), the phrase being spoken in bold with a blinking caret
/// (y 289), and the 332px burst (y 430) breathing while listening. Pops
/// with the transcript when the speaker finishes (or the burst is tapped);
/// back cancels.
class AiVoiceScreen extends StatefulWidget {
  const AiVoiceScreen({super.key, this.input = const ScriptedVoiceInput()});

  final VoiceInput input;

  /// Silence after the last word before the transcript is sent.
  static const Duration finishDelay = Duration(milliseconds: 900);

  @override
  State<AiVoiceScreen> createState() => _AiVoiceScreenState();
}

class _AiVoiceScreenState extends State<AiVoiceScreen>
    with SingleTickerProviderStateMixin {
  StreamSubscription<VoiceTranscript>? _sub;
  VoiceTranscript _heard = const VoiceTranscript();
  Timer? _finish;
  bool _done = false;

  late final AnimationController _caret = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat();

  @override
  void initState() {
    super.initState();
    HapticFeedback.lightImpact();
    _sub = widget.input.listen().listen((t) {
      setState(() => _heard = t);
      if (t.isFinal) {
        _finish = Timer(AiVoiceScreen.finishDelay, _complete);
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _finish?.cancel();
    _caret.dispose();
    super.dispose();
  }

  void _complete() {
    if (_done || !mounted) return;
    _done = true;
    _sub?.cancel();
    _finish?.cancel();
    context.pop(_heard.text);
  }

  @override
  Widget build(BuildContext context) {
    final committed = _heard.committed;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  SizedBox(height: 24.h), // status 47 → pill 71
                  const _ListeningPill(),
                  SizedBox(height: 56.h), // pill end 109 → phrases 165
                  SizedBox(
                    width: 348.w,
                    height: 124.h, // 165 → live phrase 289
                    child: committed.isEmpty
                        ? null
                        : Text(
                            '"${committed.join(' ')}"',
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.aiVoice.copyWith(
                              color: AppColors.primary.withValues(alpha: 0.6),
                            ),
                          ),
                  ),
                  SizedBox(
                    width: 348.w,
                    child: Text.rich(
                      TextSpan(
                        text: _heard.live,
                        children: [
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: FadeTransition(
                              opacity: _caret.drive(
                                TweenSequence([
                                  TweenSequenceItem(
                                    tween: ConstantTween(1.0),
                                    weight: 1,
                                  ),
                                  TweenSequenceItem(
                                    tween: ConstantTween(0.0),
                                    weight: 1,
                                  ),
                                ]),
                              ),
                              child: Container(
                                margin: EdgeInsets.only(left: 6.w),
                                width: 1.5,
                                height: 36.h,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.aiVoice,
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 430.h,
              child: Center(
                child: Semantics(
                  button: true,
                  label: 'Done speaking',
                  child: GestureDetector(
                    onTap: _complete,
                    child: AiBurst(size: 332.w, breathing: !_heard.isFinal),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AiBottomFade(height: 112.h),
            ),
          ],
        ),
      ),
    );
  }
}

/// Figma: pill (there a 1px black-10% outline), 16/8 padding: sparkle
/// icon (20) + "AI Roomora is Listening...".
class _ListeningPill extends StatelessWidget {
  const _ListeningPill();

  @override
  Widget build(BuildContext context) {
    // Liquid glass in place of Figma's hairline outline; the lens's lit
    // rim draws the edge. Radius = half of the 20px icon + 2 x 8 padding.
    return GlassSurface(
      cornerRadius: (20.w + 16.h) / 2,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(AppAssets.aiSparkle, width: 20.w, height: 20.w),
            SizedBox(width: 4.w),
            Text(
              'AI Roomora is Listening...',
              style: AppTextStyles.aiListening,
            ),
          ],
        ),
      ),
    );
  }
}
