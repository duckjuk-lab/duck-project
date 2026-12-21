# RN 전환 실행 계획

기준: [앱테크 RN 전환 및 코드 관리 기획서] (2026-12-18, 김현재). 기획서는 Flutter 코드를 보기 전에 쓰였으므로,
이 문서는 현재 저장소(`app/`, `supabase/`)를 읽고 **기획서 1단계 "목록 뽑기"를 파일 단위로 채우고**, 기획서와 실제 코드가 어긋나는 곳을 정리한다.

## 1. 지금 코드에서 확인한 것

| 항목 | 현재 상태 | 기획서와의 차이 |
| --- | --- | --- |
| 규모 | `app/lib` Dart 131개 파일, 약 2.4만 줄. 라우트 40여 개, 테스트 47개 | 기획서 표(6개 영역)보다 화면이 많다 → 아래 2장 |
| 상태관리 | Riverpod `Notifier` + repository(`features/*/data`) | Zustand + TanStack Query 로 나눈다 |
| 서버 | Supabase RPC 25개 (`check_in`, `claim_food`, `claim_mission`, `feed_pet`, `request_redemption`, `submit_quiz` …), 테이블 직접 조회 17곳 | 그대로 둔다. **광고 보상 RPC 와 `ad_placements` 는 아직 없다** |
| 계정 | `users.id` + `auth_links(provider, subject)` 로 이미 로그인 수단을 여러 개 달 수 있다 | 기획서 "계정 연결" 추천안과 같다. 토스 로그인은 `provider='toss'` 를 하나 더 다는 방식 |
| 광고 | SDK 없음. `rewardedAdProvider` 가 항상 "끝까지 봄"을 돌려줌. 하루 10회·쿨다운 5분을 **앱이 `DayStore` 로 센다** | 기획서는 서버가 `daily_cap` 으로 센다 → 서버 작업 필요 |
| 기능 스위치 | `feature_flags(key, enabled)` 존재 (`rewards`, `redemption`) | `channel` 열이 없다 → 채널별 스위치로 넓혀야 한다 |
| 로그인 | Google 만 동작, 카카오는 `SignInUnavailable` | 독립 앱 단계에서 카카오·애플 추가 |
| 만보기 | `health` 패키지로 헬스 커넥트 읽기 (`pet/data/steps_source.dart`) | 독립 앱 전용, `device.steps()` 어댑터 |
| 알림 | FCM + 로컬 알림(밥 시간·출석 리마인더, `core/notifications/`) | 미니앱에서 로컬 알림은 못 쓴다고 보고 `notify` capabilities 로 숨김 |
| 저장소 | `shared_preferences` 를 7개 파일이 씀 (`local_store`, `day_store`, session, 알림 설정, 꾸미기, 우리 아이) | 토스 Storage SDK 는 비동기 → 저장소 인터페이스를 **처음부터 async** 로 |
| 애니메이션 | `AnimationController`·Tween 5개 파일, SVG 2개 파일 | RN `Animated` 로. `react-native-svg` 가 토스 앱에 들어 있는지 확인 필요 |
| 웹 시안 | `flutter build web` → Vercel 시안·`#/gallery` | RN 으로 바꾸면 사라진다 → 6장 결정 필요 |
| CI | Flutter analyze/test + Supabase lint/pgTAP | JS 잡(타입체크·ESLint·Vitest)을 더하고, Flutter 잡은 8단계에 뺀다 |

## 2. 화면·규칙 목록 (기획서 2장 표를 파일 단위로)

구분: **공통** / **토스만** / **앱만**. "규칙 → core" 열은 Riverpod 에서 떼어 순수 TS 로 옮길 로직.

