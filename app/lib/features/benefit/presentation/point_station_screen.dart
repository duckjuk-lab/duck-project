import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/offerwall.dart';
import 'offer_row.dart';
import 'offer_sheets.dart';

enum _Tab { offers, mine }

/// 포인트 충전소: 미션 목록(종류·정렬) + 내 참여 내역
class PointStationScreen extends ConsumerStatefulWidget {
  const PointStationScreen({super.key});

  @override
  ConsumerState<PointStationScreen> createState() => _PointStationScreenState();
}

class _PointStationScreenState extends ConsumerState<PointStationScreen> {
  var _tab = _Tab.offers;

  /// null 이면 전체
  OfferKind? _kind;
  var _sort = OfferSort.points;

  /// 찜한 미션만 보기
  var _savedOnly = false;

  Future<void> _pickSort() async {
    final picked = await showAppSheet<OfferSort>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('정렬', style: AppText.of(AppFontSize.title3, weight: W.heavy)),
          const SizedBox(height: AppSpace.s8),
          for (final s in OfferSort.values)
            DividedRow(
              onTap: () => Navigator.of(context).pop(s),
              showDivider: s != OfferSort.values.last,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.label,
                      style: AppText.of(
                        AppFontSize.bodyLarge,
                        weight: s == _sort ? W.heavy : W.regular,
                      ),
                    ),
                  ),
                  if (s == _sort)
                    const AppIcon(
                      AppIconData.check,
                      size: AppIconSize.lg,
                      color: AppColors.primaryStrong,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
    if (picked != null) setState(() => _sort = picked);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(offerwallProvider);
    final pendingCount = state.participations
        .where((p) => p.status == OfferStatus.pending)
        .length;

    return FlowScaffold(
      title: '포인트 충전소',
      onLeading: () => context.closeFlow(AppRoutes.benefit),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s20,
              AppSpace.s4,
              AppSpace.s20,
              AppSpace.s20,
            ),
            child: _Summary(
              points: collectablePoints(ref.watch(ageOffersProvider), state),
              pendingCount: pendingCount,
              onPending: () => setState(() => _tab = _Tab.mine),
            ),
          ),
          _Tabs(
            selected: _tab,
            mineCount: state.participations.length,
            onSelected: (t) => setState(() => _tab = t),
          ),
          const SizedBox(height: AppSpace.s16),
          switch (_tab) {
            _Tab.offers => _OfferList(
              kind: _kind,
              sort: _sort,
              savedOnly: _savedOnly,
              onKind: (k) => setState(() => _kind = k),
              onSort: _pickSort,
              onSavedOnly: () => setState(() => _savedOnly = !_savedOnly),
            ),
            _Tab.mine => const _MyParticipations(),
          },
        ],
      ),
    );
  }
}

/// 위: 지금 모을 수 있는 포인트 합계
class _Summary extends StatelessWidget {
  const _Summary({
    required this.points,
    required this.pendingCount,
    required this.onPending,
  });

