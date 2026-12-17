import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';

import '../core/clock.dart';
import '../core/design/app_icon.dart';
import '../core/design/tokens.dart';
import '../core/session/session.dart';
import '../features/onboarding/application/onboarding.dart';
import '../features/pet/application/pet.dart';
import '../features/quiz/application/quiz.dart';
import '../features/redemption/application/catalog.dart';
import '../features/redemption/application/goal.dart';
import '../features/rewards/application/attendance.dart';
import '../features/rewards/application/roulette.dart';
import '../features/rewards/presentation/reward_odds_screen.dart';
import '../features/settings/presentation/notices_screen.dart';
import '../features/rewards/application/wallet.dart';
import 'app.dart';
import 'router.dart';
import 'theme.dart';

/// 화면 모음: 둘러보기 웹(`#/gallery`)에서 모든 화면과 상태를 한 페이지에 작게 모아 본다.
/// 기획 회의용. 미리보기를 누르면 그 화면이 실제 앱처럼 화면 전체로 열린다.
///
/// 연 화면은 주소가 `#/gallery/<칸 번호>` 로 바뀐다. 브라우저 뒤로가기(폰의 뒤로 밀기 포함)나
/// 오른쪽 아래 `목록` 버튼으로 목록에 돌아온다. 주소를 그대로 공유하면 그 화면부터 열린다.
///
/// MaterialApp(Navigator)을 쓰지 않는다. 칸마다 앱이 따로 도는데, 시트·팝업이
/// 가장 바깥 Navigator 를 찾아가 화면 모음 위에 크게 뜨는 걸 막기 위해서다.
class GalleryApp extends StatefulWidget {
  const GalleryApp({super.key});

  @override
  State<GalleryApp> createState() => _GalleryAppState();
}

class _GalleryAppState extends State<GalleryApp> {
  final _delegate = _GalleryRouterDelegate();

  // 칸마다 도는 앱(go_router)보다 먼저 만들어야 브라우저 뒤로가기를 화면 모음이 먼저 받는다
  final _info = PlatformRouteInformationProvider(
    initialRouteInformation: RouteInformation(
      uri: Uri.parse(
        WidgetsBinding.instance.platformDispatcher.defaultRouteName,
      ),
    ),
  );

  @override
  void dispose() {
    _delegate.dispose();
    _info.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Title(
      title: '덕분에 화면 모음',
      color: AppColors.primary,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Theme(
          data: buildAppTheme(),
          child: Router<String>(
            routerDelegate: _delegate,
            routeInformationParser: const _GalleryRouteParser(),
            routeInformationProvider: _info,
          ),
        ),
      ),
    );
  }
}

/// 칸 번호 (`<묶음>-<칸>`, 예: `2-3`). 주소 `#/gallery/2-3` 에 쓴다.
String galleryEntryId(int section, int entry) => '$section-$entry';

/// 칸 번호로 칸 찾기. 없는 번호면 null.
GalleryEntry? galleryEntryById(String? id) {
  final parts = id?.split('-');
  if (parts == null || parts.length != 2) return null;
  final section = int.tryParse(parts[0]);
  final entry = int.tryParse(parts[1]);
  if (section == null || entry == null) return null;
  if (section < 0 || section >= gallerySections.length) return null;
  final entries = gallerySections[section].entries;
  if (entry < 0 || entry >= entries.length) return null;
  return entries[entry];
}

/// 주소 `/gallery/<칸 번호>` ↔ 연 칸 번호 (목록이면 빈 글자.
/// null 이면 Router 가 주소를 바꾸지 않아서 목록도 값을 둔다)
class _GalleryRouteParser extends RouteInformationParser<String> {
  const _GalleryRouteParser();

  @override
  Future<String> parseRouteInformation(RouteInformation routeInformation) {
    final segments = routeInformation.uri.pathSegments;
    final id = segments.length == 2 && segments.first == 'gallery'
        ? segments[1]
        : null;
    return SynchronousFuture(galleryEntryById(id) == null ? _list : id!);
  }

  @override
  RouteInformation restoreRouteInformation(String configuration) =>
      RouteInformation(
        uri: Uri.parse(
          configuration == _list ? '/gallery' : '/gallery/$configuration',
        ),
      );
}