| 영역 | Flutter 파일 (`app/lib/features/…`) | 구분 | 규칙 → `packages/core` | 서버 호출 → `packages/api` |
| --- | --- | --- | --- | --- |
| 온보딩 | `onboarding/presentation/` login, terms, guardian, birth_year_picker, pet_pick, first_feed, first_point, notify_ask | 공통 (로그인 버튼만 어댑터, notify_ask 는 capabilities) | `age.dart`, `onboarding.dart` 단계 순서, `real_pet.dart` | `consents`, `set_birth_year`, `choose_pet`, `welcome_feed`, `set_real_pet` |
| 홈 | `home/home_screen.dart`, `today/today_tasks_view.dart` | 공통 | `today_tasks.dart`, `redemption/application/goal.dart` (목표 진행 바), 밥 시간 구간 | — (다른 기능 쿼리 조합) |
| 펫 | `pet/presentation/` pet_screen(1,195줄), feed_action, pet_stage_up, pet_grown, pet_news, cheering_pet, pet_art | 공통 | `pet.dart` (400개/단계, 2,000개 완성), `pet_lines.dart`, `affection.dart` | `feed_pet`, `play_with_pet`, `reset_affection`, `start_next_pet`, `game_pets`, `pet_affection` |
| 도감·꾸미기 | `pet_dex_screen`, `decor_shop_screen` | 공통 | `pet_dex.dart`, `decor.dart`, `decor_rewards.dart` | `pet_dex`, `buy_decor`, `equip_decor`, `claim_monthly_decor`, `decor_inventory` |
| 만보기 | `pet/application/steps.dart`, `data/steps_source.dart` | **앱만** | 걸음 → 먹이 환산 | `claim_food` |
| 혜택 | `benefit/benefit_screen.dart`, `today_points.dart` | 공통 | `today_points.dart` | — |
| 출석 | `rewards/presentation/attendance_reward_screen`, `attend_flow` | 공통 | `attendance.dart` (7일 주기, 스트릭 지키기) | `check_in`, `attendance_status` |
| 광고·미션 | `ad_bonus_screen`, `watch_ad`, `mission_box_sheet`, `core/ads/*` | 공통 (광고 표시는 어댑터) | `ads.dart`(쿨다운), `mission_box.dart`, `reward_rules.dart` | `claim_mission`, `open_today_box` + **신규 광고 보상 RPC** |
| 룰렛 | `roulette_screen`, `reward_odds_screen`, `odds_table` | 공통 | `roulette.dart` (표시만, 결과는 서버) | `roulette_odds_schedule`, `recent_roulette_wins` |
| 퀴즈 | `quiz/presentation/` quiz, quiz_series | 공통 | `quiz.dart`, `quiz_series.dart` | `today_quiz`, `submit_quiz`, `reveal_quiz`, `answer_series_question`, `quiz_series_progress` |
| 포인트 충전소 | `point_station_screen`, `offer_row`, `offer_sheets`, `application/offerwall.dart` (517줄) | **앱만** (토스는 메뉴 숨김) | 오퍼 정렬·상태 | 공급사 콜백 (Edge Function, 미구현) |
| 쇼핑 대기 | `shopping_waitlist.dart` | 공통 | — | `feature_waitlist` |
| 교환 | `redemption/presentation/` products, exchange, coupons, coupon, gift_share | 공통 (공유만 어댑터) — **토스 허용 여부 미정** | `catalog.dart` (1.2배·하루 마감), `goal.dart` | `reward_products`, `request_redemption`, `redemptions` |
| 포인트 내역 | `rewards/presentation/points_screen` | 공통 | `wallet.dart` (428줄, 내역 묶기) | `wallets`, `wallet_ledger`, `my_earned_points` |
| 알림함 | `inbox/` | 공통 | `inbox.dart` (90일), `push_copy.dart` | `inbox_items` |
| MY | `my/presentation/` my, badges, our_pet | 공통 | `badges.dart`, `my_record.dart`, `our_pet.dart` | `users` |
| 설정 | `settings/presentation/` settings, notices, withdraw + 알림 설정 | 공통 (알림 항목은 capabilities) | `notification_prefs.dart` (끌 수 없는 3종) | `notices`, `withdraw` |
| 고객센터 | `support/support_screen` | 공통 | — | `support_inquiries` |
| 리뷰 요청 | `review/` | **앱만** (스토어 리뷰) | `review_prompt.dart` | — |
| 공통 UI | `core/design/` tokens(392), widgets(1,039), feedback(542), flow_scaffold, app_icon, emoji | 공통 → `packages/ui` | — | — |
| 시안 | `app/gallery.dart`, `phone_frame.dart`, `Env.demo` | 6장 결정 | — | — |