  final int points;
  final int pendingCount;
  final VoidCallback onPending;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.cardPad),
      decoration: BoxDecoration(
        color: AppColors.inverse,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '지금 모을 수 있는 포인트',
            style: AppText.of(AppFontSize.label, color: AppColors.onInverseSub),
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            formatPoint(points),
            style: AppText.of(
              AppFontSize.display2,
              weight: W.heavy,
              color: AppColors.onPrimary,
              leading: AppLeading.display,
            ),
          ),
          if (pendingCount > 0) ...[
            const SizedBox(height: AppSpace.s12),
            Pressable(
              onTap: onPending,
              color: AppColors.inverseRaised,
              radius: AppRadius.pill,
              height: _pillHeight,
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
              child: Center(
                widthFactor: 1,
                child: Text(
                  '확인 중인 미션 $pendingCount건 보기',
                  style: AppText.of(
                    AppFontSize.caption,
                    weight: W.bold,
                    color: AppColors.onPrimary,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 미션 / 내 참여 탭
class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.selected,
    required this.mineCount,
    required this.onSelected,
  });

  final _Tab selected;
  final int mineCount;
  final ValueChanged<_Tab> onSelected;

  @override
  Widget build(BuildContext context) {
    Widget tab(_Tab t, String label) {
      final on = t == selected;
      return Expanded(
        child: Semantics(
          selected: on,
          child: Pressable(
            onTap: () => onSelected(t),
            height: AppSize.buttonMd,
            border: Border(
              bottom: BorderSide(
                color: on ? AppColors.ink : AppColors.line,
                width: on ? AppStroke.selected : 1,
              ),
            ),
            child: Center(
              child: Text(
                label,
                style: AppText.of(
                  AppFontSize.bodyLarge,
                  weight: on ? W.heavy : W.medium,
                  color: on ? AppColors.ink : AppColors.sub,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
      child: Row(
        children: [
          tab(_Tab.offers, '미션'),
          tab(_Tab.mine, mineCount > 0 ? '내 참여 $mineCount' : '내 참여'),
        ],
      ),
    );
  }
}

class _OfferList extends ConsumerWidget {
  const _OfferList({
    required this.kind,
    required this.sort,
    required this.savedOnly,
    required this.onKind,
    required this.onSort,
    required this.onSavedOnly,
  });

  final OfferKind? kind;
  final OfferSort sort;
  final bool savedOnly;
  final ValueChanged<OfferKind?> onKind;
  final VoidCallback onSort;
  final VoidCallback onSavedOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(offerwallProvider);
    final offers = visibleOffers(
      ref.watch(ageOffersProvider),
      state,
      kind: kind,
      sort: sort,
      savedOnly: savedOnly,
    );
    final savedCount = state.saved.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceChipRow<OfferKind?>(
          values: const [null, ...OfferKind.values],
          selected: kind,
          label: (k) => k?.label ?? '전체',
          onSelected: onKind,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s20,
            AppSpace.s8,
            AppSpace.s8,
            0,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '미션 ${offers.length}개',
                  style: AppText.of(AppFontSize.label, color: AppColors.sub),
                ),
              ),
              if (savedCount > 0 || savedOnly)
                Pressable(
                  onTap: onSavedOnly,
                  height: AppSize.buttonSm,
                  radius: AppRadius.buttonSm,
                  color: savedOnly
                      ? AppColors.affectionTint
                      : AppColors.surface,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
                  semanticLabel: '찜한 미션만 보기',
                  selected: savedOnly,
                  child: Text(
                    '찜 $savedCount',
                    style: AppText.of(
                      AppFontSize.label,
                      weight: W.bold,
                      color: savedOnly ? AppColors.affection : AppColors.ink,
                    ),
                  ),
                ),
              Pressable(
                onTap: onSort,
                height: AppSize.buttonSm,
                radius: AppRadius.buttonSm,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
                semanticLabel: '정렬: ${sort.label}',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      sort.label,
                      style: AppText.of(AppFontSize.label, weight: W.bold),
                    ),
                    const SizedBox(width: AppSpace.s2),
                    const AppIcon(
                      AppIconData.chevronRight,
                      size: AppIconSize.xs,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (offers.isEmpty)
          savedOnly
              ? const EmptyState(
                  emoji: EmojiAsset.babyChick,
                  title: '찜한 미션이 없어요',
                  message: '미션을 누르고 나중에 하기를 고르면 여기 모여요',
                )
              : const EmptyState(
                  emoji: EmojiAsset.babyChick,
                  title: '지금 참여할 미션이 없어요',
                  message: '새 미션은 매일 들어와요',
                )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: Column(
              children: [
                for (final (i, o) in offers.indexed)
                  OfferRow(offer: o, showDivider: i < offers.length - 1),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s20,
            AppSpace.s20,
            AppSpace.s20,
            AppSpace.s32,
          ),
          child: Text(
            '미션 확인은 광고 제휴사가 해요. 포인트가 안 들어오면 내 참여에서 확인을 요청할 수 있어요.',
            style: AppText.of(
              AppFontSize.caption,
              color: AppColors.sub,
              leading: AppLeading.normal,
            ),
          ),
        ),
      ],
    );
  }
}

/// 내 참여: 확인 중 / 받음 / 지급 안 됨, 미지급 확인 요청
class _MyParticipations extends ConsumerWidget {
  const _MyParticipations();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final participations = ref.watch(offerwallProvider).participations;
    final now = ref.watch(clockProvider)();

    if (participations.isEmpty) {
      return const EmptyState(
        emoji: EmojiAsset.babyChick,
        title: '아직 참여한 미션이 없어요',
        message: '미션에 참여하면 여기서 진행 상황을 볼 수 있어요',
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s20,
        0,
        AppSpace.s20,
        AppSpace.s32,
      ),
      child: Column(
        children: [
          for (final (i, p) in participations.indexed)
            _ParticipationRow(
              participation: p,
              canInquire: p.canInquire(now),
              showDivider: i < participations.length - 1,
            ),
        ],
      ),
    );
  }
}

class _ParticipationRow extends ConsumerWidget {
  const _ParticipationRow({
    required this.participation,
    required this.canInquire,
    required this.showDivider,
  });

  final OfferParticipation participation;
  final bool canInquire;
  final bool showDivider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = participation;
    final (badgeColor, badgeText) = switch (p.status) {
      OfferStatus.pending => (AppColors.primarySoft, AppColors.primaryStrong),
      OfferStatus.granted => (AppColors.rightTint, AppColors.rightText),
      OfferStatus.rejected => (AppColors.wrongTint, AppColors.wrongText),
    };
    final at = p.at;
    final time =
        '${at.month}월 ${at.day}일 ${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';

    Future<void> inquire() async {
      final sent = await showOfferInquiry(context, p);
      if (!sent) return;
      ref.read(offerwallProvider.notifier).inquire(p.offer.id);
      if (context.mounted) showToast(context, '확인을 요청했어요. 결과는 알림으로 알려 드려요');
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
      decoration: showDivider
          ? const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EmojiTile(
            emoji: p.offer.emoji,
            color: p.offer.tile,
            size: _mineTileSize,
            emojiSize: 28,
            radius: AppRadius.tileSm,
          ),
          const SizedBox(width: AppSpace.s14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.offer.title,
                  style: AppText.of(AppFontSize.bodyLarge, weight: W.semibold),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  time,
                  style: AppText.of(AppFontSize.caption, color: AppColors.sub),
                ),
                const SizedBox(height: AppSpace.s6),
                Wrap(
                  spacing: AppSpace.s6,
                  runSpacing: AppSpace.s4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OfferBadge(
                      label: p.status.label,
                      color: badgeColor,
                      textColor: badgeText,
                    ),
                    if (p.inquired) const OfferBadge(label: '확인 요청 중'),
                  ],
                ),
                if (canInquire)
                  Pressable(
                    onTap: inquire,
                    height: AppSize.buttonSm,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: 1,
                      child: Text(
                        '포인트가 안 들어왔어요',
                        style: AppText.of(
                          AppFontSize.label,
                          weight: W.bold,
                          color: AppColors.sub,
                        ).copyWith(decoration: TextDecoration.underline),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s8),
          Text(
            '${p.status == OfferStatus.granted ? '+' : ''}${formatPoint(p.offer.points)}',
            style: AppText.of(
              AppFontSize.bodyLarge,
              weight: W.heavy,
              color: p.status == OfferStatus.granted
                  ? AppColors.primaryStrong
                  : AppColors.placeholder,
            ),
          ),
        ],
      ),
    );
  }
}

/// 요약 카드의 '확인 중' 알약 높이 (누르는 영역은 48dp 로 넓어진다)
const _pillHeight = 32.0;

/// 내 참여 그림 타일
const _mineTileSize = 48.0;
