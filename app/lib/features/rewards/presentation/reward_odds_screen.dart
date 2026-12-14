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
            if (roulette.changedToday) ...[
              Container(
                margin: const EdgeInsets.only(bottom: AppSpace.s8),
                padding: const EdgeInsets.all(AppSpace.s14),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(AppRadius.tile),
                ),
                child: TitleSub(
                  title: '오늘은 확률이 바뀌었어요',
                  sub: '오늘은 보상이 많이 나가서 확률을 잠깐 낮췄어요. 아래가 오늘 확률이에요.',
                  titleStyle: AppText.of(AppFontSize.body, weight: W.heavy),
                ),
              ),
            ],
            OddsTable(
              rows: [
                for (final o in roulette.odds)
                  (label: '${o.points}P', percent: o.percent),
              ],
            ),
            if (roulette.changedToday) ...[
              const SizedBox(height: AppSpace.s8),
              Text(
                '평소 확률: ${rouletteOdds.map((o) => '${o.points}P ${o.percent}%').join(' · ')}',
                style: AppText.of(AppFontSize.caption, color: AppColors.sub),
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
              '확률은 운영 상황에 따라 바뀔 수 있고, 바뀌면 공지로 알려드려요.',
              style: AppText.of(AppFontSize.caption, color: AppColors.sub),
            ),
          ],
        ),
      ),
    );
  }
}
