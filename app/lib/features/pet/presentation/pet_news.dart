import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/tokens.dart';
import '../../../core/korean.dart';
import '../../rewards/application/attendance.dart';
import '../application/pet.dart';

/// 오늘의 펫 소식: 펫이 먼저 거는 한 줄 (기획서 P0-4). 더기 말풍선(안내)과 달리 감정을 말한다.
class PetNews extends ConsumerWidget {
  const PetNews({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pet = ref.watch(petProvider);
    final streak = ref.watch(attendanceProvider.select((a) => a.streak));
    final now = ref.watch(clockProvider)();
    final line = petNewsLine(pet, streak: streak, now: now);
    return Semantics(
      label: '${pet.name}의 오늘 소식: $line',
      excludeSemantics: true,
      child: Row(
        children: [
          Emoji(pet.species.face, size: _newsFaceSize),
          const SizedBox(width: AppSpace.s8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s14,
                vertical: AppSpace.s10,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(AppRadius.bubbleTail),
                  topRight: Radius.circular(AppRadius.bubble),
                  bottomRight: Radius.circular(AppRadius.bubble),
                  bottomLeft: Radius.circular(AppRadius.bubble),
                ),
              ),
              child: Text(
                keepAll(line),
                style: AppText.of(AppFontSize.body, weight: W.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 펫 얼굴 크기
const _newsFaceSize = 32.0;