**기획서에 없던 화면**: 도감·꾸미기, 퀴즈 시리즈, 배지, 우리 아이(실제 반려동물), 공지, 탈퇴, 쇼핑 대기, 리뷰 요청. 미니앱 1차 범위는 4장에서 확정했다 (도감·꾸미기·퀴즈 시리즈·배지는 2차).

## 3. 저장소 구조

기획서 구조를 따르되, 이 저장소에 맞게 두 군데를 바꾼다.

```
duck-project/
├─ apps/
│  ├─ toss/          앱인토스 미니앱 (Granite)
│  └─ app/           독립 앱 (RN CLI, 7단계에 만든다)
├─ packages/
│  ├─ features/  ui/  core/  api/  platform/
├─ supabase/         ← 기획서의 server/. Supabase CLI 가 이 이름을 기대하므로 그대로 둔다
├─ app/              ← Flutter. 8단계까지 그대로 두고 그 뒤 legacy/flutter 로 옮기거나 태그만 남긴다
└─ docs/
```

- 패키지 관리: **pnpm workspace** (Metro 심볼릭 링크 문제를 피하려고 `node-linker=hoisted`). Turborepo 는 패키지가 늘면 붙인다 (비용 0, 지금은 불필요)
- 타입: `supabase gen types typescript` → `packages/api/src/database.types.ts`. CI 에서 마이그레이션과 어긋나면 실패
- ESLint `no-restricted-imports`: `packages/*` 에서 `@apps-in-toss/*`, `@granite-js/*`, 광고·FCM SDK import 금지
- RN 버전: 미니앱 템플릿이 정하는 버전에 독립 앱을 맞춘다. 커뮤니티 사례는 RN 0.84 + `@apps-in-toss/framework` 2.x 조합이 많지만 공식 호환표는 없어서, **`granite init` 으로 만든 템플릿의 버전을 기준으로 고정**한다

## 4. 단계별 작업 (기획서 순서 그대로, 작업 단위로 쪼갬)

### 1주차 — 목록·뼈대
- [x] Flutter 목록 뽑기 (이 문서 2장)
- [x] 미니앱 1차 범위 확정 (2026-12-18) — 온보딩·홈·펫·출석·광고·퀴즈(오늘의 퀴즈)·룰렛·포인트 내역·알림함·MY·설정·고객센터. **도감·꾸미기·퀴즈 시리즈·배지는 2차** (8주 일정 유지). 교환은 1차 화면에 넣되 토스 허용 여부가 나올 때까지 기능 스위치로 끈다
- [x] pnpm 모노레포, `packages/*` 5개 껍데기, `apps/toss` (create-granite-app 1.0.45 템플릿 + `@apps-in-toss/framework` 2.10.13, RN 0.84.0 · React 19.2.3). `granite build` 번들 생성 확인
- [ ] 토스 샌드박스 앱에서 `pnpm --filter @dukbune/toss dev` 로 실제 화면 띄우기 — **보류: 토스 비즈니스(개발자) 계정·콘솔 앱 등록 뒤에 한다** (2026-12-18). 샌드박스 앱은 앱 목록에서 고른 앱만 열고, 로그인은 개발자 계정 + 토스 앱 푸시 인증이 필요하다
  - 안드로이드 샌드박스: `https://static.toss.im/appsintoss/rn-miniapp-real-release-protected.zip` (APK `viva.republica.toss.test`), `adb install -r -t <apk>` → `adb reverse tcp:8081 tcp:8081` → 앱에서 `intoss://<appName>`
  - 계정이 생기면 `granite.config.ts` 의 `appName` 을 콘솔 이름으로 바꾼다
- [x] CI 에 RN 잡 추가 (tsc, ESLint, Vitest, 토스 번들 빌드). 기존 Flutter·DB 잡 유지

