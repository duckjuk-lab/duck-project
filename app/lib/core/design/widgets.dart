import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'app_icon.dart';
import 'emoji.dart';
import 'tokens.dart';
import '../korean.dart';

/// 누를 수 있는 영역. 배경·모서리를 가진 카드에 물결 효과를 준다.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.color = Colors.transparent,
    this.radius = 0,
    this.padding,
    this.height,
    this.width,
    this.border,
    this.semanticLabel,
    this.selected,
    this.scaleOnPress = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final double? height;
  final double? width;
  final BoxBorder? border;

  /// 화면 낭독기가 읽을 이름. 주면 안쪽 글자 대신 이것만 읽는다.
  final String? semanticLabel;

  /// 고르는 카드라면 선택 여부 (화면 낭독기가 '선택됨' 으로 읽는다)
  final bool? selected;

  /// 누르는 동안 살짝 작아진다 (카드·주 버튼용)
  final bool scaleOnPress;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(w.radius),
    );
    Widget content = Ink(
      height: w.height,
      width: w.width,
      padding: w.padding,
      decoration: BoxDecoration(
        color: w.color,
        borderRadius: BorderRadius.circular(w.radius),
        border: w.border,
      ),
      child: w.child,
    );
    content = Material(
      type: MaterialType.transparency,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: w.onTap,
        customBorder: shape,
        onHighlightChanged: w.scaleOnPress
            ? (v) => setState(() => _pressed = v)
            : null,
        child: content,
      ),
    );
    if (w.scaleOnPress) {
      content = AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: AppDuration.press,
        curve: Curves.easeOut,
        child: content,
      );
    }
    if (w.onTap == null) return content;
    // 보이는 크기가 48dp 보다 작아도 누르는 영역은 48dp 로 (Android 접근성 기준)
    if ((w.height ?? kMinTapSize) < kMinTapSize ||
        (w.width ?? kMinTapSize) < kMinTapSize) {
      content = TapTargetPadding(child: content);
    }
    // 화면 낭독기가 '버튼' 으로 읽도록 한 덩어리로 묶는다
    return Semantics(
      container: true,
      button: true,
      selected: w.selected,
      label: w.semanticLabel,
      excludeSemantics: w.semanticLabel != null,
      child: content,
    );
  }
}

/// 누를 수 있는 곳의 최소 크기 (Material·Android 접근성 기준)
const double kMinTapSize = 48;

/// 보이는 크기는 그대로 두고, 누를 수 있는 영역만 [minSize] 까지 넓힌다.
/// Material 버튼의 padded tap target 과 같은 방식.
class TapTargetPadding extends SingleChildRenderObjectWidget {
  const TapTargetPadding({
    super.key,
    super.child,
    this.minSize = const Size(kMinTapSize, kMinTapSize),
  });

  final Size minSize;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTapTargetPadding(minSize);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderTapTargetPadding).minSize = minSize;
  }
}

class _RenderTapTargetPadding extends RenderShiftedBox {
  _RenderTapTargetPadding(this._minSize) : super(null);

  Size _minSize;
  set minSize(Size value) {
    if (value == _minSize) return;
    _minSize = value;
    markNeedsLayout();
  }

  Size _sizeFor(Size childSize, BoxConstraints constraints) =>
      constraints.constrain(
        Size(
          math.max(childSize.width, _minSize.width),
          math.max(childSize.height, _minSize.height),
        ),
      );

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final c = child;
    if (c == null) return constraints.constrain(_minSize);
    return _sizeFor(c.getDryLayout(constraints), constraints);
  }

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.constrain(_minSize);
      return;
    }
    c.layout(constraints, parentUsesSize: true);
    size = _sizeFor(c.size, constraints);
    final data = c.parentData! as BoxParentData;
    data.offset = Alignment.center.alongOffset(size - c.size as Offset);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (super.hitTest(result, position: position)) return true;
    final c = child;
    if (c == null || !size.contains(position)) return false;
    // 넓힌 테두리를 누르면 가운데를 누른 것으로 본다
    final center = c.size.center(Offset.zero);
    return result.addWithRawTransform(
      transform: MatrixUtils.forceToPoint(center),
      position: center,
      hitTest: (result, position) => c.hitTest(result, position: center),
    );
  }
}

/// 물결 효과 없이 누를 수 있는 영역 (상품 타일 등).
/// 화면 낭독기가 버튼으로 읽고, 누르는 영역은 48dp 이상.
class PlainTap extends StatelessWidget {
  const PlainTap({super.key, required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      child: TapTargetPadding(
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: child,
        ),
      ),
    );
  }
}

