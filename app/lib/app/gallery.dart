import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';

import '../core/clock.dart';
import '../core/design/tokens.dart';
import '../core/session/session.dart';
import '../features/onboarding/application/onboarding.dart';
import '../features/pet/application/pet.dart';
import '../features/quiz/application/quiz.dart';
import '../features/redemption/application/catalog.dart';
import '../features/redemption/application/goal.dart';
import '../features/rewards/application/attendance.dart';
import '../features/rewards/application/roulette.dart';
import '../features/rewards/application/wallet.dart';
import 'app.dart';
import 'router.dart';
import 'theme.dart';

/// 화면 모음: 둘러보기 웹(`#/gallery`)에서 모든 화면과 상태를 한 페이지에 작게 모아 본다.
/// 기획 회의용. 미리보기를 누르면 그 화면을 원래 크기로 직접 눌러 볼 수 있다.
///
/// MaterialApp(Navigator)을 쓰지 않는다. 칸마다 앱이 따로 도는데, 시트·팝업이
/// 가장 바깥 Navigator 를 찾아가 화면 모음 위에 크게 뜨는 걸 막기 위해서다.
class GalleryApp extends StatelessWidget {
  const GalleryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Title(
      title: '덕분에 화면 모음',
      color: AppColors.primary,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Theme(data: buildAppTheme(), child: const _GalleryPage()),
      ),
    );
  }
}

/// 미리보기 한 칸
class GalleryEntry {
  const GalleryEntry(
    this.title,
    this.route, {
    this.note,
    this.session = _onboarded,
    this.overrides = _none,
  });

  final String title;
  final String route;

  /// 이 칸에서 볼 것 (예: "출석하기를 눌러 보세요")
  final String? note;
  final SessionState session;

  /// 상태를 바꿔 보여 줄 때 (매번 새로 만든다)
  final List<Override> Function() overrides;
}

class GallerySection {
  const GallerySection(this.title, this.entries, {this.description});

  final String title;
  final String? description;
  final List<GalleryEntry> entries;
}

const _onboarded = SessionState(loggedIn: true, onboarded: true);
const _onboarding = SessionState(loggedIn: true);
const _loggedOut = SessionState();
List<Override> _none() => const [];

