import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'emoji.dart';
import 'tokens.dart';
import 'widgets.dart';

/// 화면 아래에 잠깐 뜨는 안내
void showToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: _snackBarDuration,
      ),
    );
}

/// 보상·먹이 주기처럼 손에 느낌이 필요한 순간
void rewardHaptic() => HapticFeedback.lightImpact();

/// 숫자가 이전 값에서 새 값으로 올라가며 바뀐다 (포인트, 먹이)
class CountUpText extends StatefulWidget {
  const CountUpText({
    super.key,
    required this.value,
    required this.format,
    required this.style,
    this.duration = _countUpDuration,
    this.begin,
  });

  /// 처음 보일 때 이 값부터 올라간다 (없으면 바로 [value])
  final int? begin;
  final int value;
  final String Function(int) format;
  final TextStyle style;
  final Duration duration;

  @override
  State<CountUpText> createState() => _CountUpTextState();
}

class _CountUpTextState extends State<CountUpText> {
  late int _from = widget.begin ?? widget.value;

  @override
  void didUpdateWidget(CountUpText old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _from = old.value;
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(widget.value),
      tween: Tween(begin: _from.toDouble(), end: widget.value.toDouble()),
      duration: _from == widget.value ? Duration.zero : widget.duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(
        widget.format(v.round()),
        style: widget.style,
        semanticsLabel: widget.format(widget.value),
      ),
    );
  }
}

/// 처음 나타날 때 통통 튀며 커진다 (보상 결과, 도장)
class PopIn extends StatelessWidget {
  const PopIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = _popInDuration,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final total = delay + duration;
    final start = total.inMilliseconds == 0
        ? 0.0
        : delay.inMilliseconds / total.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      builder: (context, t, child) {
        final local = start >= 1
            ? 1.0
            : ((t - start) / (1 - start)).clamp(0.0, 1.0);
        final scale = Curves.elasticOut.transform(local) * 0.4 + 0.6 * local;
        return Opacity(
          opacity: Curves.easeOut.transform(local),
          child: Transform.scale(scale: local == 0 ? 0.6 : scale, child: child),
        );
      },
      child: child,
    );
  }
}

/// 아래에서 살짝 올라오며 나타난다
class RiseIn extends StatelessWidget {
  const RiseIn({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    const duration = _riseInDuration;
    final total = delay + duration;
    final start = delay.inMilliseconds / total.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      builder: (context, t, child) {
        final local = Curves.easeOutCubic.transform(
          ((t - start) / (1 - start)).clamp(0.0, 1.0),
        );
        return Opacity(
          opacity: local,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - local)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// 공통 바텀시트 틀: 손잡이 + 내용 + 아래 버튼
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    // 탭 바 위로 덮이도록 루트 네비게이터에 띄운다
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.cardLg),
      ),
    ),
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpace.s20,
        AppSpace.s12,
        AppSpace.s20,
        AppSpace.s16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: _grabberWidth,
              height: _grabberHeight,
              decoration: BoxDecoration(
                color: AppColors.line,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s20),
          builder(context),
        ],
      ),
    ),
  );
}

/// 되돌리기 어려운 행동 전에 한 번 더 묻는다. 확인하면 true.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = '취소',
  Widget? leading,
}) async {
  final result = await showAppSheet<bool>(
    context,
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leading != null) ...[
          Center(child: leading),
          const SizedBox(height: AppSpace.s16),
        ],
        Text(
          title,
          style: AppText.of(
            AppFontSize.title3,
            weight: W.heavy,
            leading: AppLeading.tight,
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(
          message,
          style: AppText.of(
            AppFontSize.body,
            color: AppColors.sub,
            leading: AppLeading.normal,
          ),
        ),
        const SizedBox(height: AppSpace.s24),
        PrimaryCta(
          label: confirmLabel,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: AppSpace.s6),
        SubtleButton(
          label: cancelLabel,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// 목록이 비었을 때
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.emoji,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final EmojiAsset emoji;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s32,
        vertical: AppSpace.s48,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          EmojiCircle(
            emoji: emoji,
            color: AppColors.bg,
            size: _emptyArtSize,
            emojiSize: 60,
          ),
          const SizedBox(height: AppSpace.s20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppText.of(AppFontSize.title5, weight: W.heavy),
          ),
          if (message != null) ...[
            const SizedBox(height: AppSpace.s6),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: AppText.of(
                AppFontSize.body,
                color: AppColors.sub,
                leading: AppLeading.normal,
              ),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpace.s20),
            SmallPrimaryButton(
              label: actionLabel!,
              onTap: onAction!,
              height: AppSize.buttonSm,
              radius: AppRadius.button,
              fontSize: AppFontSize.body,
              horizontalPadding: 20,
            ),
          ],
        ],
      ),
    );
  }
}