/// 밑줄 친 글자 링크. 누르는 영역은 48dp 이상.
class TextLink extends StatelessWidget {
  const TextLink(
    this.label, {
    super.key,
    required this.onTap,
    this.fontSize = AppFontSize.label,
    this.color = AppColors.sub,
    this.weight = W.regular,
  });

  final String label;
  final VoidCallback onTap;
  final double fontSize;
  final Color color;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      child: TapTargetPadding(
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Text(
            label,
            style: AppText.of(fontSize, weight: weight, color: color).copyWith(
              decoration: TextDecoration.underline,
              decorationColor: color,
            ),
          ),
        ),
      ),
    );
  }
}

/// 아직 연결되지 않은 링크 (시안의 href="#")
void showComingSoon(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('준비 중이에요'), duration: _comingSoonDuration),
    );
}

/// 더기(병아리) 아바타 + 말풍선
class MascotBubble extends StatelessWidget {
  const MascotBubble({
    super.key,
    required this.message,
    this.bubbleColor = AppColors.surface,
  });

  final String message;
  final Color bubbleColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const MascotAvatar(),
        const SizedBox(width: AppSpace.s10),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s14,
              vertical: AppSpace.s10,
            ),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppRadius.bubble),
                topRight: Radius.circular(AppRadius.bubble),
                bottomRight: Radius.circular(AppRadius.bubble),
                bottomLeft: Radius.circular(AppRadius.bubbleTail),
              ),
            ),
            child: Text(
              keepAll(message),
              semanticsLabel: message,
              style: AppText.of(
                AppFontSize.body,
                weight: W.semibold,
                leading: AppLeading.normal,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class MascotAvatar extends StatelessWidget {
  const MascotAvatar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSize.avatar,
      height: AppSize.avatar,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.mascotTint,
        shape: BoxShape.circle,
      ),
      child: const Emoji(
        EmojiAsset.babyChick,
        size: _avatarEmojiSize,
        semanticLabel: '더기',
      ),
    );
  }
}

/// 화면 아래 고정 주 버튼 (한 화면에 하나)
class PrimaryCta extends StatelessWidget {
  const PrimaryCta({
    super.key,
    required this.label,
    required this.onPressed,
    this.caption,
    this.fontSize = AppFontSize.title4,
  });

  final String label;
  final String? caption;
  final VoidCallback? onPressed;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final button = Pressable(
      onTap: onPressed,
      height: AppSize.ctaHeight,
      width: double.infinity,
      radius: AppRadius.cta,
      scaleOnPress: true,
      color: enabled ? AppColors.primary : AppColors.bg,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s12,
        vertical: AppSpace.s4,
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppText.of(
                  fontSize,
                  weight: W.heavy,
                  color: enabled ? AppColors.onPrimary : AppColors.sub,
                ),
              ),
              if (caption != null)
                Text(
                  caption!,
                  style: AppText.of(
                    AppFontSize.caption2,
                    weight: W.bold,
                    color: AppColors.onPrimarySub,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (enabled) return button;
    return Semantics(
      container: true,
      button: true,
      enabled: false,
      child: button,
    );
  }
}

/// 주 버튼 아래 회색 글씨 버튼
class SubtleButton extends StatelessWidget {
  const SubtleButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onPressed,
      height: AppSize.buttonMd,
      radius: AppRadius.buttonSm,
      child: Center(
        child: Text(
          label,
          style: AppText.of(
            AppFontSize.bodyLarge,
            weight: W.bold,
            color: AppColors.sub,
          ),
        ),
      ),
    );
  }
}

/// 넓은 회색 버튼 (더보기)
class GrayWideButton extends StatelessWidget {
  const GrayWideButton({
    super.key,
    required this.label,
    required this.onTap,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback onTap;

  /// 같은 화면에 같은 글자 버튼이 여럿일 때 구분할 이름
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      height: AppSize.buttonHeight,
      radius: AppRadius.tile,
      color: AppColors.bg,
      semanticLabel: semanticLabel,
      child: Center(
        child: Text(
          label,
          style: AppText.of(AppFontSize.subtitle, weight: W.bold),
        ),
      ),
    );
  }
}

