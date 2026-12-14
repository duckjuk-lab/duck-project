import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/roulette.dart';

/// 룰렛. 오늘의 미션(광고 10회)을 다 하면 무료 1회, 더 돌리려면 광고.
class RouletteScreen extends ConsumerStatefulWidget {
  const RouletteScreen({super.key});

  @override
  ConsumerState<RouletteScreen> createState() => _RouletteScreenState();
}

class _RouletteScreenState extends ConsumerState<RouletteScreen>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: _spinDuration,
  );
  late Animation<double> _turn = const AlwaysStoppedAnimation(0);
  bool _spinning = false;
  int? _result;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _spin() async {
    final points = ref.read(rouletteProvider.notifier).spin();
    if (points == null) return;
    // 당첨 값과 같은 칸 중 하나에 멈춘다
    final slots = [
      for (var i = 0; i < rouletteSlots.length; i++)
        if (rouletteSlots[i] == points) i,
    ];
    final index = slots[math.Random().nextInt(slots.length)];
    final sweep = 2 * math.pi / rouletteSlots.length;
    final end = _spinTurns * 2 * math.pi - (index * sweep + sweep / 2);
    setState(() {
      _spinning = true;
      _result = null;
      _turn = Tween<double>(begin: 0, end: end).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
      );
    });
    await _controller.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _spinning = false;
      _result = points;
    });
    // 결과를 잠깐 보여 준 뒤, 하루 한 번 전면 광고
    await Future<void>.delayed(_interstitialDelay);
    if (!mounted) return;
    if (ref.read(rouletteProvider.notifier).takeInterstitial()) {
      unawaited(context.push(AppRoutes.interstitialAd));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(rouletteProvider);
    final oddsChanged = ref.watch(rouletteOddsProvider).changedToday;
    final hasFree = ref.watch(rouletteProvider.notifier).hasFreeSpin;
    final canSpin = hasFree || state.canSpinWithAd;
    final result = _result;

    final String label;
    if (_spinning) {
      label = '돌아가는 중…';
    } else if (hasFree) {
      label = '무료로 돌리기';
    } else if (state.canSpinWithAd) {
      label = '광고 보고 한 번 더 돌리기';
    } else {
      label = '오늘은 다 돌렸어요';
    }

    return FlowScaffold(
      leading: FlowLeading.close,
      onLeading: () => context.closeFlow(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s20,
          AppSpace.s8,
          AppSpace.s20,
          0,
        ),
        child: Column(
          children: [
            Semantics(
              header: true,
              child: Text(
                '오늘의 룰렛',
                style: AppText.of(AppFontSize.headline2, weight: W.heavy),
              ),
            ),
            const SizedBox(height: AppSpace.s6),
            Text(
              '오늘의 미션을 다 하면 한 번 무료, 가끔 ${rouletteJackpot}P가 나와요',
              textAlign: TextAlign.center,
              style: AppText.of(AppFontSize.body, color: AppColors.sub),
            ),
            if (oddsChanged) ...[
              const SizedBox(height: AppSpace.s12),
              Pressable(
                onTap: () => context.push(AppRoutes.rewardOdds),
                color: AppColors.primaryTint,
                radius: AppRadius.buttonSm,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s14,
                  vertical: AppSpace.s8,
                ),
                semanticLabel: '오늘은 확률이 바뀌었어요. 바뀐 확률 보기',
                child: Text(
                  '오늘은 확률이 바뀌었어요 · 바뀐 확률 보기',
                  style: AppText.of(
                    AppFontSize.label,
                    weight: W.heavy,
                    color: AppColors.primaryStrong,
                  ),
                ),
              ),
            ],
            SizedBox(height: oddsChanged ? AppSpace.s16 : AppSpace.s28),
            Semantics(
              label: '룰렛',
              image: true,
              child: SizedBox.square(
                dimension: _wheelSize,
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) =>
                          Transform.rotate(angle: _turn.value, child: child),
                      child: const CustomPaint(
                        size: Size.square(_wheelSize),
                        painter: _WheelPainter(),
                      ),
                    ),
                    const CustomPaint(
                      size: _pointerSize,
                      painter: _PointerPainter(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s24),
            if (result != null)
              PopIn(
                child: CountUpText(
                  begin: 0,
                  value: result,
                  format: (v) => '+${v}P',
                  style: AppText.of(
                    AppFontSize.display2,
                    weight: W.heavy,
                    color: result == rouletteJackpot
                        ? AppColors.primaryStrong
                        : AppColors.ink,
                  ),
                ),
              ),
          ],
        ),
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryCta(
            label: label,
            onPressed: canSpin && !_spinning ? _spin : null,
          ),
          const SizedBox(height: AppSpace.s4),
          TextLink('당첨 확률 보기', onTap: () => context.push(AppRoutes.rewardOdds)),
        ],
      ),
    );
  }
}

/// 칸 색 (그림용 파스텔을 돌려 쓰고, 큰 당첨 칸만 브랜드 연한 색)
const _slotColors = [
  AppColors.tileYellow,
  AppColors.tileSky,
  AppColors.tileMint,
  AppColors.tileLilac,
];

class _WheelPainter extends CustomPainter {
  const _WheelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweep = 2 * math.pi / rouletteSlots.length;
    final fill = Paint();
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppStroke.selected
      ..color = AppColors.surface;

    for (var i = 0; i < rouletteSlots.length; i++) {
      final start = -math.pi / 2 + i * sweep;
      final jackpot = rouletteSlots[i] == rouletteJackpot;
      fill.color = jackpot
          ? AppColors.primarySoft
          : _slotColors[i % _slotColors.length];
      canvas
        ..drawArc(rect, start, sweep, true, fill)
        ..drawArc(rect, start, sweep, true, edge);

      // 칸 가운데에 글자 (바깥쪽을 향하게)
      final text = TextPainter(
        text: TextSpan(
          text: '${rouletteSlots[i]}P',
          style: AppText.of(
            AppFontSize.title4,
            weight: W.heavy,
            color: jackpot ? AppColors.primaryStrong : AppColors.ink,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final mid = start + sweep / 2;
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(mid + math.pi / 2)
        ..translate(0, -radius * _labelRadius);
      text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
      canvas.restore();
    }
    canvas.drawCircle(center, radius, edge..color = AppColors.border);
  }

  @override
  bool shouldRepaint(_WheelPainter oldDelegate) => false;
}

/// 맨 위에서 아래를 가리키는 삼각형
class _PointerPainter extends CustomPainter {
  const _PointerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.ink);
  }

  @override
  bool shouldRepaint(_PointerPainter oldDelegate) => false;
}

/// 룰렛 판
const _wheelSize = 260.0;

/// 가운데에서 글자까지 (반지름 대비)
const _labelRadius = 0.68;

/// 위쪽 표시 삼각형
const _pointerSize = Size(22, 20);

/// 멈추기 전까지 도는 바퀴 수와 시간
const _spinTurns = 5;
const _spinDuration = Duration(milliseconds: 2800);

/// 결과를 보여 주고 전면 광고까지 기다리는 시간
const _interstitialDelay = Duration(milliseconds: 1500);
