import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';

/// 로그인 (시안 OnbLogin). 소셜 로그인은 인증 연동 때 붙이고, 지금은 약관 화면으로 넘어간다.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void next() => context.push(AppRoutes.terms);

    return FlowScaffold(
      header: const SizedBox(height: 100),
      body: Column(
        children: [
          Container(
            width: 132,
            height: 132,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(36),
            ),
            child: const Emoji(
              EmojiAsset.babyChick,
              size: 104,
              semanticLabel: '더기',
            ),
          ),
          const SizedBox(height: 28),
          Text(
            '덕분에',
            style: AppText.of(34, weight: W.heavy, letterSpacingEm: -0.03),
          ),
          const SizedBox(height: 10),
          Text(
            '매일 출석하고 펫 키우면\n포인트가 쌓여요',
            textAlign: TextAlign.center,
            style: AppText.of(17, color: AppColors.sub, lineHeight: 26),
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
            textColor: const Color(0xD9000000),
            logoBorder: const Color(0x66000000),
            onTap: next,
          ),
          const SizedBox(height: 10),
          _LoginButton(
            label: 'Google 계정으로 로그인',
            color: AppColors.surface,
            textColor: AppColors.ink,
            logoBorder: AppColors.chevron,
            border: Border.all(color: const Color(0xFFDADADA)),
            onTap: next,
          ),
          const SizedBox(height: 18),
          Text(
            '만 14세 이상만 가입할 수 있어요',
            textAlign: TextAlign.center,
            style: AppText.of(13, color: AppColors.sub),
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
    required this.logoBorder,
    required this.onTap,
    this.border,
  });

  final String label;
  final Color color;
  final Color textColor;

  /// 로고 자리 (브랜드 로고는 아직 없음)
  final Color logoBorder;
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
          DashedBorderBox(
            color: logoBorder,
            radius: 4,
            dash: 3,
            gap: 2,
            child: const SizedBox(width: 22, height: 22),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: AppText.of(17, weight: W.bold, color: textColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
