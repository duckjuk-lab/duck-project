import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/roulette.dart';
import 'odds_table.dart';

/// 보상 확률 보기. 랜덤 보상(광고 보너스·룰렛)의 확률과 고정 보상을 한곳에 모아 보여 준다.
class RewardOddsScreen extends StatelessWidget {
  const RewardOddsScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                for (final o in rouletteOdds)
                  (label: '${o.points}P', percent: o.percent),
              ],
            ),
            const SizedBox(height: AppSpace.s32),
            heading('정해진 보상', '확률 없이 늘 같아요'),
            fixed('출석', '${attendancePoints}P + 먹이 $attendanceFood개'),
            fixed(
              '$attendanceCycle일째 출석 상자',
              '${attendanceGiftPoints}P (광고 보면 2배)',
            ),
            fixed('퀴즈 정답', '${quizPoints}P + 먹이 $quizFood개'),
            fixed('친구 초대 ($inviteAttendDays일 출석)', formatPoint(inviterPoints)),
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