### 2~3주차 — core·api·platform
- [ ] `core`: `reward_rules`, `pet`, `attendance`, `roulette`, `catalog`, `today_tasks`, `wallet`, `inbox`, `notification_prefs`, `badges` 를 순수 TS 로. **Flutter 테스트(47개) 중 규칙 테스트를 Vitest 로 같이 옮겨** 같은 결과가 나오는지 확인
- [ ] `api`: Supabase 클라이언트 + RPC 25개·조회 17곳 래핑, TanStack Query 훅 (`useWallet`, `usePet` …)
- [ ] `platform`: `auth / ads / banner / offerwall / share / notify / device / analytics / storage` 인터페이스 + `capabilities` + mock 구현. **storage 는 async**
- 진행 (2026-12-18)
  - [x] `core`: 보상·펫 성장·출석·밥 시간·오늘 할 일·목표·룰렛·기프티콘 만료·지갑·알림함·알림 설정·배지 (Flutter 테스트 케이스 포함 Vitest 30개)
  - [x] `api`: `database.types.ts` (원격 dev 에서 생성), 도메인별 호출(`createApi`), 쿼리 키. TanStack Query 훅은 화면 작업 때 `features` 에서
  - [x] 서버: `20261226000001_ad_placements.sql` + pgTAP — **로컬 DB 에서 아직 못 돌림** (Docker 데몬 오류). dev 원격에도 안 올림
  - [ ] Flutter 앱의 `quiz.dart`·`offerwall.dart`·`decor*.dart`·`affection.dart`·`pet_dex.dart` 규칙은 2차 화면과 함께 옮긴다
- [ ] **서버 작업** (기존 테이블 위에 더한다)
  - `ad_placements` 테이블 (기획서 6쪽 열 그대로) + 채널별 조회 RPC
  - `feature_flags` 에 `channel` 열 추가 (기본값 `all`)
  - `claim_ad_reward(placement, token)` RPC — 하루 횟수·쿨다운을 **서버가** 센다. 지금 앱 `DayStore` 로 세는 부분은 표시용으로만 남긴다
  - 토스 로그인용 Edge Function: 토스 인가 코드 → 토스 사용자 키 → `auth_links(provider='toss')` → Supabase 세션 발급. ※ 로컬 `edge_runtime` 을 꺼 둔 상태라(`decisions.md`) CLI 업그레이드부터

### 4~6주차 — 미니앱 화면
- [ ] `packages/ui`: `tokens.dart` → 색·글자 토큰, `widgets.dart`·`feedback.dart` 의 버튼·카드·시트·토스트. TDS(`@toss/tds-react-native`)를 쓸지 자체 컴포넌트를 쓸지 1주차에 정한다 — 독립 앱에서도 돌아야 하므로 **자체 컴포넌트 권장**
- [ ] `packages/features`: 2장 표 순서대로 온보딩 → 홈 → 펫 → 혜택(출석·광고·퀴즈·룰렛) → 교환 → MY. 화면은 `usePlatform()` 과 `api` 훅만 쓴다
- [ ] `apps/toss`: Granite 라우트 등록 + 토스 어댑터 (로그인, `loadFullScreenAd/showFullScreenAd` 의 `userEarnedReward` 때만 `claim_ad_reward`, 배너, 공유 링크, Storage)
- [ ] 애니메이션(먹이 주기·단계 상승·룰렛)은 `Animated` 로. 넣는 라이브러리마다 **미니앱 샌드박스에서 먼저 실행** 확인

