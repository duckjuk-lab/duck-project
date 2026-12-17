import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../onboarding/application/onboarding.dart';
import '../../onboarding/application/real_pet.dart';
import '../application/our_pet.dart';

/// 반려동물 종류 → 얼굴 이모지
EmojiAsset ourPetFace(Guardian kind) => switch (kind) {
  Guardian.dog => EmojiAsset.dogFace,
  Guardian.cat => EmojiAsset.catFace,
  _ => EmojiAsset.teddyBear,
};

/// 우리 아이 사진 (없으면 종류 얼굴). 동그랗게.
class OurPetAvatar extends StatelessWidget {
  const OurPetAvatar({
    super.key,
    required this.kind,
    required this.photoPath,
    required this.size,
  });

  final Guardian kind;
  final String? photoPath;
  final double size;

  @override
  Widget build(BuildContext context) {
    final path = photoPath;
    if (path != null && File(path).existsSync()) {
      return ClipOval(
        child: Image.file(
          File(path),
          width: size,
          height: size,
          fit: BoxFit.cover,
          semanticLabel: '우리 아이 사진',
        ),
      );
    }
    return EmojiCircle(
      emoji: ourPetFace(kind),
      color: AppColors.primarySoft,
      size: size,
      emojiSize: size * 0.6,
    );
  }
}

/// 우리 아이 등록·고치기: 종류, 이름, 생일, 사진 (기획서 3-10)
class OurPetScreen extends ConsumerStatefulWidget {
  const OurPetScreen({super.key});

  @override
  ConsumerState<OurPetScreen> createState() => _OurPetScreenState();
}

class _OurPetScreenState extends ConsumerState<OurPetScreen> {
  late Guardian _kind;
  late final TextEditingController _name;
  int? _month;
  int? _day;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final pet = ref.read(realPetProvider);
    final extra = ref.read(ourPetProvider);
    _kind = pet?.hasPet ?? false ? pet!.kind : Guardian.dog;
    _name = TextEditingController(text: pet?.name ?? '');
    _month = extra.birthMonth;
    _day = extra.birthDay;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickBirthday() async {
    final now = ref.read(clockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year, _month ?? now.month, _day ?? now.day),
      firstDate: DateTime(now.year - 30),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: '생일 (월·일만 써요)',
    );
    if (picked != null) {
      setState(() {
        _month = picked.month;
        _day = picked.day;
      });
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final name = _name.text.trim();
    try {
      await ref
          .read(realPetProvider.notifier)
          .save(RealPet(_kind, name: name.isEmpty ? null : name));
      final extra = ref.read(ourPetProvider);
      await ref
          .read(ourPetProvider.notifier)
          .update(
            OurPetExtra(
              photoPath: extra.photoPath,
              birthMonth: _month,
              birthDay: _day,
            ),
          );
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        showToast(context, '저장하지 못했어요. 잠시 뒤 다시 해 주세요');
      }
      return;
    }
    if (!mounted) return;
    showToast(context, '우리 아이를 등록했어요');
    context.closeFlow(AppRoutes.my);
  }

  @override
  Widget build(BuildContext context) {
    final extra = ref.watch(ourPetProvider);
    final kinds = Guardian.values.where((g) => g != Guardian.none).toList();

    return FlowScaffold(
      title: '우리 아이',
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
            Center(
              child: OurPetAvatar(
                kind: _kind,
                photoPath: extra.photoPath,
                size: _avatarSize,
              ),
            ),
            const SizedBox(height: AppSpace.s10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextLink(
                  extra.photoPath == null ? '사진 고르기' : '사진 바꾸기',
                  onTap: () => ref.read(ourPetProvider.notifier).pickPhoto(),
                ),
                if (extra.photoPath != null) ...[
                  const SizedBox(width: AppSpace.s12),
                  TextLink(
                    '사진 빼기',
                    onTap: () => ref
                        .read(ourPetProvider.notifier)
                        .update(
                          OurPetExtra(
                            birthMonth: extra.birthMonth,
                            birthDay: extra.birthDay,
                          ),
                        ),
                  ),
                ],
              ],
            ),
            Text(
              '사진은 이 휴대폰에만 저장해요',
              textAlign: TextAlign.center,
              style: AppText.of(AppFontSize.caption, color: AppColors.sub),
            ),
            const SizedBox(height: AppSpace.s24),
            Text(
              '어떤 아이인가요?',
              style: AppText.of(AppFontSize.subtitle, weight: W.heavy),
            ),
            const SizedBox(height: AppSpace.s10),
            ChoiceChipRow<Guardian>(
              values: kinds,
              selected: _kind,
              label: (g) => switch (g) {
                Guardian.dog => '강아지',
                Guardian.cat => '고양이',
                _ => '다른 동물',
              },
              onSelected: (g) => setState(() => _kind = g),
              padding: EdgeInsets.zero,
            ),
            const SizedBox(height: AppSpace.s24),
            Text(
              '이름 (선택)',
              style: AppText.of(AppFontSize.subtitle, weight: W.heavy),
            ),
            const SizedBox(height: AppSpace.s10),
            TextField(
              controller: _name,
              maxLength: realPetNameMax,
              style: AppText.of(AppFontSize.body),
              decoration: InputDecoration(
                hintText: '우리 아이 이름',
                hintStyle: AppText.of(AppFontSize.body, color: AppColors.sub),
                filled: true,
                fillColor: AppColors.bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.cardSm),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s12),
            Text(
              '생일 (선택)',
              style: AppText.of(AppFontSize.subtitle, weight: W.heavy),
            ),
            const SizedBox(height: AppSpace.s10),
            Pressable(
              onTap: _pickBirthday,
              height: AppSize.listRow,
              radius: AppRadius.cardSm,
              color: AppColors.bg,
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _month == null ? '생일 고르기' : '$_month월 $_day일',
                      style: AppText.of(AppFontSize.body, weight: W.semibold),
                    ),
                  ),
                  Text(
                    '생일이 오면 챙겨 드려요',
                    style: AppText.of(
                      AppFontSize.caption,
                      color: AppColors.sub,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottom: PrimaryCta(label: '저장하기', onPressed: _saving ? null : _save),
    );
  }
}

const _avatarSize = 96.0;