/// 화면 모음에 넣을 화면 (새 화면을 만들면 여기에도 넣는다)
final gallerySections = [
  GallerySection('온보딩', [
    GalleryEntry('로그인', AppRoutes.login, session: _loggedOut),
    GalleryEntry('약관 동의', AppRoutes.terms, session: _onboarding),
    GalleryEntry('반려동물 여부 1/3', AppRoutes.guardian, session: _onboarding),
    GalleryEntry('펫 고르기 2/3', AppRoutes.petPick, session: _onboarding),
    GalleryEntry('첫 먹이 따라 하기 3/3', AppRoutes.firstFeed, session: _onboarding),
    GalleryEntry('첫 출석', AppRoutes.firstPoint, session: _onboarding),
    GalleryEntry('알림 허용 안내', AppRoutes.notifyAsk, session: _onboarding),
  ]),
  const GallerySection('하단 탭', [
    GalleryEntry('홈', AppRoutes.home),
    GalleryEntry('혜택', AppRoutes.benefit),
    GalleryEntry('펫', AppRoutes.pet),
    GalleryEntry('MY', AppRoutes.my),
  ]),
  GallerySection('보상', [
    const GalleryEntry('출석 보상', AppRoutes.attendanceReward),
    const GalleryEntry('광고 보너스', AppRoutes.adBonus),
    const GalleryEntry('룰렛', AppRoutes.roulette),
    const GalleryEntry('확률표', AppRoutes.rewardOdds),
    const GalleryEntry('전면 광고 자리', AppRoutes.interstitialAd),
    const GalleryEntry('포인트 충전소', AppRoutes.pointStation),
    GalleryEntry('오늘의 퀴즈', AppRoutes.quiz(QuizKind.daily)),
    GalleryEntry('브랜드 퀴즈', AppRoutes.quiz(QuizKind.brand)),
  ]),
  const GallerySection('펫', [
    GalleryEntry('단계 업', AppRoutes.petStageUp),
    GalleryEntry('다 자람', AppRoutes.petGrown),
  ]),
  GallerySection('교환 · 기프티콘 · 포인트', [
    const GalleryEntry('제휴 상품 목록', AppRoutes.products),
    GalleryEntry('교환하기', AppRoutes.exchange('iced-americano')),
    GalleryEntry('기프티콘', AppRoutes.coupon('sample-1')),
    const GalleryEntry('기프티콘함', AppRoutes.coupons),
    const GalleryEntry('포인트 내역', AppRoutes.points),
  ]),
  GallerySection('MY · 설정 · 고객센터', [
    const GalleryEntry('알림함', AppRoutes.inbox),
    const GalleryEntry('설정', AppRoutes.settings),
    const GalleryEntry('알림 설정', AppRoutes.notificationSettings),
    const GalleryEntry('공지사항', AppRoutes.notices),
    const GalleryEntry('고객센터', AppRoutes.support),
    const GalleryEntry('1:1 문의', AppRoutes.supportAsk),
    const GalleryEntry('약관 목록', AppRoutes.termsList),
    GalleryEntry('약관 전문', AppRoutes.termsDetail(TermsItem.privacy)),
  ]),
  GallerySection('상태별로 보기', description: '평소엔 잘 안 보이는 상태를 미리 맞춰 둔 칸이에요', [
    GalleryEntry(
      '밥 시간 (점심 12시)',
      AppRoutes.home,
      note: '펫 카드 밥 시간 배지',
      overrides: () => [_lunchTime],
    ),
    GalleryEntry(
      '밥 시간 3칸 (점심 12시)',
      AppRoutes.pet,
      note: '먹이 주기를 누르면 점심이 채워져요',
      overrides: () => [_lunchTime],
    ),
    GalleryEntry(
      '오래 쉬다 온 펫',
      AppRoutes.pet,
      note: '기다렸어요 상태',
      overrides: () => [petProvider.overrideWith(_LongAwayPet.new)],
    ),
    GalleryEntry(
      '어제 쉬어서 연속이 끊김',
      AppRoutes.home,
      note: '출석하기를 누르면 "연속을 지킬까요?"',
      overrides: () => [attendanceProvider.overrideWith(_MissedYesterday.new)],
    ),
    GalleryEntry(
      '목표 상품 모으는 중',
      AppRoutes.home,
      note: '목표 진행 + 더기가 충전소 미션 하나 추천',
      overrides: () => [
        goalProvider.overrideWith(_GiftCardGoal.new),
        walletProvider.overrideWith(_LowWallet.new),
        attendanceProvider.overrideWith(_Attended.new),
      ],
    ),
    GalleryEntry(
      '목표 상품을 교환한 뒤',
      AppRoutes.home,
      note: '포인트 카드에 다음 목표 고르기',
      overrides: () => [
        goalReachedProvider.overrideWith(_ReachedAmericano.new),
      ],
    ),
    GalleryEntry(
      '룰렛 확률이 바뀐 날',
      AppRoutes.roulette,
      note: '서버가 판단하면 켜져요',
      overrides: () => [_oddsChanged],
    ),
    GalleryEntry(
      '확률표 (바뀐 날)',
      AppRoutes.rewardOdds,
      note: '오늘 확률 + 평소 확률',
      overrides: () => [_oddsChanged],
    ),
    const GalleryEntry(
      '리뷰 요청 (단계 업)',
      AppRoutes.petStageUp,
      note: '계속하기를 누르면 스토어 리뷰 창 자리',
    ),
    GalleryEntry(
      '리뷰 요청 (14일 연속 출석)',
      AppRoutes.attendanceReward,
      note: '닫기(X)를 누르면 스토어 리뷰 창 자리',
      overrides: () => [attendanceProvider.overrideWith(_Streak14.new)],
    ),
    GalleryEntry(
      '포인트가 모자란 교환',
      AppRoutes.exchange('iced-americano'),
      overrides: () => [walletProvider.overrideWith(_ShortWallet.new)],
    ),
    GalleryEntry(
      '광고가 모자란 교환',
      AppRoutes.exchange('iced-americano'),
      note: '서버가 판단하면 켜져요',
      overrides: () => [
        exchangeGateProvider.overrideWithValue(
          const ExchangeGateState(ExchangeGate.needAds, adsNeeded: 2),
        ),
      ],
    ),
    GalleryEntry(
      '오늘 교환 마감',
      AppRoutes.exchange('iced-americano'),
      note: '서버가 판단하면 켜져요',
      overrides: () => [
        exchangeGateProvider.overrideWithValue(
          const ExchangeGateState(ExchangeGate.closedToday),
        ),
      ],
    ),
    GalleryEntry(
      '발송 준비 중',
      AppRoutes.coupons,
      note: '교환한 뒤 기프티콘함 맨 위',
      overrides: () => [couponProvider.overrideWith(_Preparing.new)],
    ),
  ]),
];

/// 점심 밥 시간
final _lunchTime = clockProvider.overrideWithValue(() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, 12, 10);
});

class _LongAwayPet extends PetController {
  @override
  PetState build() => super.build().copyWith(
    lastFedAt: ref.read(clockProvider)().subtract(const Duration(days: 3)),
  );
}

class _MissedYesterday extends AttendanceController {
  @override
  AttendanceState build() =>
      const AttendanceState(streak: 0, attendedToday: false, brokenStreak: 12);
}

/// 룰렛 확률을 낮춘 날
final _oddsChanged = rouletteOddsProvider.overrideWithValue(
  const RouletteOddsState(changedToday: true),
);

class _Attended extends AttendanceController {
  @override
  AttendanceState build() =>
      const AttendanceState(streak: 5, attendedToday: true);
}

class _Streak14 extends AttendanceController {
  @override
  AttendanceState build() =>
      const AttendanceState(streak: 14, attendedToday: true);
}

class _ReachedAmericano extends GoalReachedController {
  @override
  String? build() => 'iced-americano';
}

class _GiftCardGoal extends GoalController {
  @override
  String? build() => 'gift-card-10000';
}