4주차 진행 (2026-12-18, 브랜치 `feat/rn-screens`):
- [x] `ui`: 토큰 전부(색은 `tokens.dart` 에서 스크립트로 뽑음) + `Text`·`Tap`·`Icon`(react-native-svg, 토스 앱 내장)·`Emoji`·버튼·진행 막대/원·말풍선·`FlowScaffold`·목록 행·체크박스. 자체 컴포넌트로 만들었다
- [x] `features` 틀: `AppProviders`(TanStack Query·API·시계·이동), 이동 약속 `Navigator`(앱이 훅으로 넣는다), 서버 훅(`useAttendance`·`useWallet`·`usePet`·`useWatchAd` 등), 온보딩 상태(Zustand)
- [x] `api`: 약관 동의 저장(`consents`), 오늘 광고 횟수(`ad_rewards` 를 그대로 읽음), 서버 없이 쓰는 `createMockApi`
- [x] 온보딩: 약관(출생연도) → 함께 사는 아이 → 펫 고르기 → 첫 먹이 → 첫 포인트('시작하기'에서 첫 출석까지 한다. Flutter 는 문구만 있고 출석은 안 했다) → (기기 알림을 쓸 수 있는 앱만) 알림 묻기. 토스 로그인은 토스가 하므로 로그인 화면은 없다
- [x] 홈: 더기 말풍선 · 펫 카드(먹이는 0.6초 모아 한 번에 보냄) · 포인트 카드 · 오늘 간식 카드(출석·광고). 걸음 수는 `capabilities.steps` 가 꺼지면 숨김
- [x] `apps/toss`: 라우트 6개, Granite 이동 어댑터, 렌더 테스트 9개
- [x] 홈 조각 (2026-12-19): 알림함 종 · 펫 오늘 소식(홈·펫 탭, 같은 날 같은 문구 안 나옴) · 오늘 할 일 카드(n/4, 열지 않은 상자 배지 → 상자 목록) · 미션 상자(광고 1번에 먹이 10개, 간식 광고와 따로 하루 5개, `ad_placements.mission_box`) · 오늘 상자(4칸 다 하면 `claim_food('today_box')` 먹이 5개)
  - 미션 상자는 **먹이만** 준다 (미니앱 광고 정책 ①). 기획서의 1~10P 는 광고사 서버 확인이 붙으면 `verify_ad_reward` 쪽으로 더한다 — 토스 채널 보상은 결정 대기
  - 광고를 낼 수 없으면(500명 전) 상자 칸을 빼고 오늘 할 일을 3칸으로 센다
- [x] "상자가 도착했어요" 시트 (12-19): 미션을 하면 바로 묻는다(광고 보고 열기 / 나중에 열기). 상자마다 하루 한 번, 광고를 낼 수 없으면 띄우지 않는다
- [x] 위 시트를 오늘 할 일 카드 안 안내로 바꿈 (12-20): 토스 검수가 화면 진입 직후 시트를 금지한다. 홈·혜택 재설계, 이모지 → SVG `Art`
- [x] 화면을 확정안(`product-plan.md`)에 다시 맞춤 (12-21): 옛 Flutter 시안에 맞추며 되돌아갔던 것들. 홈 제휴 광고 카드 빼기, 미션 상자·상자 목록, 애정도, 길게 눌러 먹이 주기, 혜택 세 덩어리·오늘 요약, 쇼핑 적립 신청, 예약된 확률 변경, 공지 종류, 끌 수 없는 알림
- [ ] 남은 홈 조각: 목표 상품·인기 기프티콘(교환 플래그 뒤)
- [ ] 약관 본문 화면('보기'), Pretendard 글꼴 번들, 이모지 그림(지금은 기기 이모지 글자)
- [ ] 실제 API 연결: 토스 로그인이 붙을 때까지 `apps/toss` 는 `createMockApi` 를 쓴다

5주차 진행 (2026-12-18, 브랜치 `feat/rn-benefits`):
- [x] `core`: 퀴즈 하루 상태(고른 보기·다시 풀기·정답 보기)와 기기 저장 형식, 애정도 레벨(낯가림~영원한 짝꿍)·하루 놀아주기 5번, 오늘 먹은 끼니
- [x] `api`: 퀴즈(`today_quiz`·`submit_quiz`·`reveal_quiz`) 타입, 애정도 읽기(`pet_affection`), 지갑에 오늘 먹인 양·시각. 가짜 API 를 서버와 맞춤: 같은 날 두 번 출석은 `already_checked_in`, 7일째 상자 +5P, 거절은 서버처럼 message 에 이유
- [x] 퀴즈: 맞히면 서버가 1P·먹이 5개. 틀리면 광고(`quiz_retry`) 보고 다시 풀기 또는 정답 보기. 서버에 오늘 푼 상태를 읽는 호출이 없어 기기에 하루 단위로 둔다(Flutter 와 같음). 기기 기록이 없어도 서버가 `already_answered` 로 막는다
- [x] 출석: 홈 '출석하기' → (어제 쉬어 끊겼으면) 연속 지키기 시트, 광고(`streak_protect`)를 끝까지 봐야 지킴 → 출석 보상 화면(도장 7칸·선물 상자)
- [x] 펫 방: 밥 시간 3칸 · 방(단계·배부름·쓰다듬기 하트) · 애정도와 놀아주기 · 먹이 주기 · 다 키우면 기프티콘 · 오늘 먹인 양. 홈 펫 카드에서 들어간다
- [x] `apps/toss`: 라우트 9개(`/pet`·`/quiz`·`/attendance` 추가), 렌더 테스트 20개(공용 `renderApp`)
- [ ] 룰렛: 서버에 돌리기 RPC 가 없다(Flutter 는 기기에서 뽑고 앱에서 포인트를 준다). "앱 요청만으로 포인트를 주지 않는다" 원칙상 서버 RPC 가 먼저 필요하고, 미니앱 광고 포인트 정책과 묶여 있어 보류
- [ ] 광고 자리 `quiz_retry`·`streak_protect` 는 보상이 없는 문 열기용이라 서버 `ad_placements` 에 행이 없다. 실제 광고 단위 ID 를 받을 때 함께 정한다
- [ ] 빠진 것: ~~퀴즈 정답 뒤 광고 보너스·'유익했어요'~~(12-19), 출석 상자 2배(정책상 보류)·이번 달 꾸미기 선물(2차), ~~펫 오늘 소식·오늘 할 일~~(12-19)·걸음 보상(앱만)·꾸미기(2차)