/// [trigger] 값이 바뀔 때마다 한 번 통통 튄다 (먹이를 먹은 펫)
class Bounce extends StatefulWidget {
  const Bounce({super.key, required this.trigger, required this.child});

  final Object? trigger;
  final Widget child;

  @override
  State<Bounce> createState() => _BounceState();
}

class _BounceState extends State<Bounce> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: _bounceDuration);

  @override
  void didUpdateWidget(Bounce old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _c.value;
        final s = 1 + 0.12 * math.sin(math.pi * t) * (1 - t * 0.5);
        return Transform.scale(
          scale: s,
          alignment: Alignment.bottomCenter,
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// [active] 인 동안 몇 번만 살짝 커졌다 작아지며 눈길을 끈다 (배고플 때 먹이 주기 버튼).
/// 계속 깜빡이지 않고 [_nudgeTimes] 번만. 움직임 줄이기 설정이면 움직이지 않는다.
class Nudge extends StatefulWidget {
  const Nudge({super.key, required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<Nudge> createState() => _NudgeState();
}

class _NudgeState extends State<Nudge> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: _nudgeDuration * _nudgeTimes,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.active && !_c.isAnimating && _c.value == 0) _start();
  }

  @override
  void didUpdateWidget(Nudge old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _start();
  }

  void _start() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        // 0 → 1 을 [_nudgeTimes] 번의 파동으로
        final wave = math.sin(math.pi * (_c.value * _nudgeTimes % 1));
        return Transform.scale(scale: 1 + 0.06 * wave, child: child);
      },
      child: widget.child,
    );
  }
}

/// [trigger] 가 바뀔 때마다 [child] 가 위로 떠오르며 사라진다 (쓰다듬기 하트)
class FloatUp extends StatelessWidget {
  const FloatUp({super.key, required this.trigger, required this.child});

  /// 0 이면 보이지 않는다
  final int trigger;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (trigger == 0) return const SizedBox.shrink();
    return TweenAnimationBuilder<double>(
      key: ValueKey(trigger),
      tween: Tween(begin: 0, end: 1),
      duration: _floatUpDuration,
      builder: (context, t, child) => Opacity(
        opacity: (1 - t).clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, -_floatUpDistance * Curves.easeOut.transform(t)),
          child: Transform.scale(
            scale: 0.7 + 0.3 * math.min(1, t * 3),
            child: child,
          ),
        ),
      ),
      child: child,
    );
  }
}

/// [trigger] 가 바뀌면 [flash] 를 잠깐 보여주고 [normal] 로 돌아간다
class FlashText extends StatefulWidget {
  const FlashText({
    super.key,
    required this.trigger,
    required this.normal,
    required this.flash,
    required this.style,
  });

  final Object? trigger;
  final String normal;
  final String flash;
  final TextStyle style;

  @override
  State<FlashText> createState() => _FlashTextState();
}

class _FlashTextState extends State<FlashText> {
  Timer? _timer;
  bool _flashing = false;

  @override
  void didUpdateWidget(FlashText old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) {
      _timer?.cancel();
      setState(() => _flashing = true);
      _timer = Timer(_flashDuration, () {
        if (mounted) setState(() => _flashing = false);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _flashing ? widget.flash : widget.normal;
    return AnimatedSwitcher(
      duration: AppDuration.fast,
      transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
      child: Text(text, key: ValueKey(text), style: widget.style),
    );
  }
}

/// 화면이 처음 보일 때 진동 한 번 (보상 결과 화면)
class HapticOnShow extends StatefulWidget {
  const HapticOnShow({super.key, required this.child});

  final Widget child;

  @override
  State<HapticOnShow> createState() => _HapticOnShowState();
}

class _HapticOnShowState extends State<HapticOnShow> {
  @override
  void initState() {
    super.initState();
    rewardHaptic();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 스낵바가 떠 있는 시간
const _snackBarDuration = Duration(seconds: 2);

/// 숫자가 올라가는 시간
const _countUpDuration = Duration(milliseconds: 700);

/// 통통 튀며 나타나는 시간
const _popInDuration = Duration(milliseconds: 520);

/// 아래에서 떠오르는 시간
const _riseInDuration = Duration(milliseconds: 420);

/// 한 번 튀는 시간
const _bounceDuration = Duration(milliseconds: 450);

/// 눈길 끌기 한 번 시간과 횟수
const _nudgeDuration = Duration(milliseconds: 700);
const _nudgeTimes = 3;

/// 떠오르며 사라지는 시간과 거리
const _floatUpDuration = Duration(milliseconds: 900);
const _floatUpDistance = 44.0;

/// 바뀐 글자를 보여 주는 시간
const _flashDuration = Duration(milliseconds: 1600);

/// 시트 위 손잡이
const _grabberWidth = 40.0;
const _grabberHeight = 4.0;

/// 빈 화면 그림 원
const _emptyArtSize = 96.0;
