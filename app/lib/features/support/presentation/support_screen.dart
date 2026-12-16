import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../review/application/review_prompt.dart';
import '../../rewards/application/reward_rules.dart';
import '../data/inquiry_repository.dart';

class _Faq {
  const _Faq(this.category, this.question, this.answer);

  final String category;
  final String question;
  final String answer;
}

/// 자주 묻는 질문 15개 (기획서 3-6, 확정안 부록 초안). 숫자는 확정한 값을 따른다.
const _faqs = [
  _Faq('교환', '기프티콘은 언제 와요?', '교환하고 3영업일 안에 기프티콘함으로 보내 드려요. 도착하면 알림으로 알려 드려요.'),
  _Faq(
    '교환',
    '"광고 n번만 더 보면 바꿀 수 있어요"는 무슨 뜻이에요?',
    '덕분에는 광고 수익으로 기프티콘을 드려요. 받은 보상만큼 광고를 봐 주시면 바로 교환할 수 있어요. 모두에게 공정하게 나누기 위한 규칙이에요.',
  ),
  _Faq(
    '교환',
    '"오늘 교환 신청이 많아요"가 떠요',
    '신청은 정상으로 받았어요. 다음 날부터 순서대로 보내 드리고, 3영업일 안에 도착해요.',
  ),
  _Faq(
    '교환',
    '"확인이 더 필요해요"가 떠요',
    '안전한 이용을 위해 몇몇 교환은 한 번 더 확인해요. 포인트는 돌려드렸고, 1:1 문의를 남겨 주시면 빠르게 안내해 드려요.',
  ),
  _Faq(
    '교환',
    '기프티콘 유효기간이 지났어요',
    '기프티콘마다 사용 기한이 있어요. 만료 7일·1일 전에 알림을 드려요. 지난 기프티콘은 다시 드릴 수 없어요.',
  ),
  _Faq(
    '포인트',
    '포인트는 언제 사라져요?',
    '받은 날부터 1년이에요. 사라지기 30일·7일 전에 알려 드리고, 포인트 내역 맨 위에서도 볼 수 있어요.',
  ),
  _Faq('포인트', '1P는 얼마예요?', '1P는 1원이에요.'),
  _Faq(
    '포인트',
    '충전소 미션을 했는데 포인트가 안 들어와요',
    '충전소 미션은 광고주 확인 뒤 들어와서 시간이 걸릴 수 있어요. 충전소의 "확인 중"에서 상태를 볼 수 있어요.',
  ),
  _Faq(
    '광고',
    '광고가 안 떠요',
    '잠시 뒤에 다시 해 주세요. 광고는 하루 $adDailyLimit번까지 볼 수 있고, 볼 수 있는 광고가 잠깐 없을 때도 있어요.',
  ),
  _Faq(
    '광고',
    '광고를 끝까지 봤는데 보상이 없어요',
    '불편을 드려 죄송해요. 1:1 문의에 본 시간을 남겨 주시면 확인해서 넣어 드려요.',
  ),
  _Faq('펫', '펫이 아프거나 없어질 수 있나요?', '아니에요. 오래 안 오셔도 "기다렸어요" 하고 기다리고 있을 뿐이에요.'),
  _Faq('펫', '펫을 다 키우면 어떻게 돼요?', '먹이 2,000개를 먹이면 1,500원 기프티콘을 보내 드려요.'),
  _Faq('펫', '밥 시간을 놓치면요?', '아무 일도 없어요. 다음 밥 시간에 맞춰 주시면 돼요.'),
  _Faq(
    '출석',
    '연속 출석이 끊겼어요',
    '$streakProtectMinDays일 이상 연속이었다면 다음 날 광고 1번으로 이어 갈 수 있어요. 7일에 한 번이에요.',
  ),
  _Faq('계정', '탈퇴하면 포인트는요?', '탈퇴하면 포인트와 기프티콘이 모두 사라져요. 탈퇴 전에 교환하거나 사용해 주세요.'),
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

/// 1:1 문의 종류 (이름이 DB `support_inquiries.kind` 값)
enum _AskKind {
  points('포인트'),
  exchange('교환·기프티콘'),
  station('충전소'),
  account('계정'),
  etc('기타');

  const _AskKind(this.label);
  final String label;
}

/// 1:1 문의: 종류 · 내용. 서버 `support_inquiries`에 저장하고, 답변은 알림함으로 (푸시 연동 뒤).
/// 스크린샷 첨부는 Storage 비용 때문에 아직 받지 않는다.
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

  bool _sending = false;

  Future<void> _send() async {
    setState(() => _sending = true);
    try {
      await ref
          .read(inquiryRepositoryProvider)
          ?.send(kind: _kind.name, body: _text.text);
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      showToast(
        context,
        e.message.contains('too_many_inquiries')
            ? '오늘은 문의를 더 남길 수 없어요. 내일 다시 보내 주세요'
            : _sendFailed,
      );
      return;
    } on Object {
      if (!mounted) return;
      setState(() => _sending = false);
      showToast(context, _sendFailed);
      return;
    }
    // 문의를 보낸 날은 리뷰를 묻지 않는다 (기획서 3-13)
    ref.read(reviewPromptProvider.notifier).trouble(ref.read(clockProvider)());
    if (!mounted) return;
    showToast(context, '문의를 보냈어요. 답변은 알림함으로 드려요');
    context.closeFlow(AppRoutes.support);
  }

  @override
  Widget build(BuildContext context) {
    final ready = !_sending && _text.text.trim().length >= _minLength;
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
            const SizedBox(height: AppSpace.s8),
            Text(
              '화면을 보여 주실 때는 카카오톡 채널로 스크린샷을 보내 주세요',
              style: AppText.of(AppFontSize.label, color: AppColors.sub),
            ),
            const SizedBox(height: AppSpace.s24),
          ],
        ),
      ),
      bottom: PrimaryCta(label: '보내기', onPressed: ready ? _send : null),
    );
  }
}

const _sendFailed = '문의를 보내지 못했어요. 잠시 뒤 다시 보내 주세요';

/// 문의 내용 글자 수 (DB 제약과 같다)
const _minLength = 5;
const _maxLength = 1000;
