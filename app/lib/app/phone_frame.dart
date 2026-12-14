import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/design/tokens.dart';

/// 웹을 넓은 화면(PC)에서 열면 가운데에 폰 크기로 보여 준다.
/// 폰 브라우저나 앱에서는 아무것도 하지 않는다.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return child;
    final media = MediaQuery.of(context);
    final size = media.size;
    if (size.width <= _frameWidth + _margin * 2) return child;

    final height = size.height - _margin * 2 > _frameHeight
        ? _frameHeight
        : size.height - _margin * 2;
    return ColoredBox(
      color: AppColors.inverse,
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.artLg),
          child: SizedBox(
            width: _frameWidth,
            height: height,
            // 안쪽 화면이 폰 크기라고 알도록 크기·여백을 바꾼다
            child: MediaQuery(
              data: media.copyWith(
                size: Size(_frameWidth, height),
                padding: EdgeInsets.zero,
                viewPadding: EdgeInsets.zero,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// 시안 기준 폰 크기 (390 x 844)
const _frameWidth = 390.0;
const _frameHeight = 844.0;

/// 폰 틀 바깥 여백
const _margin = 24.0;
