import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../application/pet.dart';
import '../application/pet_dex.dart';
import '../../onboarding/presentation/onboarding_widgets.dart';

/// 도감: 다 키운 펫 모아 보기 (기획서 3-10 도감 입구)
class PetDexScreen extends ConsumerWidget {
  const PetDexScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dex = ref.watch(petDexProvider);
    final pet = ref.watch(petProvider);

    return FlowScaffold(
      title: '도감',
      onLeading: () => context.closeFlow(AppRoutes.my),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s20,
          AppSpace.s12,
          AppSpace.s20,
          AppSpace.s24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              dex.isEmpty ? '아직 졸업한 친구가 없어요' : '다 키운 친구 ${dex.length}마리',
              style: AppText.of(AppFontSize.title3, weight: W.heavy),
            ),
            const SizedBox(height: AppSpace.s4),
            Text(
              dex.isEmpty
                  ? '${josa(pet.name, '가', '이')} 다 자라면 여기에 졸업 사진이 남아요'
                  : '다 키운 친구는 도감에 졸업 사진으로 남아요',
              style: AppText.of(AppFontSize.body, color: AppColors.sub),
            ),
            const SizedBox(height: AppSpace.s20),
            Row(
              children: [
                for (final s in PetSpecies.values) ...[
                  Expanded(
                    child: _SpeciesSlot(
                      species: s,
                      graduated: dex.where((g) => g.species == s).length,
                      raising: pet.species == s && !pet.grown,
                    ),
                  ),
                  if (s != PetSpecies.values.last)
                    const SizedBox(width: AppSpace.s10),
                ],
              ],
            ),
            if (dex.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s28),
              Text(
                '졸업 사진',
                style: AppText.of(AppFontSize.subtitle, weight: W.heavy),
              ),
              const SizedBox(height: AppSpace.s10),
              for (final g in dex) _GraduateRow(pet: g),
            ],
          ],
        ),
      ),
    );
  }
}

/// 종마다 한 칸: 졸업 횟수 / 키우는 중 / 아직 못 만남
class _SpeciesSlot extends StatelessWidget {
  const _SpeciesSlot({
    required this.species,
    required this.graduated,
    required this.raising,
  });

  final PetSpecies species;
  final int graduated;
  final bool raising;

  @override
  Widget build(BuildContext context) {
    final met = graduated > 0 || raising;
    final status = graduated > 0
        ? '$graduated번 졸업'
        : raising
        ? '키우는 중'
        : '아직 못 만났어요';
    return Semantics(
      container: true,
      label: '${species.label}, $status',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
        decoration: BoxDecoration(
          color: graduated > 0 ? AppColors.primaryTint : AppColors.bg,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Column(
          children: [
            Opacity(
              opacity: met ? 1 : 0.25,
              child: Emoji(species.face, size: _slotEmojiSize),
            ),
            const SizedBox(height: AppSpace.s6),
            Text(
              met ? species.petName : '?',
              style: AppText.of(AppFontSize.body, weight: W.heavy),
            ),
            const SizedBox(height: AppSpace.s2),
            Text(
              status,
              style: AppText.of(
                AppFontSize.caption,
                color: graduated > 0 ? AppColors.primaryStrong : AppColors.sub,
                weight: graduated > 0 ? W.bold : W.regular,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GraduateRow extends StatelessWidget {
  const _GraduateRow({required this.pet});

  final GraduatedPet pet;

  @override
  Widget build(BuildContext context) {
    final d = pet.graduatedAt;
    final days = pet.days;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
      child: Row(
        children: [
          EmojiCircle(
            emoji: pet.species.face,
            color: AppColors.primarySoft,
            size: AppSize.listThumb,
            emojiSize: 40,
          ),
          const SizedBox(width: AppSpace.s14),
          Expanded(
            child: TitleSub(
              title: '${pet.name} · ${d.year}년 ${d.month}월 ${d.day}일 졸업',
              sub: [
                if (days != null) '함께한 지 $days일',
                pet.affectionTitle,
              ].join(' · '),
              titleStyle: AppText.of(AppFontSize.subtitle, weight: W.bold),
              gap: AppSpace.s2,
            ),
          ),
        ],
      ),
    );
  }
}

const _slotEmojiSize = 48.0;

/// 다음 친구 고르기 (다 키운 뒤)
class NextPetScreen extends ConsumerStatefulWidget {
  const NextPetScreen({super.key});

  @override
  ConsumerState<NextPetScreen> createState() => _NextPetScreenState();
}

class _NextPetScreenState extends ConsumerState<NextPetScreen> {
  PetSpecies? _picked;

  @override
  Widget build(BuildContext context) {
    final pet = ref.watch(petProvider);
    final picked = _picked;

    return FlowScaffold(
      title: '다음 친구',
      onLeading: () => context.closeFlow(AppRoutes.pet),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s20,
          AppSpace.s20,
          AppSpace.s20,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              pet.grown
                  ? '${josa(pet.name, '는', '은')} 도감에 졸업 사진으로 남아요.\n다음엔 누구를 키울까요?'
                  : '${josa(pet.name, '를', '을')} 다 키우면 다음 친구를 데려올 수 있어요',
              style: AppText.of(
                AppFontSize.title3,
                weight: W.heavy,
                leading: AppLeading.tight,
              ),
            ),
            const SizedBox(height: AppSpace.s24),
            Row(
              children: [
                for (final s in PetSpecies.values) ...[
                  Expanded(
                    child: Pressable(
                      onTap: () => setState(() => _picked = s),
                      radius: AppRadius.card,
                      color: s == picked ? AppColors.primaryTint : AppColors.bg,
                      border: selectedBorder(s == picked),
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpace.s16,
                      ),
                      semanticLabel: '${s.label} ${s.petName}',
                      selected: s == picked,
                      child: Column(
                        children: [
                          Emoji(s.face, size: _slotEmojiSize),
                          const SizedBox(height: AppSpace.s6),
                          Text(
                            s.petName,
                            style: AppText.of(
                              AppFontSize.body,
                              weight: W.heavy,
                            ),
                          ),
                          Text(
                            s.label,
                            style: AppText.of(
                              AppFontSize.caption,
                              color: AppColors.sub,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (s != PetSpecies.values.last)
                    const SizedBox(width: AppSpace.s10),
                ],
              ],
            ),
          ],
        ),
      ),
      bottom: PrimaryCta(
        label: picked == null
            ? '친구를 골라 주세요'
            : '${josa(picked.petName, '를', '을')} 데려올게요',
        onPressed: picked == null || !pet.grown
            ? null
            : () {
                ref.read(petDexProvider.notifier).startNext(picked);
                showToast(
                  context,
                  '${josa(picked.petName, '가', '이')} 왔어요. 잘 부탁해요!',
                );
                context.go(AppRoutes.pet);
              },
      ),
    );
  }
}
