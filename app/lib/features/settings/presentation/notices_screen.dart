import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../data/notices_repository.dart';

/// 공지 종류 (기획서 3-12). 확률 변경은 적용 3일 전에 따로 공지한다 (3-11).
enum NoticeKind {
  info('안내'),
  event('이벤트'),
  update('업데이트'),
  oddsChange('확률 변경');

  const NoticeKind(this.label);
  final String label;
}

class Notice {
  const Notice(this.kind, this.title, this.date, this.body);

  final NoticeKind kind;
  final String title;
  final DateTime date;
  final String body;
}

/// 공지. 서버가 있으면 서버 공지(불러오는 중·실패면 빈 목록), 없으면 예시.
final noticesProvider = Provider<List<Notice>>((ref) {
  if (ref.watch(noticesRepositoryProvider) == null) return sampleNotices;
  return ref.watch(remoteNoticesProvider).value ?? const [];
});

/// 서버 없이 볼 때의 예시 공지 (서버 첫 공지와 같다)
final sampleNotices = [
  Notice(
    NoticeKind.info,
    '덕분에를 시작했어요',
    DateTime(2026, 12, 1),
    '매일 출석하고 펫을 키우면서 포인트를 모아 보세요. 모은 포인트는 기프티콘으로 바꿀 수 있어요.',
  ),
  Notice(
    NoticeKind.info,
    '광고 보너스 확률표를 공개해요',
    DateTime(2026, 12, 8),
    '광고 시청 후 받는 보너스 포인트의 확률을 광고 보너스 화면에서 언제든 볼 수 있어요.',
  ),
];

/// 공지사항: 눌러서 펼쳐 본다
class NoticesScreen extends ConsumerStatefulWidget {
  const NoticesScreen({super.key});

  @override
  ConsumerState<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends ConsumerState<NoticesScreen> {
  int? _open;

  /// 고른 종류 (null 이면 전체)
  NoticeKind? _kind;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(noticesProvider);
    final notices = [
      for (final n in all)
        if (_kind == null || n.kind == _kind) n,
    ]..sort((a, b) => b.date.compareTo(a.date));
    return FlowScaffold(
      title: '공지사항',
      onLeading: () => context.closeFlow(AppRoutes.my),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 종류별로 골라 본다 (기획서 3-12). 확률 변경은 적용 3일 전에 따로 공지한다.
          ChoiceChipRow<NoticeKind?>(
            values: const [null, ...NoticeKind.values],
            selected: _kind,
            label: (k) => k?.label ?? '전체',
            onSelected: (k) => setState(() {
              _kind = k;
              _open = null;
            }),
          ),
          const SizedBox(height: AppSpace.s8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: Column(
              children: [
                if (notices.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s40),
                    child: Text(
                      '아직 ${_kind?.label ?? ''} 공지가 없어요',
                      style: AppText.of(AppFontSize.body, color: AppColors.sub),
                    ),
                  ),
                for (var i = 0; i < notices.length; i++)
                  _NoticeTile(
                    notice: notices[i],
                    open: _open == i,
                    onTap: () => setState(() => _open = _open == i ? null : i),
                  ),
              ],
            ),
          ),
        ],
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

  final Notice notice;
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
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: notice.kind.label,
                                  // 확률 변경은 눈에 띄게
                                  style: notice.kind == NoticeKind.oddsChange
                                      ? AppText.of(
                                          AppFontSize.caption,
                                          weight: W.heavy,
                                          color: AppColors.wrongText,
                                        )
                                      : null,
                                ),
                                TextSpan(
                                  text: ' · ${d.year}.${d.month}.${d.day}',
                                ),
                              ],
                            ),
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