/// 목록 (주소 `/gallery`)
const _list = '';

class _GalleryRouterDelegate extends RouterDelegate<String>
    with ChangeNotifier {
  /// 화면 전체로 연 칸 번호. 빈 글자면 목록.
  String _open = _list;

  @override
  String get currentConfiguration => _open;

  void _show(String id) {
    if (_open == id) return;
    _open = id;
    notifyListeners();
  }

  @override
  Future<void> setNewRoutePath(String configuration) {
    _show(configuration);
    return SynchronousFuture(null);
  }

  @override
  Future<bool> popRoute() {
    if (_open == _list) return SynchronousFuture(false);
    _show(_list);
    return SynchronousFuture(true);
  }

  @override
  Widget build(BuildContext context) =>
      _GalleryPage(open: _open, onOpen: _show, onClose: () => _show(_list));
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
    GalleryEntry('퀴즈 시리즈', AppRoutes.quizSeries('dog-basics')),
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
    const GalleryEntry('탈퇴', AppRoutes.withdraw),
    const GalleryEntry('배지 진열장', AppRoutes.badges),
    const GalleryEntry('도감', AppRoutes.dex),
    const GalleryEntry('다음 친구', AppRoutes.nextPet),
    const GalleryEntry('펫 꾸미기', AppRoutes.decor),
    const GalleryEntry('우리 아이', AppRoutes.ourPet),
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
      '확률표 (변경 예고)',
      AppRoutes.rewardOdds,
      note: '운영자가 예약하면 3일 전부터',
      overrides: () => [_oddsUpcoming],
    ),
    GalleryEntry(
      '공지 (확률 변경)',
      AppRoutes.notices,
      note: '적용 3일 전에 공지',
      overrides: () => [_oddsChangeNotice],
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

/// 룰렛 확률 변경이 예약된 때 (예시: 12월 20일부터)
final _oddsChangeFrom = DateTime(2026, 12, 20);
final _oddsUpcoming = rouletteOddsProvider.overrideWithValue(
  RouletteOddsState(
    upcoming: RouletteOddsChange(
      from: _oddsChangeFrom,
      odds: const [
        (points: 1, percent: 60),
        (points: 2, percent: 27),
        (points: 3, percent: 9),
        (points: 5, percent: 3),
        (points: rouletteJackpot, percent: 1),
      ],
    ),
  ),
);
final _oddsChangeNotice = noticesProvider.overrideWith(
  (ref) => [
    Notice(
      NoticeKind.oddsChange,
      '룰렛 확률이 바뀌어요',
      DateTime(2026, 12, 17),
      '${oddsChangeLine(_oddsChangeFrom)}. 바뀐 확률은 보상 확률 화면에서 미리 볼 수 있어요.',
    ),
  ],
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
  const _GalleryPage({
    required this.open,
    required this.onOpen,
    required this.onClose,
  });

  /// 화면 전체로 연 칸 번호. 빈 글자면 목록.
  final String open;
  final ValueChanged<String> onOpen;
  final VoidCallback onClose;

  @override
  State<_GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<_GalleryPage> {
  @override
  Widget build(BuildContext context) {
    final id = widget.open;
    final open = galleryEntryById(id);
    return Stack(
      children: [
        // 목록은 그대로 두고 가린다 (돌아오면 보던 위치 그대로)
        Offstage(
          offstage: open != null,
          child: TickerMode(enabled: open == null, child: _list()),
        ),
        if (open != null)
          _FullScreen(key: ValueKey(id), entry: open, onClose: widget.onClose),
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
                    '화면 $count개 · 예시 데이터 · 미리보기를 누르면 실제 앱처럼 열려요',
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
                    onOpen: () => widget.onOpen(
                      galleryEntryId(gallerySections.indexOf(section), i),
                    ),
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

/// 칸 하나를 실제 앱처럼 화면 전체로 연다.
/// 폰에서는 화면을 꽉 채우고, PC 에서는 둘러보기 웹처럼 가운데 폰 틀에 보인다.
class _FullScreen extends StatelessWidget {
  const _FullScreen({super.key, required this.entry, required this.onClose});

  final GalleryEntry entry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // PC 처럼 폰 틀 옆에 빈자리가 넉넉하면 창 오른쪽 아래, 아니면 하단 탭바·버튼 위에 띄운다
    final besideFrame =
        (media.size.width - _phone.width) / 2 >= _backButtonSpace;
    final bottom = besideFrame
        ? AppSpace.s24
        : math.max(media.viewPadding.bottom, AppSpace.s12) + _bottomBarSpace;
    return Stack(
      children: [
        Positioned.fill(
          child: ProviderScope(
            overrides: [
              sessionStoreProvider.overrideWithValue(
                MemorySessionStore(entry.session),
              ),
              initialLocationProvider.overrideWithValue(entry.route),
              // 주소와 뒤로가기는 화면 모음이 맡는다
              appQuietUrlProvider.overrideWithValue(true),
              ...entry.overrides(),
            ],
            child: const DuckApp(),
          ),
        ),
        Positioned(
          // 폰에서는 손잡이를 화면 오른쪽 끝에 붙인다
          right: besideFrame ? AppSpace.s24 : 0,
          bottom: bottom,
          // 폰 틀 옆(어두운 바탕)에서는 밝게, 앱 화면 위에서는 어둡게
          child: _BackToList(light: besideFrame, onTap: onClose),
        ),
      ],
    );
  }
}

/// 오른쪽 아래 `목록` 버튼.
/// PC(폰 틀 옆)에서는 흰 알약 버튼. 폰에서는 앱 화면을 덜 가리게 오른쪽 끝에 붙은 손잡이로,
/// 처음에만 `‹ 목록` 으로 펼쳐 보였다가 `‹` 만 남기고 접힌다.
class _BackToList extends StatefulWidget {
  const _BackToList({required this.light, required this.onTap});

  final bool light;
  final VoidCallback onTap;

  @override
  State<_BackToList> createState() => _BackToListState();
}

class _BackToListState extends State<_BackToList> {
  var _expanded = true;
  Timer? _fold;

  @override
  void initState() {
    super.initState();
    _fold = Timer(AppDuration.hintHold, () {
      if (mounted) setState(() => _expanded = false);
    });
  }

  @override
  void dispose() {
    _fold?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final light = widget.light;
    final fg = light ? AppColors.ink : AppColors.surface;
    final label = Text(
      '목록',
      style: AppText.of(AppFontSize.body, weight: W.bold, color: fg),
    );
    final icon = AppIcon(AppIconData.back, size: AppIconSize.xs, color: fg);

    final Widget visual;
    if (light) {
      visual = Container(
        height: AppSize.buttonSm,
        padding: const EdgeInsets.only(left: AppSpace.s12, right: AppSpace.s16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: AppSpace.s4),
            label,
          ],
        ),
      );
    } else {
      // 손잡이: 오른쪽 끝에 붙고 안쪽(왼쪽)만 둥글다
      visual = Container(
        height: AppSize.buttonSm,
        constraints: const BoxConstraints(minWidth: AppSpace.s20),
        padding: EdgeInsets.only(
          left: _expanded ? AppSpace.s12 : AppSpace.s2,
          right: _expanded ? AppSpace.s12 : AppSpace.s2,
        ),
        decoration: BoxDecoration(
          color: AppColors.inverse.withValues(alpha: 0.82),
          borderRadius: const BorderRadius.horizontal(
            left: Radius.circular(AppRadius.pill),
          ),
        ),
        child: AnimatedSize(
          duration: AppDuration.fast,
          curve: Curves.easeOut,
          alignment: Alignment.centerRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              if (_expanded) ...[const SizedBox(width: AppSpace.s4), label],
            ],
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      label: '화면 모음 목록으로',
      excludeSemantics: true,
      child: GestureDetector(
        // 접힌 손잡이는 좁아도 손가락 크기만큼 눌리게 한다
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSize.buttonSm,
              minHeight: AppSize.buttonSm,
            ),
            child: Align(
              alignment: Alignment.centerRight,
              widthFactor: 1,
              heightFactor: 1,
              child: visual,
            ),
          ),
        ),
      ),
    );
  }
}

/// 폰 틀 옆에 `목록` 버튼을 둘 때 필요한 빈자리 폭
const _backButtonSpace = 120.0;

/// 하단 탭바(약 64)·화면 아래 큰 버튼을 가리지 않게 띄우는 높이
const _bottomBarSpace = 76.0;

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