/// 작은 파란 버튼 (출석하기, 받기, 교환하기)
class SmallPrimaryButton extends StatelessWidget {
  const SmallPrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.height = 36,
    this.radius = AppRadius.chip,
    this.fontSize = AppFontSize.label,
    this.horizontalPadding = 14,
    this.muted = false,
  });

  final String label;
  final VoidCallback onTap;
  final double height;
  final double radius;
  final double fontSize;
  final double horizontalPadding;

  /// 회색 버튼 (지금 못 하거나 되돌리는 일: 조각 모자라요, 벗기)
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      height: height,
      radius: radius,
      color: muted ? AppColors.bg : AppColors.primary,
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Center(
        widthFactor: 1,
        child: Text(
          label,
          style: AppText.of(
            fontSize,
            // 흰 글자 명암비가 3:1 대인 밝은 브랜드색에서도 '큰 글자'(14 이상 굵게)로 판정되도록 w700
            weight: W.bold,
            color: muted ? AppColors.sub : AppColors.onPrimary,
          ),
        ),
      ),
    );
  }
}

/// 둥근 진행 막대
class ProgressBar extends StatelessWidget {
  const ProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.color = AppColors.primary,
    this.trackColor = AppColors.bg,
    this.width,
  });

  final double value;
  final double height;
  final Color color;
  final Color trackColor;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: trackColor,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value.clamp(0, 1).toDouble()),
          duration: _progressDuration,
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: v,
              child: AnimatedContainer(
                duration: _progressPopDuration,
                height: height,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 원형 진행률 (오늘 먹이)
class RingProgress extends StatelessWidget {
  const RingProgress({
    super.key,
    required this.value,
    required this.child,
    this.size = 64,
    this.strokeWidth = 7,
  });

  final double value;
  final Widget child;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value.clamp(0, 1).toDouble()),
        duration: _ringDuration,
        curve: Curves.easeOutCubic,
        builder: (context, v, child) =>
            CustomPaint(painter: _RingPainter(v, strokeWidth), child: child),
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.strokeWidth);

  final double value;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2 - 6; // 시안: r=26 (64 기준)
    final center = size.center(Offset.zero);
    final track = Paint()
      ..color = AppColors.bg
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final progress = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, track);
    if (value > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * value,
        false,
        progress,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.strokeWidth != strokeWidth;
}

/// 둥근 사각형 안에 이모지
class EmojiTile extends StatelessWidget {
  const EmojiTile({
    super.key,
    required this.emoji,
    required this.color,
    required this.size,
    required this.emojiSize,
    required this.radius,
  });

  final EmojiAsset emoji;
  final Color color;
  final double size;
  final double emojiSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Emoji(emoji, size: emojiSize),
    );
  }
}

/// 원 안에 이모지
class EmojiCircle extends StatelessWidget {
  const EmojiCircle({
    super.key,
    required this.emoji,
    required this.color,
    required this.size,
    required this.emojiSize,
  });

  final EmojiAsset emoji;
  final Color color;
  final double size;
  final double emojiSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Emoji(emoji, size: emojiSize),
    );
  }
}

/// 아래 구분선이 있는 목록 행
class DividedRow extends StatelessWidget {
  const DividedRow({
    super.key,
    required this.child,
    this.onTap,
    this.showDivider = true,
    this.padding = const EdgeInsets.symmetric(vertical: AppSpace.s14),
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool showDivider;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      padding: padding,
      border: showDivider
          ? const Border(bottom: BorderSide(color: AppColors.line))
          : null,
      child: child,
    );
  }
}

/// 제목 + 보조 글씨 두 줄
class TitleSub extends StatelessWidget {
  const TitleSub({
    super.key,
    required this.title,
    required this.sub,
    this.titleStyle,
    this.subStyle,
    this.gap = 2,
  });

  final String title;
  final String sub;
  final TextStyle? titleStyle;
  final TextStyle? subStyle;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style:
              titleStyle ?? AppText.of(AppFontSize.bodyLarge, weight: W.bold),
        ),
        SizedBox(height: gap),
        Text(
          sub,
          style:
              subStyle ?? AppText.of(AppFontSize.caption, color: AppColors.sub),
        ),
      ],
    );
  }
}

/// 섹션 제목 + 오른쪽 화살표
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.onTap});

  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppText.of(AppFontSize.title2, weight: W.heavy),
            ),
          ),
          const AppIcon(AppIconData.chevronRight, size: AppIconSize.lg),
        ],
      ),
    );
  }
}

