import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/ads.dart';
import '../application/mission_box.dart';
import '../application/rewarded_ad.dart';
import 'watch_ad.dart';
import '../data/attendance_repository.dart';

/// 상자 하나 열기: 광고를 끝까지 보면 열고 보상을 보여 준다.
/// 상자 광고는 간식 광고 한도·대기와 따로다 (mission_box.dart).
Future<void> openMissionBox(
  BuildContext context,
  WidgetRef ref,
  BoxSource source,
) async {
  final boxes = ref.read(missionBoxProvider.notifier);
  if (!await playRewardedAd(context, ref)) return;
  final bonus = boxes.open(source);
  if (bonus == null || !context.mounted) return;
  rewardHaptic();
  showToast(context, '${source.boxName}에서 먹이 $adFood개와 ${bonus}P가 나왔어요');
}

/// 미션을 하면 바로 묻는다: `출석 상자가 도착했어요` + 광고 보고 열기 / 나중에 열기
Future<void> showBoxArrived(
  BuildContext context,
  WidgetRef ref,
  BoxSource source,
) async {
  final open = await showConfirmSheet(
    context,
    leading: const Emoji(EmojiAsset.wrappedGift, size: _arrivedArtSize),
    title: '${source.boxName}가 도착했어요',
    message: '광고를 보면 먹이 $adFood개와 1~10P가 들어 있어요. 안 연 상자는 오늘 자정까지 보관해요',
    confirmLabel: adLabel('열기'),
    cancelLabel: '나중에 열기',
  );
  if (open && context.mounted) await openMissionBox(context, ref, source);
}

/// 오늘 받은 상자 목록 (`열지 않은 상자 n` 배지를 누르면)
Future<void> showBoxList(BuildContext context) {
  return showAppSheet<void>(context, builder: (_) => const _BoxList());
}

class _BoxList extends ConsumerWidget {
  const _BoxList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final earned = ref.watch(earnedBoxesProvider);
    final opened = ref.watch(openedBoxesProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '오늘 받은 미션 상자',
          style: AppText.of(AppFontSize.title3, weight: W.heavy),
        ),
        const SizedBox(height: AppSpace.s6),
        Text(
          '출석·밥 시간·퀴즈를 하면 상자가 와요. 안 연 상자는 오늘 자정까지 보관해요',
          style: AppText.of(AppFontSize.label, color: AppColors.sub),
        ),
        const SizedBox(height: AppSpace.s12),
        for (final b in earned)
          Container(
            constraints: const BoxConstraints(minHeight: kMinTapSize),
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                const Emoji(EmojiAsset.wrappedGift, size: _rowArtSize),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: TitleSub(
                    title: b.boxName,
                    sub: opened.contains(b) ? '열었어요' : '먹이 $adFood개 + 1~10P',
                  ),
                ),
                if (!opened.contains(b))
                  SmallPrimaryButton(
                    label: '열기 · $adLengthSeconds초',
                    onTap: () => openMissionBox(context, ref, b),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// `열지 않은 상자 2` 배지. 안 연 상자가 없으면 그리지 않는다.
class MissionBoxBadge extends ConsumerWidget {
  const MissionBoxBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unopenedBoxesProvider).length;
    if (count == 0) return const SizedBox.shrink();
    final label = '열지 않은 상자 $count';
    // 카드 안에 있어도 따로 누를 수 있게 (카드 버튼에 합쳐지지 않게)
    return Semantics(
      container: true,
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showBoxList(context),
        child: Container(
          constraints: const BoxConstraints(minHeight: _badgeHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Text(
            label,
            style: AppText.of(
              AppFontSize.label,
              weight: W.bold,
              color: AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

/// 미션을 해서 상자가 새로 생기면 탭 화면으로 돌아왔을 때 "도착했어요"를 띄운다.
/// 출석 보상·퀴즈 결과 화면 위에는 띄우지 않고, 그 화면을 닫은 뒤에 띄운다.
class MissionBoxArrival extends ConsumerStatefulWidget {
  const MissionBoxArrival({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<MissionBoxArrival> createState() => _MissionBoxArrivalState();
}

class _MissionBoxArrivalState extends ConsumerState<MissionBoxArrival> {
  /// 이미 알린 상자 (앱을 켤 때 있던 상자는 알리지 않는다)
  late final Set<BoxSource> _seen;

  /// 서버 출석 기록을 다 읽었는지. 읽기 전에 생긴 상자는 이미 있던 상자라 알리지 않는다
  /// (앱을 켤 때마다 출석 상자 시트가 뜨지 않게).
  bool get _loaded =>
      ref.read(attendanceRepositoryProvider) == null ||
      !ref.read(remoteAttendanceProvider).isLoading;
  late bool _wasLoaded;

  @override
  void initState() {
    super.initState();
    _seen = {...ref.read(earnedBoxesProvider)};
    _wasLoaded = _loaded;
  }

  final _queue = <BoxSource>[];
  bool _showing = false;

  Future<void> _showNext() async {
    if (_showing || _queue.isEmpty || !mounted) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _showing = true;
    final source = _queue.removeAt(0);
    if (!ref.read(unopenedBoxesProvider).contains(source)) {
      _showing = false;
      return _showNext();
    }
    await showBoxArrived(context, ref, source);
    _showing = false;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // 서버 기록이 도착한 프레임이 끝난 뒤부터 새 상자를 알린다
    ref.listen(remoteAttendanceProvider, (_, next) {
      if (next.isLoading) return;
      WidgetsBinding.instance.addPostFrameCallback((_) => _wasLoaded = true);
    });
    ref.listen(earnedBoxesProvider, (_, next) {
      final settled = _wasLoaded;
      _wasLoaded = _loaded;
      if (!settled) {
        _seen.addAll(next);
        return;
      }
      final fresh = next.where((b) => !_seen.contains(b)).toList();
      if (fresh.isEmpty) return;
      _seen.addAll(fresh);
      _queue.addAll(fresh);
      setState(() {});
    });
    // 다른 화면이 위에 있다가 닫히면 다시 그려지면서 기다리던 상자를 알린다
    final current = ModalRoute.of(context)?.isCurrent ?? true;
    if (current && _queue.isNotEmpty && !_showing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showNext());
    }
    return widget.child;
  }
}

/// 상자 그림
const _arrivedArtSize = 64.0;
const _rowArtSize = 32.0;

/// 배지 높이
const _badgeHeight = 28.0;
