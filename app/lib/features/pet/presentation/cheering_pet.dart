import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_icon.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/tokens.dart';
import '../../../core/korean.dart';
import '../application/pet.dart';

/// 보상 받는 순간 펫이 함께 기뻐한다 (기획서 3-11 공통, #21).
/// 통통 세 번 뛰고 하트 세 개가 떠올랐다 사라진다. 그림이 생기면 기뻐하는 그림으로 바꾼다.
/// 움직임 줄이기를 켠 사람에게는 가만히 있는 얼굴과 하트만 보인다.
class CheeringPet extends StatefulWidget {
  const CheeringPet({
    super.key,
    required this.species,
    required this.name,
    this.size = _defaultSize,
  });

  final PetSpecies species;
  final String name;
  final double size;

  @override
  State<CheeringPet> createState() => _CheeringPetState();
}

class _CheeringPetState extends State<CheeringPet>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: _cheerDuration);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else if (!_c.isAnimating && _c.value == 0) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    // 펫은 제 크기만 차지하고, 하트는 그 위로 떠올랐다 사라진다 (자리를 밀지 않는다)
    return Semantics(
      label: '${josa(widget.name, '가', '이')} 기뻐해요',
      image: true,
      child: SizedBox.square(
        dimension: s,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            // 앞 60% 동안 세 번 뛴다
            final jumpT = math.min(1.0, t / 0.6);
            final hop = jumpT >= 1 ? 0.0 : math.sin(math.pi * (jumpT * 3 % 1));
            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                Transform.translate(
                  offset: Offset(0, -hop * s * 0.18),
                  child: Transform.scale(
                    scaleY: 1 - 0.06 * hop,
                    child: Emoji(widget.species.face, size: s),
                  ),
                ),
                for (var i = 0; i < 3; i++) _heart(i, t, s),
              ],
            );
          },
        ),
      ),
    );
  }

  /// 하트 하나: 조금씩 늦게 펫 위로 떠올라 사라진다
  Widget _heart(int i, double t, double s) {
    final h = math.max(_heartMin, s * 0.28);
    final start = 0.15 + i * 0.15;
    final local = ((t - start) / 0.55).clamp(0.0, 1.0);
    final visible = local > 0 && local < 1;
    return Positioned(
      bottom: s * (0.55 + 0.5 * Curves.easeOut.transform(local)),
      left: s / 2 + (i - 1) * s * 0.4 - h / 2,
      child: Opacity(
        opacity: visible ? 1 - local * 0.8 : 0,
        child: AppIcon(
          AppIconData.heart,
          size: h,
          color: AppColors.affection,
          filled: true,
        ),
      ),
    );
  }
}

const _defaultSize = 72.0;
const _heartMin = 14.0;
const _cheerDuration = Duration(milliseconds: 1600);
