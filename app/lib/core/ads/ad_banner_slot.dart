import 'package:flutter/widgets.dart';

import '../design/tokens.dart';

/// AdMob 배너 자리 (혜택·MY 화면 하단 한 자리만).
/// 광고 SDK 연동 전에는 같은 크기의 빈 자리만 보여 준다.
class AdBannerSlot extends StatelessWidget {
  const AdBannerSlot({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '광고',
      container: true,
      child: Container(
        height: _bannerHeight,
        alignment: Alignment.center,
        color: AppColors.bg,
        child: Text(
          '광고',
          style: AppText.of(AppFontSize.caption, color: AppColors.sub),
        ),
      ),
    );
  }
}

/// AdMob 표준 배너 높이 (320x50)
const _bannerHeight = 50.0;