6주차 진행 (2026-12-18, 브랜치 `feat/rn-my`):
- [x] 하단 탭(홈·혜택·펫·MY): 한 화면 안에서 바꾸고, 한 번 연 탭은 상태를 유지한다. 홈 펫 카드는 펫 탭으로
- [x] 혜택 탭: 오늘 받은 포인트·먹이, 출석체크(도장 7칸), 광고 보고 먹이(홈과 같은 하루 횟수), 오늘의 퀴즈
- [x] 포인트 내역(서버 원장, 날짜별·적립/사용), 알림함(90일, 누르면 적힌 화면으로). 홈 종·포인트 카드에서 들어간다
- [x] MY(포인트·함께한 날·모은 포인트·우리 아이들) → 설정(공지사항·약관 및 정책·고객센터·탈퇴). 로그아웃은 우리 로그인을 쓰는 앱만
- [x] 탈퇴: 사라지는 것 → 이유(선택) → 확인 시트 → 서버 `withdraw` → 처음 화면
- [x] 고객센터: 자주 묻는 질문(교환·충전소는 그 기능이 켜진 채널만), 1:1 문의(5~1000자, 하루 10번은 서버가 막음)
- [x] `apps/toss`: 라우트 17개, 렌더 테스트 31개
- [ ] 교환(상품·교환·기프티콘함): 토스 허용 여부가 나올 때까지 미룸 (기능 스위치도 꺼져 있다)
- [ ] 빠진 것: ~~곧 사라질 포인트 안내, 알림 설정, 카카오톡 채널, 앱 버전·오픈소스 라이선스~~(12-19), 배지·도감·우리 아이 등록(2차)

