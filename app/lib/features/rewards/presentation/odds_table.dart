import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';

/// 확률표 한 줄
typedef OddsRow = ({String label, int percent});

/// 보상 확률표 (광고 보너스·룰렛이 함께 쓴다)
class OddsTable extends StatelessWidget {
  const OddsTable({super.key, required this.rows});

  final List<OddsRow> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final o in rows)
          Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: _labelWidth,
                  child: Text(
                    o.label,
                    style: AppText.of(AppFontSize.body, weight: W.bold),
                  ),
                ),
                const SizedBox(width: AppSpace.s10),
                Expanded(child: ProgressBar(value: o.percent / 100)),
                const SizedBox(width: AppSpace.s10),
                SizedBox(
                  width: _percentWidth,
                  child: Text(
                    '${o.percent}%',
                    textAlign: TextAlign.right,
                    style: AppText.of(AppFontSize.body, weight: W.bold),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 확률표 칸 폭
const _labelWidth = 52.0;
const _percentWidth = 40.0;
