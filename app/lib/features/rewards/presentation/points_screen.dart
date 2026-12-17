import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/wallet.dart';

enum _Filter {
  all('전체'),
  earned('적립'),
  spent('사용');

  const _Filter(this.label);
  final String label;
}

/// 포인트 내역
class PointsScreen extends ConsumerStatefulWidget {
  const PointsScreen({super.key});

  @override
  ConsumerState<PointsScreen> createState() => _PointsScreenState();
}

class _PointsScreenState extends ConsumerState<PointsScreen> {
  var _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(walletProvider);
    final now = ref.watch(clockProvider)();
    final entries = wallet.history.where(
      (e) => switch (_filter) {
        _Filter.all => true,
        _Filter.earned => e.points > 0,
        _Filter.spent => e.points < 0,
      },
    );

    // 날짜별로 묶기 (최근 날짜가 위)
    final groups = <DateTime, List<PointEntry>>{};
    for (final e in entries) {
      groups
          .putIfAbsent(DateTime(e.at.year, e.at.month, e.at.day), () => [])
          .add(e);
    }

    String dayLabel(DateTime d) {
      final today = DateTime(now.year, now.month, now.day);
      final diff = today.difference(d).inDays;
      final base = '${d.month}월 ${d.day}일';
      return diff == 0
          ? '$base 오늘'
          : diff == 1
          ? '$base 어제'
          : base;
    }

    String time(DateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    return FlowScaffold(
      title: '포인트 내역',
      onLeading: () => context.closeFlow(AppRoutes.my),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s20,
              AppSpace.s8,
              AppSpace.s20,
              AppSpace.s20,
            ),
            child: Container(
              padding: const EdgeInsets.all(AppSpace.cardPad),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(AppRadius.cardLg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '내 포인트',
                    style: AppText.of(
                      AppFontSize.body,
                      weight: W.semibold,
                      color: AppColors.sub,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s2),
                  CountUpText(
                    value: wallet.points,
                    format: formatPoint,
                    style: AppText.of(AppFontSize.display2, weight: W.heavy),
                  ),
                  const SizedBox(height: AppSpace.s12),
                  Text(
                    '${now.month}월 적립 +${formatPoint(wallet.monthEarned)} · '
                    '사용 −${formatPoint(wallet.monthSpent)}',
                    style: AppText.of(
                      AppFontSize.label,
                      weight: W.semibold,
                      color: AppColors.sub,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // 곧 사라질 포인트는 맨 위에 고정하고 바로 바꾸러 가게 한다 (유효기간: 적립일부터 1년)
          if (wallet.hasExpiring)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s20,
                0,
                AppSpace.s20,
                AppSpace.s20,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.s16,
                  AppSpace.s14,
                  AppSpace.s12,
                  AppSpace.s14,
                ),
                decoration: BoxDecoration(
                  color: AppColors.wrongTint,
                  borderRadius: BorderRadius.circular(AppRadius.tile),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TitleSub(
                        title:
                            '${formatPoint(wallet.expiringPoints)}가 '
                            '${wallet.expiringOn!.month}월 ${wallet.expiringOn!.day}일에 사라져요',
                        sub: '포인트는 모은 날부터 1년 동안 쓸 수 있어요',
                        titleStyle: AppText.of(
                          AppFontSize.body,
                          weight: W.heavy,
                          color: AppColors.wrongText,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s8),
                    SmallPrimaryButton(
                      label: '소멸 전에 바꾸기',
                      onTap: () => context.push(AppRoutes.affordableProducts),
                    ),
                  ],
                ),
              ),
            ),
          ChoiceChipRow<_Filter>(
            values: _Filter.values,
            selected: _filter,
            label: (f) => f.label,
            onSelected: (f) => setState(() => _filter = f),
          ),
          if (groups.isEmpty)
            EmptyState(
              emoji: EmojiAsset.moneyBag,
              title: _filter == _Filter.spent ? '아직 쓴 포인트가 없어요' : '아직 내역이 없어요',
              message: _filter == _Filter.spent
                  ? '모은 포인트로 기프티콘을 바꿔 보세요'
                  : '출석·퀴즈·광고로 포인트를 모아 보세요',
              actionLabel: _filter == _Filter.spent ? '교환소 보기' : '포인트 모으러 가기',
              onAction: () => _filter == _Filter.spent
                  ? context.push(AppRoutes.products)
                  : context.go(AppRoutes.benefit),
            )
          else
            for (final g in groups.entries)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.s20,
                  AppSpace.s24,
                  AppSpace.s20,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      dayLabel(g.key),
                      style: AppText.of(
                        AppFontSize.label,
                        weight: W.bold,
                        color: AppColors.sub,
                      ),
                    ),
                    for (final e in g.value)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpace.s14,
                        ),
                        decoration: BoxDecoration(
                          border: e == g.value.last
                              ? null
                              : const Border(
                                  bottom: BorderSide(color: AppColors.line),
                                ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TitleSub(
                                title: e.title,
                                sub: e.detail == null
                                    ? time(e.at)
                                    : '${time(e.at)} · ${e.detail}',
                              ),
                            ),
                            Text(
                              e.points > 0
                                  ? '+${formatPoint(e.points)}'
                                  : '−${formatPoint(-e.points)}',
                              style: AppText.of(
                                AppFontSize.subtitle,
                                weight: W.heavy,
                                color: e.points > 0
                                    ? AppColors.primaryStrong
                                    : AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          const SizedBox(height: AppSpace.s40),
        ],
      ),
    );
  }
}
