import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../review/application/review_prompt.dart';

class _Faq {
  const _Faq(this.category, this.question, this.answer);

  final String category;
  final String question;
  final String answer;
}

/// 자주 묻는 질문 (기획서 3-6, 1차 15개 중 예시). 답은 운영 정책이 정해지면 바꾼다.
const _faqs = [
  _Faq(
    '포인트',
    '포인트가 안 들어왔어요',
    '광고 보너스·퀴즈·출석 포인트는 바로 들어와요. 포인트 내역에 없으면 앱을 다시 켜 보고, 그래도 없으면 1:1 문의로 알려 주세요.',
  ),
  _Faq(
    '포인트',
    '포인트는 언제 사라지나요?',
    '포인트는 모은 날부터 1년 동안 쓸 수 있어요. 사라지기 전에 포인트 내역 맨 위에서 알려 드려요.',
  ),
  _Faq('교환', '기프티콘은 언제 오나요?', '교환하면 3영업일 안에 기프티콘함으로 보내 드려요. 오면 알림으로 알려 드려요.'),
  _Faq(
    '교환',
    '"확인이 더 필요해요"가 떠요',
    '안전한 교환을 위해 확인하는 중이에요. 쓴 포인트는 돌려드렸고, 1:1 문의를 남겨 주시면 빠르게 확인해 드릴게요.',
  ),
  _Faq(
    '교환',
    '광고를 더 봐야 교환할 수 있대요',
    '포인트를 공정하게 나누려고, 받은 보상만큼 광고를 봐 주신 분께 먼저 보내 드려요. 광고를 몇 번 더 보면 바로 교환할 수 있어요.',
  ),
  _Faq(
    '교환',
    '기프티콘이 만료됐어요',
    '기간이 지난 기프티콘은 기프티콘함 "만료" 탭에 모여요. 만료 7일·1일 전에 알림으로 알려 드려요.',
  ),
  _Faq('본인인증', '본인인증은 왜 하나요?', '한 사람이 여러 계정으로 포인트를 받는 걸 막으려고 첫 교환 때 한 번만 해요.'),
  _Faq(
    '충전소',
    '충전소 미션을 했는데 포인트가 안 와요',
    '광고주 확인에 시간이 걸릴 수 있어요. 미션마다 적힌 확인 기간이 지나도 안 오면 미션 상세에서 "포인트가 안 들어왔어요"를 눌러 주세요.',
  ),
  _Faq(
    '펫',
    '펫이 다 자라면 무엇을 받나요?',
    '펫이 다 자라면 기프티콘을 3영업일 안에 기프티콘함으로 보내 드려요. 그리고 새 펫을 키울 수 있어요.',
  ),
  _Faq(
    '계정',
    '탈퇴하면 포인트는 어떻게 되나요?',
    '탈퇴하면 남은 포인트와 기프티콘은 모두 사라지고 되돌릴 수 없어요. 탈퇴 전에 교환해 주세요.',
  ),
];

/// 고객센터: 자주 묻는 질문 + 1:1 문의 + 카카오톡 채널 (기획서 3-6, #10)
class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  int? _open;

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      title: '고객센터',
      onLeading: () => context.closeFlow(AppRoutes.my),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpace.s8),
            Row(
              children: [
                Expanded(
                  child: _Channel(
                    icon: AppIconData.notice,
                    label: '1:1 문의하기',
                    sub: '답변은 알림함으로',
                    onTap: () => context.push(AppRoutes.supportAsk),
                  ),
                ),
                const SizedBox(width: AppSpace.s10),
                Expanded(
                  child: _Channel(
                    icon: AppIconData.bell,
                    label: '카카오톡 채널',
                    sub: '평일 10~18시',
                    onTap: () => showComingSoon(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s32),
            Text(
              '자주 묻는 질문',
              style: AppText.of(AppFontSize.title3, weight: W.heavy),
            ),
            const SizedBox(height: AppSpace.s4),
            for (var i = 0; i < _faqs.length; i++)
              _FaqTile(
                faq: _faqs[i],
                open: _open == i,
                onTap: () => setState(() => _open = _open == i ? null : i),
              ),
            const SizedBox(height: AppSpace.s32),
          ],
        ),
      ),
    );
  }
}

