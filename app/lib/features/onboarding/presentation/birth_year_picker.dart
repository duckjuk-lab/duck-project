import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../core/clock.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/tokens.dart';
import '../application/age.dart';

/// 출생연도 고르기 시트. 고르면 그 연도, 닫으면 null.
Future<int?> pickBirthYear(BuildContext context, WidgetRef ref) {
  final years = birthYearChoices(ref.read(clockProvider)());
  return showAppSheet<int>(
    context,
    builder: (sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '출생연도를 골라 주세요',
          style: AppText.of(AppFontSize.title3, weight: W.heavy),
        ),
        const SizedBox(height: AppSpace.s6),
        Text(
          '나이에 맞는 미션만 보여 드리려고 연도만 받아요',
          style: AppText.of(AppFontSize.label, color: AppColors.sub),
        ),
        const SizedBox(height: AppSpace.s12),
        SizedBox(
          height: _listHeight,
          child: ListView.builder(
            itemCount: years.length,
            itemBuilder: (_, i) => Semantics(
              button: true,
              label: '${years[i]}년생',
              excludeSemantics: true,
              child: InkWell(
                onTap: () => Navigator.of(sheet).pop(years[i]),
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: kMinInteractiveDimension,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${years[i]}년',
                    style: AppText.of(AppFontSize.bodyLarge, weight: W.bold),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// 출생연도가 없는 기존 가입자에게 앱을 열 때 한 번 묻는다 (확정안 #11).
/// 답하기 전까지는 청소년으로 보고 금융·성인 미션을 숨긴다.
class BirthYearAsk extends ConsumerStatefulWidget {
  const BirthYearAsk({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<BirthYearAsk> createState() => _BirthYearAskState();
}

class _BirthYearAskState extends ConsumerState<BirthYearAsk> {
  bool _asked = false;

  Future<void> _ask() async {
    _asked = true;
    final year = await pickBirthYear(context, ref);
    if (year == null || !mounted) return;
    if (tooYoungToJoin(year, ref.read(clockProvider)())) {
      showToast(context, '만 14세부터 쓸 수 있어요');
      return;
    }
    try {
      await ref.read(birthYearProvider.notifier).set(year);
    } on PostgrestException {
      if (mounted) showToast(context, '저장하지 못했어요. 다음에 다시 물어볼게요');
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasServer = ref.watch(birthYearRepositoryProvider) != null;
    final remote = ref.watch(remoteBirthYearProvider);
    final missing =
        hasServer &&
        remote.hasValue &&
        remote.value == null &&
        ref.watch(birthYearProvider) == null;
    if (missing && !_asked) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_asked) _ask();
      });
    }
    return widget.child;
  }
}

/// 연도 목록 높이
const _listHeight = 320.0;
