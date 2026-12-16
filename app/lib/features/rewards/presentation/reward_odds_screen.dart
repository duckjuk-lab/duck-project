import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/roulette.dart';
import 'odds_table.dart';

/// 보상 확률 보기. 랜덤 보상(광고 보너스·룰렛)의 확률과 고정 보상을 한곳에 모아 보여 준다.
class RewardOddsScreen extends ConsumerWidget {
  const RewardOddsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roulette = ref.watch(rouletteOddsProvider);
    Widget heading(String title, String sub) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s6),
      child: TitleSub(
        title: title,
        sub: sub,
        titleStyle: AppText.of(AppFontSize.subtitle, weight: W.heavy),
      ),
    );

    Widget fixed(String label, String value) => DividedRow(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppText.of(AppFontSize.body))),
          Text(value, style: AppText.of(AppFontSize.body, weight: W.bold)),
        ],
      ),
    );

    return FlowScaffold(
      title: '보상 확률',
      onLeading: () => context.closeFlow(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s20,
          AppSpace.s8,
          AppSpace.s20,
          AppSpace.s32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            heading('광고 보너스', '오늘의 미션 광고 1번마다, 먹이 $adFood개와 함께'),
            OddsTable(
              rows: [
                for (final o in adBonusOdds)
                  (label: o.label, percent: o.percent),
              ],
            ),
            const SizedBox(height: AppSpace.s32),
            heading('오늘의 룰렛', '오늘의 미션을 다 하면 무료 1번, 광고 보면 한 번 더'),
            OddsTable(
              rows: [
                for (final o in roulette.odds)
                  (label: '${o.points}P', percent: o.percent),
              ],
            ),
            if (roulette.upcoming case final change?) ...[
              const SizedBox(height: AppSpace.s8),
              Container(
                padding: const EdgeInsets.all(AppSpace.s14),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(AppRadius.tile),
                ),
                child: TitleSub(
                  title: oddsChangeLine(change.from),
                  sub:
                      '바뀐 뒤: ${change.odds.map((o) => '${o.points}P ${o.percent}%').join(' · ')}',
                  titleStyle: AppText.of(AppFontSize.body, weight: W.heavy),
                ),
              ),
            ],
            const SizedBox(height: AppSpace.s32),
            heading('정해진 보상', '확률 없이 늘 같아요'),
            fixed('출석', '${attendancePoints}P + 먹이 $attendanceFood개'),
            fixed(
              '$attendanceCycle일째 출석 상자',
              '${attendanceGiftPoints}P (광고 보면 2배)',
            ),
            fixed('퀴즈 정답', '${quizPoints}P + 먹이 $quizFood개'),
            const SizedBox(height: AppSpace.s16),
            Text(
              '확률은 자동으로 바뀌지 않아요. 바꿀 때는 3일 전에 공지로 알려드려요.',
              style: AppText.of(AppFontSize.caption, color: AppColors.sub),
            ),
          ],
        ),
      ),
    );
  }
}

/// 확률표의 변경 예고 한 줄 (확정안 3-11): `12월 20일부터 확률이 바뀌어요`
String oddsChangeLine(DateTime from) =>
    '${from.month}월 ${from.day}일부터 확률이 바뀌어요';