class _Channel extends StatelessWidget {
  const _Channel({
    required this.icon,
    required this.label,
    required this.sub,
    required this.onTap,
  });

  final AppIconData icon;
  final String label;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      color: AppColors.bg,
      radius: AppRadius.cardSm,
      padding: const EdgeInsets.all(AppSpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(icon, size: AppIconSize.lg, color: AppColors.primaryStrong),
          const SizedBox(height: AppSpace.s10),
          Text(
            label,
            style: AppText.of(AppFontSize.bodyLarge, weight: W.heavy),
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            sub,
            style: AppText.of(AppFontSize.caption, color: AppColors.sub),
          ),
        ],
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.faq, required this.open, required this.onTap});

  final _Faq faq;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            button: true,
            expanded: open,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            faq.category,
                            style: AppText.of(
                              AppFontSize.caption,
                              weight: W.bold,
                              color: AppColors.primaryStrong,
                            ),
                          ),
                          const SizedBox(height: AppSpace.s2),
                          Text(
                            faq.question,
                            style: AppText.of(
                              AppFontSize.subtitle,
                              weight: W.semibold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: open ? 0.25 : 0,
                      duration: AppDuration.fast,
                      child: const AppIcon(
                        AppIconData.chevronRight,
                        size: AppIconSize.sm,
                        color: AppColors.chevron,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s18),
              child: Text(
                faq.answer,
                style: AppText.of(
                  AppFontSize.body,
                  color: AppColors.sub,
                  leading: AppLeading.normal,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 1:1 문의 종류
enum _AskKind {
  points('포인트'),
  exchange('교환·기프티콘'),
  station('충전소'),
  account('계정'),
  etc('기타');

  const _AskKind(this.label);
  final String label;
}

/// 1:1 문의: 종류 · 내용 · 스크린샷. 답변은 알림함으로 (서버 연동 때 문의 테이블에 저장).
class SupportAskScreen extends ConsumerStatefulWidget {
  const SupportAskScreen({super.key});

  @override
  ConsumerState<SupportAskScreen> createState() => _SupportAskScreenState();
}

class _SupportAskScreenState extends ConsumerState<SupportAskScreen> {
  var _kind = _AskKind.points;
  final _text = TextEditingController();

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    // 문의를 보낸 날은 리뷰를 묻지 않는다 (기획서 3-13)
    ref.read(reviewPromptProvider.notifier).trouble(ref.read(clockProvider)());
    showToast(context, '문의를 보냈어요. 답변은 알림함으로 드려요');
    context.closeFlow(AppRoutes.support);
  }

  @override
  Widget build(BuildContext context) {
    final ready = _text.text.trim().length >= _minLength;
    return FlowScaffold(
      title: '1:1 문의',
      onLeading: () => context.closeFlow(AppRoutes.support),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpace.s8),
            Text(
              '어떤 문의인가요?',
              style: AppText.of(AppFontSize.subtitle, weight: W.heavy),
            ),
            const SizedBox(height: AppSpace.s10),
            ChoiceChipRow<_AskKind>(
              values: _AskKind.values,
              selected: _kind,
              label: (k) => k.label,
              onSelected: (k) => setState(() => _kind = k),
              padding: EdgeInsets.zero,
            ),
            const SizedBox(height: AppSpace.s24),
            Text(
              '내용',
              style: AppText.of(AppFontSize.subtitle, weight: W.heavy),
            ),
            const SizedBox(height: AppSpace.s10),
            TextField(
              controller: _text,
              minLines: 5,
              maxLines: 8,
              maxLength: _maxLength,
              style: AppText.of(AppFontSize.body),
              decoration: InputDecoration(
                hintText: '언제, 어떤 화면에서 무슨 일이 있었는지 알려 주세요',
                hintStyle: AppText.of(AppFontSize.body, color: AppColors.sub),
                filled: true,
                fillColor: AppColors.bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.cardSm),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s12),
            Align(
              alignment: Alignment.centerLeft,
              child: SubtleButton(
                label: '스크린샷 첨부',
                onPressed: () => showComingSoon(context),
              ),
            ),
            const SizedBox(height: AppSpace.s24),
          ],
        ),
      ),
      bottom: PrimaryCta(label: '보내기', onPressed: ready ? _send : null),
    );
  }
}

/// 문의 내용 글자 수
const _minLength = 5;
const _maxLength = 1000;