class _LowWallet extends WalletController {
  @override
  WalletState build() => super.build().copyWith(points: 6000);
}

class _ShortWallet extends WalletController {
  @override
  WalletState build() => super.build().copyWith(points: 1000);
}

class _Preparing extends CouponController {
  @override
  CouponState build() {
    final base = super.build();
    final now = ref.read(clockProvider)();
    return CouponState(
      coupons: base.coupons,
      verified: base.verified,
      deliveries: [
        Delivery(
          id: 'gallery-preparing',
          product: productById('iced-americano'),
          requestedAt: now,
          deliverBy: addBusinessDays(now, deliveryBusinessDays),
        ),
        ...base.deliveries,
      ],
    );
  }
}

class _GalleryPage extends StatefulWidget {
  const _GalleryPage();

  @override
  State<_GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<_GalleryPage> {
  /// 크게 보고 있는 칸
  GalleryEntry? _open;

  @override
  Widget build(BuildContext context) {
    final open = _open;
    return Stack(
      children: [
        _list(),
        if (open != null)
          _Enlarged(entry: open, onClose: () => setState(() => _open = null)),
      ],
    );
  }

  Widget _list() {
    final count = gallerySections.fold(0, (n, s) => n + s.entries.length);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s24,
              AppSpace.s32,
              AppSpace.s24,
              AppSpace.s8,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '덕분에 화면 모음',
                    style: AppText.of(AppFontSize.headline1, weight: W.heavy),
                  ),
                  const SizedBox(height: AppSpace.s6),
                  Text(
                    '화면 $count개 · 예시 데이터 · 미리보기를 누르면 원래 크기로 직접 눌러 볼 수 있어요',
                    style: AppText.of(AppFontSize.body, color: AppColors.sub),
                  ),
                ],
              ),
            ),
          ),
          for (final section in gallerySections) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s24,
                AppSpace.s32,
                AppSpace.s24,
                AppSpace.s12,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.title,
                      style: AppText.of(AppFontSize.title2, weight: W.heavy),
                    ),
                    if (section.description != null)
                      Text(
                        section.description!,
                        style: AppText.of(
                          AppFontSize.label,
                          color: AppColors.sub,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s24),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: _tileWidth,
                  mainAxisSpacing: AppSpace.s24,
                  crossAxisSpacing: AppSpace.s20,
                  childAspectRatio: _tileWidth / _tileHeight,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) => _Tile(
                    entry: section.entries[i],
                    onOpen: () => setState(() => _open = section.entries[i]),
                  ),
                  childCount: section.entries.length,
                ),
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s60)),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.entry, required this.onOpen});

  final GalleryEntry entry;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${entry.title} 크게 보기',
      child: GestureDetector(
        onTap: onOpen,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.cardSm),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.cardSm),
                    // 미리보기는 누를 수 없고, 누르면 크게 연다
                    child: IgnorePointer(
                      child: ExcludeSemantics(
                        child: FittedBox(child: _Screen(entry: entry)),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.s8),
              Text(
                entry.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.of(AppFontSize.body, weight: W.bold),
              ),
              Text(
                entry.note ?? '#${entry.route}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.of(AppFontSize.caption, color: AppColors.sub),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 칸 하나를 크게 띄워 직접 눌러 본다
class _Enlarged extends StatelessWidget {
  const _Enlarged({required this.entry, required this.onClose});

  final GalleryEntry entry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: onClose,
            child: ColoredBox(color: AppColors.inverse.withValues(alpha: 0.7)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      entry.title,
                      style: AppText.of(
                        AppFontSize.title4,
                        weight: W.heavy,
                        color: AppColors.surface,
                      ),
                    ),
                    const SizedBox(width: AppSpace.s12),
                    TextButton(
                      onPressed: onClose,
                      child: Text(
                        '닫기',
                        style: AppText.of(
                          AppFontSize.body,
                          weight: W.bold,
                          color: AppColors.surface,
                        ),
                      ),
                    ),
                  ],
                ),
                if (entry.note != null)
                  Text(
                    entry.note!,
                    style: AppText.of(
                      AppFontSize.label,
                      color: AppColors.surface,
                    ),
                  ),
                const SizedBox(height: AppSpace.s8),
                Flexible(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.artLg),
                    child: FittedBox(child: _Screen(entry: entry)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 폰 크기(390 x 844)로 그린 앱 화면 하나. 칸마다 상태가 따로다.
class _Screen extends StatelessWidget {
  const _Screen({required this.entry});

  final GalleryEntry entry;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _phone.width,
      height: _phone.height,
      child: ProviderScope(
        overrides: [
          sessionStoreProvider.overrideWithValue(
            MemorySessionStore(entry.session),
          ),
          initialLocationProvider.overrideWithValue(entry.route),
          appViewSizeProvider.overrideWithValue(_phone),
          ...entry.overrides(),
        ],
        child: const RepaintBoundary(child: DuckApp()),
      ),
    );
  }
}

/// 시안 기준 폰 크기
const _phone = Size(390, 844);

/// 미리보기 칸 (폰 비율 + 제목 두 줄)
const _tileWidth = 200.0;
const _tileHeight = 480.0;
