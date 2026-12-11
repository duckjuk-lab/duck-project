import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/brand_logos.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/session/session.dart';

/// 로그인 (시안 OnbLogin). 소셜 로그인은 인증 연동 때 붙이고, 지금은 누르면 로그인된 것으로 본다.
/// 로그인 뒤 갈 곳(온보딩 또는 홈)은 router 의 sessionRedirect 가 정한다.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void next() => ref.read(sessionProvider.notifier).logIn();

    return FlowScaffold(
      header: const SizedBox(height: _headerHeight),
      body: Column(
        children: [
          Container(
            width: _logoBoxSize,
            height: _logoBoxSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppRadius.logo),
            ),
            child: const Emoji(
              EmojiAsset.babyChick,
              size: _logoEmojiSize,
              semanticLabel: '더기',
            ),
          ),
          const SizedBox(height: AppSpace.s28),
          Text(
            '덕분에',
            style: AppText.of(
              AppFontSize.display1,
              weight: W.heavy,
              letterSpacingEm: -0.03,
            ),
          ),
          const SizedBox(height: AppSpace.s10),
          Text(
            '매일 출석하고 펫 키우면\n포인트가 쌓여요',
            textAlign: TextAlign.center,
            style: AppText.of(
              AppFontSize.subtitle,
              color: AppColors.sub,
              leading: AppLeading.relaxed,
            ),
          ),
        ],
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LoginButton(
            label: '카카오 로그인',
            color: AppColors.kakao,
            textColor: AppColors.kakaoLabel,
            logo: const KakaoSymbol(),
            onTap: next,
          ),
          const SizedBox(height: AppSpace.s10),
          _LoginButton(
            label: 'Google 계정으로 로그인',
            color: AppColors.surface,
            textColor: AppColors.ink,
            logo: const GoogleG(),
            border: Border.all(color: AppColors.googleBorder),
            onTap: next,
          ),
          const SizedBox(height: AppSpace.s18),
          Text(
            '만 14세 이상만 가입할 수 있어요',
            textAlign: TextAlign.center,
            style: AppText.of(AppFontSize.caption, color: AppColors.sub),
          ),
        ],
      ),
    );
  }
}

class _LoginButton extends StatelessWidget {
  const _LoginButton({
    required this.label,
    required this.color,
    required this.textColor,
    required this.logo,
    required this.onTap,
    this.border,
  });

  final String label;
  final Color color;
  final Color textColor;

  final Widget logo;
  final BoxBorder? border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      height: AppSize.buttonHeight,
      radius: AppRadius.button,
      color: color,
      border: border,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox.square(
            dimension: _brandLogoSize,
            child: Center(child: logo),
          ),
          const SizedBox(width: AppSpace.s8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: AppText.of(
                  AppFontSize.subtitle,
                  weight: W.bold,
                  color: textColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 로고 위 빈 헤더 높이
const _headerHeight = 100.0;

/// 로고 상자
const _logoBoxSize = 132.0;
const _logoEmojiSize = 104.0;

/// 로그인 버튼 안 회사 로고
const _brandLogoSize = 22.0;
