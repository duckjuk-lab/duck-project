import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../design/flow_scaffold.dart';
import '../design/tokens.dart';

/// 전면 광고 자리 (룰렛 결과 뒤 하루 1회).
/// 광고 SDK 연동 전에는 닫을 수 있는 빈 화면만 보여 준다.
/// 운영 원칙: 앱 실행·탭 이동 때는 띄우지 않는다.
class InterstitialAdScreen extends StatelessWidget {
  const InterstitialAdScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      leading: FlowLeading.close,
      onLeading: () => context.closeFlow(),
      body: SizedBox(
        height: _placeholderHeight,
        child: Semantics(
          label: '광고',
          container: true,
          child: Center(
            child: Text(
              '광고',
              style: AppText.of(AppFontSize.title3, color: AppColors.sub),
            ),
          ),
        ),
      ),
    );
  }
}

/// 빈 광고 자리 높이
const _placeholderHeight = 480.0;
