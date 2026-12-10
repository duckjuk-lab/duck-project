import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';

class _Notice {
  const _Notice(this.title, this.date, this.body);

  final String title;
  final DateTime date;
  final String body;
}

/// 예시 공지. 실제로는 서버(관리자 화면)에서 내려온다.
final _sampleNotices = [
  _Notice(
    '덕분에를 시작했어요',
    DateTime(2026, 12, 1),
    '매일 출석하고 펫을 키우면서 포인트를 모아 보세요. 모은 포인트는 기프티콘으로 바꿀 수 있어요.',
  ),
  _Notice(
    '광고 보너스 확률표를 공개해요',
    DateTime(2026, 12, 8),
    '광고 시청 후 받는 보너스 포인트의 확률을 광고 보너스 화면에서 언제든 볼 수 있어요.',
  ),
];

/// 공지사항: 눌러서 펼쳐 본다
class NoticesScreen extends StatefulWidget {
  const NoticesScreen({super.key});

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  int? _open;

  @override
  Widget build(BuildContext context) {
    final notices = [..._sampleNotices]
      ..sort((a, b) => b.date.compareTo(a.date));
    return FlowScaffold(
      title: '공지사항',
      onLeading: () => context.closeFlow(AppRoutes.my),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
        child: Column(
          children: [
            for (var i = 0; i < notices.length; i++)
              _NoticeTile(
                notice: notices[i],
                open: _open == i,
                onTap: () => setState(() => _open = _open == i ? null : i),
              ),
          ],
        ),
      ),
    );
  }
}

class _NoticeTile extends StatelessWidget {
  const _NoticeTile({
    required this.notice,
    required this.open,
    required this.onTap,
  });

  final _Notice notice;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final d = notice.date;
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
                            notice.title,
                            style: AppText.of(
                              AppFontSize.subtitle,
                              weight: W.semibold,
                            ),
                          ),
                          const SizedBox(height: AppSpace.s4),
                          Text(
                            '${d.year}.${d.month}.${d.day}',
                            style: AppText.of(
                              AppFontSize.caption,
                              color: AppColors.sub,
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
          AnimatedSize(
            duration: _expandDuration,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: open
                ? Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s18),
                    child: Text(
                      notice.body,
                      style: AppText.of(
                        AppFontSize.body,
                        color: AppColors.sub,
                        leading: AppLeading.relaxed,
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// 공지 본문이 펼쳐지는 시간
const _expandDuration = Duration(milliseconds: 220);
