import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_repository.dart';
import '../../../core/design/brand_logos.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/session/session.dart';
import '../../rewards/application/reward_rules.dart';

/// 로그인 (시안 OnbLogin). 구글은 Supabase 로 인증하고, 카카오는 아직 준비 중이다.
/// 서버 없이 실행하면 누르는 즉시 로그인된 것으로 본다.
/// 로그인 뒤 갈 곳(온보딩 또는 홈)은 router 의 sessionRedirect 가 정한다.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  /// 로그인 창이 떠 있는 동안 버튼을 또 누르지 못하게 한다
  bool _busy = false;

  Future<void> _logIn(SocialProvider provider) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(sessionProvider.notifier).logIn(provider);
    } on SignInCanceled {
      // 사용자가 직접 닫았으니 안내하지 않는다
    } on SignInUnavailable catch (e) {
      final name = switch (e.provider) {
        SocialProvider.kakao => '카카오',
        SocialProvider.google => 'Google',
      };
      if (mounted) showToast(context, '$name 로그인은 곧 열려요');
    } catch (e, st) {
      debugPrint('[login] $provider 실패: $e\n$st');
      if (mounted) showToast(context, '로그인하지 못했어요. 잠시 뒤 다시 시도해 주세요');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
          const SizedBox(height: AppSpace.s20),
          const _Intro(),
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
            onTap: () => _logIn(SocialProvider.kakao),
          ),
          const SizedBox(height: AppSpace.s10),
          _LoginButton(
            label: 'Google 계정으로 로그인',
            color: AppColors.surface,
            textColor: AppColors.ink,
            logo: const GoogleG(),
            border: Border.all(color: AppColors.googleBorder),
            onTap: () => _logIn(SocialProvider.google),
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

/// 로그인 화면 소개 3장 (기획서 3-1): 펫 키우기 / 먹이 2,000개 → 기프티콘 / 포인트 교환.
/// 옆으로 넘겨 본다. 그림은 펫 그림이 생기면 바꾼다.
class _Intro extends StatefulWidget {
  const _Intro();

  @override
  State<_Intro> createState() => _IntroState();
}

class _IntroState extends State<_Intro> {
  int _page = 0;

  static final _slides = [
    (emoji: EmojiAsset.dog, title: '펫을 키워요', sub: '밥 시간에 먹이를 주면 무럭무럭 자라요'),
    (
      emoji: EmojiAsset.wrappedGift,
      title: '먹이 ${formatNumber(petGrowFood)}개면 기프티콘',
      sub: '다 키우면 ${formatNumber(petGiftWon)}원 기프티콘을 보내 드려요',
    ),
    (
      emoji: EmojiAsset.moneyBag,
      title: '모은 포인트로 바꿔요',
      sub: '출석·퀴즈·미션으로 모은 포인트로 기프티콘을 받아요',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: _introHeight,
          child: PageView(
            onPageChanged: (i) => setState(() => _page = i),
            children: [
              for (final s in _slides)
                Semantics(
                  container: true,
                  label: '${s.title}. ${s.sub}',
                  excludeSemantics: true,
                  // 큰 글씨에서도 넘치지 않게 줄여 맞춘다
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topCenter,
                    child: Column(
                      children: [
                        Emoji(s.emoji, size: _introEmojiSize),
                        const SizedBox(height: AppSpace.s10),
                        Text(
                          s.title,
                          textAlign: TextAlign.center,
                          style: AppText.of(
                            AppFontSize.title3,
                            weight: W.heavy,
                          ),
                        ),
                        const SizedBox(height: AppSpace.s6),
                        Text(
                          s.sub,
                          textAlign: TextAlign.center,
                          style: AppText.of(
                            AppFontSize.body,
                            color: AppColors.sub,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s12),
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < _slides.length; i++)
                Container(
                  width: i == _page ? _dotActive : _dot,
                  height: _dot,
                  margin: const EdgeInsets.symmetric(horizontal: AppSpace.s2),
                  decoration: BoxDecoration(
                    color: i == _page ? AppColors.primary : AppColors.border,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 소개 한 장 높이
const _introHeight = 150.0;
const _introEmojiSize = 56.0;
const _dot = 6.0;
const _dotActive = 16.0;