/// 출석 도장 원 (도장 / 남은 날 / 7일째 선물)
enum StampState { done, upcoming, gift }

class AttendanceStamp extends StatelessWidget {
  const AttendanceStamp({
    super.key,
    required this.state,
    required this.size,
    this.upcomingLabel = '',
    this.upcomingFontWeight = W.heavy,
  });

  final StampState state;
  final double size;
  final String upcomingLabel;
  final FontWeight upcomingFontWeight;

  @override
  Widget build(BuildContext context) {
    final (color, child) = switch (state) {
      StampState.done => (
        AppColors.primaryTint,
        Semantics(
          label: '출석함',
          child: DuckFootStamp(size: size * 0.68),
        ) as Widget,
      ),
      StampState.upcoming => (
        AppColors.bg,
        Text(
          upcomingLabel,
          style: AppText.of(
            AppFontSize.caption,
            weight: upcomingFontWeight,
            color: AppColors.sub,
          ),
        ),
      ),
      StampState.gift => (
        AppColors.primary,
        Emoji(
          EmojiAsset.wrappedGift,
          size: size * 0.64,
          semanticLabel: '선물 상자',
        ),
      ),
    };
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: child,
    );
  }
}

/// 숫자에 천 단위 쉼표
String formatNumber(int value) {
  final s = value.abs().toString();
  final buf = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}

String formatPoint(int value) => '${formatNumber(value)}P';

/// 점선 테두리 상자 (시안의 border: dashed)
class DashedBorderBox extends StatelessWidget {
  const DashedBorderBox({
    super.key,
    required this.child,
    this.color = AppColors.dashed,
    this.radius = AppRadius.card,
    this.strokeWidth = 1.5,
    this.dash = 5,
    this.gap = 4,
  });

  final Widget child;
  final Color color;
  final double radius;
  final double strokeWidth;
  final double dash;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _DashedRRectPainter(
        color: color,
        radius: radius,
        strokeWidth: strokeWidth,
        dash: dash,
        gap: gap,
      ),
      child: child,
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
    required this.dash,
    required this.gap,
  });

  final Color color;
  final double radius;
  final double strokeWidth;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        inset,
        inset,
        size.width - strokeWidth,
        size.height - strokeWidth,
      ),
      Radius.circular(radius),
    );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    for (final metric in (Path()..addRRect(rrect)).computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) =>
      old.color != color || old.radius != radius;
}

/// 가로로 넘기는 목록에서 한 칸씩 멈추게 한다
class SnapScrollPhysics extends ScrollPhysics {
  const SnapScrollPhysics({required this.itemExtent, super.parent});

  final double itemExtent;

  @override
  SnapScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      SnapScrollPhysics(itemExtent: itemExtent, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    var page = position.pixels / itemExtent;
    if (velocity < -tolerance.velocity) {
      page -= 0.5;
    } else if (velocity > tolerance.velocity) {
      page += 0.5;
    }
    final target = (page.roundToDouble() * itemExtent).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target == position.pixels) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// 고르기 칩 한 줄 (전체 / 적립 / 사용 …). 선택은 진한 배경, 나머지는 테두리만.
class ChoiceChipRow<T> extends StatelessWidget {
  const ChoiceChipRow({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpace.s20),
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (final v in values) ...[
            Semantics(
              selected: v == selected,
              child: Pressable(
                onTap: () => onSelected(v),
                height: AppSize.chip,
                radius: AppRadius.pill,
                color: v == selected ? AppColors.ink : AppColors.surface,
                border: v == selected
                    ? null
                    : Border.all(color: AppColors.border),
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label(v),
                    style: AppText.of(
                      AppFontSize.label,
                      weight: W.bold,
                      color: v == selected ? AppColors.onFill : AppColors.ink,
                    ),
                  ),
                ),
              ),
            ),
            if (v != values.last) const SizedBox(width: AppSpace.s8),
          ],
        ],
      ),
    );
  }
}

/// '준비 중' 스낵바가 떠 있는 시간
const _comingSoonDuration = Duration(milliseconds: 1200);

/// 진행 바가 차는 시간
const _progressDuration = Duration(milliseconds: 500);

/// 진행 바 끝 표시가 나타나는 시간
const _progressPopDuration = Duration(milliseconds: 300);

/// 원형 진행이 차는 시간
const _ringDuration = Duration(milliseconds: 600);

/// 마스코트 원 안 병아리
const _avatarEmojiSize = 28.0;