7주차 진행 (2026-12-18, 브랜치 `feat/rn-toss-adapters`) — 계정 없이 할 수 있는 출시 준비: 토스 어댑터 실제 구현
- [x] 광고: `loadFullScreenAd` → `showFullScreenAd`, `userEarnedReward` 를 받고 닫혔을 때만 rewarded. 광고 그룹 id 는 서버 `ad_placements.ad_unit_ids.toss_ads`. 15초 안에 못 불러오면 `not_loaded`
- [x] 저장소(토스 Storage, 키 앞에 `dukbune.`) · 공유(토스 공유 링크 `intoss://dukbune` 를 메시지 끝에)
- [x] 로그인: `appLogin()` → Edge Function `toss-login`(mTLS 로 generate-token·login-me → `userKey`) → Supabase 세션. 토스 개인정보는 받지 않고 `userKey` 만 쓴다. 회원은 `auth_links(provider='toss')` 로 잇는다(`link_toss_user`)
- [x] 연결 끊기 콜백: Edge Function `toss-unlink`(Basic 인증, GET·POST) → 그 회원의 로그인 세션만 지운다(`end_toss_sessions`). 포인트·펫은 남긴다
- [x] 앱 시작 시 세션이 없으면 토스 로그인부터(`TossSessionGate`). `apps/toss/src/config.ts` 가 비어 있으면 지금처럼 가짜 API·가짜 플랫폼
- [x] 테스트: 어댑터·세션 확인 렌더 테스트 10개, Edge Function 순수 로직 Vitest 6개(`pnpm test:functions`), pgTAP `toss_login.test.sql`(Docker 필요, 아직 안 돌림)
- [x] 로컬 서버 검증 (2026-12-18): Supabase CLI 3.7.0 으로 올려 로컬 Edge Runtime 을 다시 켰다. 가짜 토스 서버(`scripts/toss-local`)로 `toss-login`·`toss-unlink` 를 실제 로컬 스택에서 15개 확인 — `generateLink`→`verifyOtp` 로 세션이 나오고, 그 세션으로 지갑 읽기·`choose_pet`·`welcome_feed` 가 되며, 다시 로그인해도 같은 회원, 연결 끊기 뒤 refresh 실패, 끊은 뒤 다시 로그인하면 같은 회원으로 이어진다. DB 테스트 전체(19개 파일, 196개) 통과
- [ ] 계정 생긴 뒤 확인: Supabase Edge Runtime 이 `Deno.createHttpClient({ cert, key })` mTLS 를 받는지, 콜백 Basic 인증 헤더 모양, `expiresIn` 숫자/문자
- [ ] 콘솔에서 받을 것: mTLS 인증서(`TOSS_MTLS_CERT`·`TOSS_MTLS_KEY`), 연결 끊기 콜백 주소·Basic 인증(`TOSS_UNLINK_BASIC_AUTH`), 광고 그룹 id(`ad_placements` 에 넣기), 앱 이름(`granite.config.ts` appName·공유 링크)
- [ ] analytics 어댑터(토스 콘솔 이벤트)는 콘솔 연결 뒤
- [x] 토스 검수 점검표 (2026-12-18): `docs/toss-review-checklist.md`. 출시를 막는 것 6개(진입 즉시 로그인, 뒤로가기 중복, '포인트' 명칭, 연결 끊기 뒤 데이터, '취소' 버튼, 탭바 형태)와 12/26 광고 정책(자연 유입 500명 전엔 광고 없음, 1005 면 광고 버튼 숨김)
- [x] 점검표에서 결정 없이 고칠 수 있는 5개 고침 (2026-12-18): 로그인 전 서비스 소개, 토스에서 자체 뒤로 버튼 숨김, '취소'→'닫기', 플로팅 탭바, 1005 면 광고 버튼·광고 권유 숨김
- [x] 웹 미리보기 (2026-12-19): `apps/web` (Vite + react-native-web), 화면 모음 `#/gallery` 32칸(12-19 홈 상자 2칸 추가). 이 과정에서 고친 것 — `Tap` 의 배치 속성(`flex`·`width`·`margin` 등)을 누르는 영역 바깥으로 옮김(줄 안 카드·탭바 칸이 늘어나지 않던 문제, 네이티브도 같은 구조), 토스에서 온보딩 단계 머리의 자체 뒤로 버튼 숨김(검수: 뒤로가기 중복)
- [x] 빠졌던 작은 기능 (2026-12-19): 퀴즈 정답 뒤 광고 보너스(먹이 10개, 홈 간식 광고와 같은 하루 10번)·'유익했어요'(기기에 남기고 분석 이벤트) · 곧 사라질 포인트(내역으로 앱이 계산, `expiringPoints`) · 알림 설정(기기 알림을 쓰는 앱만, 이 휴대폰에 저장) · 오픈소스 라이선스·앱 버전 · 고객센터 카카오톡 채널(단독 앱만, 채널이 없어 Flutter 처럼 '곧 열어요') · 약관 '보기'(약관 및 정책으로, 전문은 확정 뒤)
- [ ] 출석 상자 2배는 넣지 않음: 광고를 보면 **포인트**를 더 주는 기능이라, 정한 미니앱 광고 정책 ①(포인트는 광고사 확인이 있을 때만)과 맞지 않는다. 독립 앱에서 광고사 확인(SSV)이 붙을 때 서버 광고 자리로 만든다
- [ ] 남은 결정: 토스 채널 재화 이름('포인트' 금지), 연결 끊기 뒤 데이터 삭제 여부, 광고 없는 첫 500명의 먹이, 룰렛을 토스에서 뺄지

