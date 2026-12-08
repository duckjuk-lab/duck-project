import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../../pet/application/pet.dart';
import '../../rewards/application/attendance.dart';

/// 첫 출석 보상 (시안 OnbFirstPoint, 4/4)
class FirstPointScreen extends ConsumerWidget {
  const FirstPointScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pet = ref.watch(petProvider);

    return FlowScaffold(
      header: const SizedBox(height: 72),
      body: Column(
        children: [
          Container(
            width: 200,
            height: 176,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(32),
            ),
            child: Emoji(pet.species.face, size: 168, semanticLabel: pet.name),
          ),
          const SizedBox(height: 28),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.rotate(
                angle: -10 * math.pi / 180,
                child: const DuckFootStamp(size: 22),
              ),
              const SizedBox(width: 6),
              Text(
                '첫 출석 완료',
                style: AppText.of(
                  16,
                  weight: W.bold,
                  color: AppColors.primaryStrong,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${josa(pet.name, '를', '을')} 만났어요\n${attendancePoints}P를 드릴게요',
            textAlign: TextAlign.center,
            style: AppText.of(30, weight: W.heavy, lineHeight: 40),
          ),
          const SizedBox(height: 10),
          Text(
            '내일도 오면 발자국이 하나 더 찍혀요',
            style: AppText.of(16, color: AppColors.sub),
          ),
          const SizedBox(height: 28),
          const MascotBubble(
            message: '매일 같이 키워요, 꽥!',
            bubbleColor: AppColors.bg,
          ),
        ],
      ),
      bottom: PrimaryCta(
        label: '시작하기',
        onPressed: () => context.go(AppRoutes.home),
      ),
    );
  }
}