### 7~8주차 — 미니앱 검수·출시
- [ ] 샌드박스 테스트: 광고 보상이 서버 지급(`wallet_ledger`)까지 가는지가 출시 조건
- [ ] 토스 검수 제출

### 9~13주차 — 독립 앱
- [ ] `apps/app` 생성 (같은 RN 버전), React Navigation 라우트 등록
- [ ] 어댑터: 보상형 광고(TNK/애드팝콘), 오퍼월, 카카오·구글·애플 로그인, FCM + 로컬 알림, 헬스 커넥트 만보기, MMKV, 에어브릿지/앱스플라이어
- [ ] 2차 화면(도감·꾸미기·퀴즈 시리즈·배지·포인트 충전소·리뷰 요청) — 양쪽에 같이 배포, 미니앱은 기능 스위치로 결정
- [ ] 앱 ID `com.duckjuk.dukbune` 그대로 써서 Flutter 버전을 **업데이트로 덮는다** (Play 에 이미 올렸다면 서명 키 동일하게)
- [ ] 비공개 테스트 14일 → 출시 → Flutter `app/` 보관, CI 에서 Flutter 잡 제거

## 5. 기획서 일정에 대한 의견

- 기획서는 1명 8주(미니앱)로 잡았지만, 실제 화면은 기획서 표보다 1.5배쯤 많다 (2장 "기획서에 없던 화면"). → 1차 범위를 줄여 8주를 유지하기로 확정 (2026-12-18)
- 서버 쪽 신규 작업(광고 보상 RPC, 채널별 스위치, 토스 로그인 Edge Function)이 기획서 일정에 따로 없다 → 2~3주차에 넣었다
- 규칙 로직 일부(`wallet.dart`, `offerwall.dart`, `pet.dart`)는 화면 상태와 섞여 있어 떼어 내는 데 시간이 든다

## 6. 정할 것 (기획서 8쪽 + 코드에서 새로 나온 것)

| 항목 | 선택지 | 제안 |
| --- | --- | --- |
| 미니앱 기프티콘 교환 허용 (기획서) | 허용 / 토스포인트 지급 | 토스 문의 결과 대기. 교환 화면은 기능 스위치 뒤에 둔다 |
| 계정 연결 (기획서) | 따로 / 본인인증으로 합침 | 이미 `auth_links` 구조라 합치기 쉽다 → 합침 |
| 독립 앱 보상형 광고 (기획서) | TNK / 애드팝콘 | — |
| 웹 시안·`#/gallery` | 버린다 / Storybook / react-native-web | **react-native-web 으로 정함 (2026-12-19)** — `apps/web`. 같은 화면 코드를 가짜 API 로 돌려 Flutter 시안처럼 앱 전체를 눌러 보고 `#/gallery` 화면 모음도 그대로 둔다. Storybook 은 부품 단위라 흐름을 못 본다. Vercel 무료, `tool/deploy_rn_preview.sh` ([web-demo.md](web-demo.md)) |
| 공통 UI | TDS / 자체 | 자체 (독립 앱에서도 씀) |
| 미니앱 로컬 알림(밥 시간) | 없음 / 토스 푸시로 대체 | 토스 정책 확인 후 결정, 우선 capabilities 로 숨김 |
| Flutter 앱 출시 여부 | RN 전까지 Flutter 로 먼저 출시 / RN 만 출시 | 이중 작업을 피하려면 Flutter 출시는 멈춘다 |
| 미니앱 광고 포인트 | ① 먹이만 주고 포인트는 광고사 확인이 있을 때만 / ② 토스 `userEarnedReward` 만 믿고 하루 한도 안에서 포인트 지급 | `claim_ad_reward` 는 ①로 만들었다 (기존 "교환 포인트는 앱 요청만으로 주지 않는다" 원칙). 토스 보상형 광고는 서버 확인이 없어 ①이면 미니앱 광고는 먹이만 준다 |
