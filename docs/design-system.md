# 디자인 시스템

값은 [`app/lib/core/design/tokens.dart`](../app/lib/core/design/tokens.dart) 한 곳에만 있다. 화면 코드는 숫자 대신 이름을 쓴다.
`test/core/design_tokens_test.dart` 가 색·글자 크기·줄 높이·간격·모서리·크기·위치·선 굵기·애니메이션 시간을 화면 코드에 숫자로 적으면 실패시킨다.
한 화면에서만 쓰는 값은 그 파일 맨 아래 `const _이름 = 값;` 으로 두면 통과한다.
RN 화면은 같은 이름·값의 [`packages/ui/src/tokens.ts`](../packages/ui/src/tokens.ts) 를 쓴다. 다른 점은 아래 [RN](#rn-packagesui) 에 적었다.

| 무엇 | 클래스 | 예 |
| --- | --- | --- |
| 색 | `AppColors` | `AppColors.primary`, `AppColors.onPrimary`, `AppColors.sub` |
| 글자 크기 | `AppFontSize` | `AppText.of(AppFontSize.body, weight: W.bold)` |
| 간격 | `AppSpace` | `EdgeInsets.all(AppSpace.s20)`, `SizedBox(height: AppSpace.s12)` |
| 모서리 | `AppRadius` | `AppRadius.card`, `AppRadius.pill` |
| 고정 크기 | `AppSize` | `AppSize.ctaHeight`, `AppSize.buttonSm`, `AppSize.iconButton` |
| 줄 높이 | `AppLeading` | `AppText.of(AppFontSize.body, leading: AppLeading.normal)` (display 1.2 · tight 1.35 · normal 1.45 · relaxed 1.6) |
| 아이콘 크기 | `AppIconSize` | `AppIcon(icon, size: AppIconSize.sm)` (xs 16 · sm 20 · md 22 · lg 24 · xl 28 · xxl 32) |
| 아이콘 선 굵기 | `AppIconStroke` | `AppIcon(icon, strokeWidth: AppIconStroke.bold)` (light 1.8 · regular 2 · bold 2.6 · heavy 3) |
| 선 두께 | `AppStroke` | `Border.all(color: …, width: AppStroke.selected)` |
| 애니메이션 시간 | `AppDuration` | `AppDuration.press`, `AppDuration.fast`, `AppDuration.sheetIn` |

## 브랜드 색 바꾸기

```bash
python3 tool/brand.py "#E9781F" --dry-run   # 팔레트와 명암비만 확인
python3 tool/brand.py "#E9781F"             # 적용
```

기준색 하나에서 나머지를 계산한다.

- `tokens.dart` 의 `BRAND` 구간: 진한·연한 단계, 브랜드색 위 글자색, 어두운 강조 카드 색
- RN `packages/ui/src/tokens.ts` 의 `BRAND` 구간과 `apps/toss/granite.config.ts` 의 `primaryColor`
- 앱 아이콘·스플래시 이미지(`app/assets/icon`)와 `pubspec.yaml` 배경색
- Android·iOS 아이콘·스플래시 리소스 (`flutter_launcher_icons`, `flutter_native_splash`)

명암비 규칙
- 브랜드색 위 글자(`onPrimary`)는 흰색이 4.5:1 을 넘으면 흰색, 아니면 대비가 큰 쪽(흰색/먹색). `--on-primary white|dark` 로 고정할 수 있다.
- `primaryStrong`(흰 바탕·연한 브랜드 바탕 위 글자)은 4.5:1 이 될 때까지 어둡게 한다.

지금 색(`#F26B1D`)은 `--on-primary white` 로 만들었다. 다시 돌릴 때 이 옵션을 빼면 버튼 글자가 먹색이 된다.

바꾼 뒤 `fvm flutter test` 와 `pnpm --filter @dukbune/ui test` 로 명암비를 확인한다. 기존 파랑 값들은 시안에서 손으로 고른 값이라, 파랑으로 스크립트를 다시 돌리면 진한 단계가 1~2% 달라진다.

## 색 이름 규칙

- 브랜드에 따라 바뀌는 색은 `BRAND` 구간 안에만 둔다. 색 이름이 아닌 역할 이름을 쓴다 (`navy` 가 아니라 `inverse`).
- `onPrimary` 는 브랜드색 채움 위, `onFill` 은 먹색·정답·오답처럼 브랜드가 아닌 채움 위 흰 글자.
- `tile*`, `room*` 은 그림용 파스텔이라 테마와 상관없다. `kakao*`, `google*` 은 다른 회사 색이라 바꾸지 않는다.

## 글자 크기 단계

`caption2`(12) · `caption`(13) · `label`(14) · `body`(15) · `bodyLarge`(16) · `subtitle`(17) · `title5`(18) · `title4`(19) · `title3`(20) · `title2`(21) · `title1`(22) · `headline3`(23) · `headline2`(24) · `headline1`(26) · `display2`(30) · `display1`(34) · `hero`(44)

시안의 크기를 그대로 옮겨 17단계다. 비슷한 크기(19/20, 21/22/23)를 합치면 더 단순해지지만 화면이 1px 씩 바뀌므로 디자인 결정이 필요하다.

## 간격

`AppSpace.s2` ~ `s60` 은 이름이 곧 값이다(2·4·6·…·24·28·32·36·40·44·48·60). 화면의 느낌을 정하는 값은 역할 이름(`cardPad`, `sectionGap`)으로 둔다.
한 화면에서만 쓰는 큰 값(헤더 높이 등)은 그 파일 아래 이름 있는 상수로 둔다.

## 크기·위치·시간

- 두 화면 이상에서 같은 뜻으로 쓰는 크기는 `AppSize`, 아이콘은 `AppIconSize`, 애니메이션 시간은 `AppDuration` 에 둔다.
- 그림 크기(이모지·타일), 펫 방처럼 그림 안의 위치는 화면마다 달라서 그 파일 아래 이름 있는 상수로 둔다.
- `Positioned` 의 여백성 위치(8·12·16·20 등)는 `AppSpace` 를 쓴다.
- 아이콘은 `AppIconSize` 단계 밖의 크기를 쓰지 않는다. 그림처럼 쓰는 큰 이모지는 `Emoji` 로 파일 상수 크기를 쓴다.

## 줄 높이

줄 높이는 픽셀이 아니라 글자 크기에 곱하는 배수(`AppLeading`)로 정한다. 글자 크기 단계를 바꿔도 줄 간격 비율이 유지된다.

- `display`: 광고 보너스처럼 아주 큰 숫자
- `tight`: 제목, 두 줄짜리 큰 글자
- `normal`: 본문·안내 문구·말풍선
- `relaxed`: 공지 본문, 로그인 설명처럼 길게 읽는 글

## RN (packages/ui)

- 기준은 Flutter 화면 모음(https://dukbune-demo.vercel.app/#/gallery, 커밋 `e378a52`)이다. 색·글자 크기·간격·모서리 이름과 값은 `tokens.ts` 가 Flutter `tokens.dart` 와 같다.
- `packages/ui/test/design-tokens.test.ts` 가 세 가지를 지킨다 (`pnpm --filter @dukbune/ui test`).
  - `tokens.ts` 와 `tokens.dart` 의 이름·값이 같다. RN 에만 있는 이름은 `stroke.line`(1), `leading.base`(1.43) 둘뿐이다
  - 화면 코드에 색·크기·간격·모서리·위치·선 굵기·시간을 숫자로 적지 않는다. 한 화면에서만 쓰는 값은 파일 위쪽에 `const 이름 = 값;` 한 줄로 둔다
  - 글자색과 바탕색의 명암비 (작은 글자 4.5:1, 큰 글자 3:1)
- 움직임은 `motion.tsx` 의 부품을 쓴다. 시간·거리·곡선이 Flutter `feedback.dart` 와 같고, 움직임 줄이기를 켜면 바로 끝난 모습을 보여 준다.
  - `PopIn` 보상·도장이 튀어나옴 · `RiseIn` 아래에서 떠오름 · `Bounce` 먹이 먹은 펫 · `Nudge` 버튼 눈길 끌기(3번) · `FloatUp` 하트
  - `CountUp` 이전 값에서 새 값으로. 처음부터 올라가게 하려면 `begin={0}` · `FlashText` 잠깐 다른 글자 · `SwitchText` 글자가 바뀔 때 커지며 들어옴
- 손에 느낌이 필요한 순간(먹이 주기, 보상 받기)은 `useRewardHaptic`, 보상 결과 화면은 `useHapticOnShow` (`features/src/app/haptics.ts`). 진동은 `platform.haptics` 가 맡는다.
- 누르는 것은 `Tap`. 누르는 동안 회색 막이 깔린다. 글자 링크·그림 타일은 `plain`, 주 버튼·카드는 `scaleOnPress`.
- 포인트 글자는 `formatPoint(1200)` → `1,200P`. 가로 목록을 한 칸씩 멈추게 하려면 `snapTo(칸 너비 + 간격)`.
- 글자 굵기는 heavy(800)까지 쓴다 (화면 제목·큰 숫자·주 버튼).
- 줄 높이를 따로 적지 않은 글자는 1.43배다 (`leading.base`, Flutter 가 물려주는 기본값). 소수점은 반올림한다.
- 작은 버튼·글자 링크도 누르는 칸은 48 이상으로 잡는다. 보이는 모양은 그 안에 그린다.
- 좁은 칸에서 넘치는 글은 `FitBox` 로 줄인다 (Flutter `FittedBox.scaleDown`).
- 줄바꿈은 낱말 단위로 한다 (`keepAll`). Flutter 는 낱말 중간에서 끊기도 한다.
- 화면 모음 미리보기(`apps/web`)의 번호는 Flutter 화면 모음과 같다. 같은 번호(`#/gallery/1-0`)를 나란히 열어 비교한다.
- 휴대폰의 큰 글자 설정을 따라간다. 본문은 끝까지, headline·display 는 1.5배, 자리가 정해진 곳(`Text compact`: 탭·머리 제목·출석 도장)은 1.35배까지 커진다.
  - 글자가 든 칸은 `height` 대신 `minHeight` + 위아래 여백으로 잡는다
  - 글자 둘이 나란한 줄은 `flexWrap` 으로 넘치면 아래로 내려가게 한다
  - 미리보기 주소에 `?font=2` 를 붙여 확인한다 (360 너비에서)
- 서버 값을 아직 못 받았으면 0P 같은 기본값을 보여 주지 않는다. `loadOf` + `LoadView` (`features/src/app/load.tsx`)로 불러오는 중·연결 실패·다시 시도를 그린다.
  - 설정·고객센터로 가는 길은 막지 않는다 (MY 는 카드로만 알린다)
  - 누른 뒤 기다리는 버튼은 글자를 '…하는 중…' 으로 바꾼다
  - 포인트·먹이가 걸린 요청은 실패하면 꼭 알리고, 다시 보낼 때 같은 요청 번호를 쓴다
- 화면 낭독기(VoiceOver·TalkBack)로도 같은 내용을 알 수 있어야 한다
  - 저절로 뜨는 안내·오류 글자는 `<Text announce="show">`. `accessibilityLiveRegion` 만 쓰면 아이폰에서 읽지 않는다. 글자가 여러 개면 `<Announce text>`
  - 누를 수 있을 때도 없을 때도 있는 줄은 `TapOrView` (누를 게 없으면 버튼으로 읽지 않는다)
  - 버튼 라벨에는 줄 안에 보이는 값(보상·종류·날짜)을 모두 넣는다. 라벨이 있으면 안의 글자는 읽지 않는다
  - 체크·라디오는 `checked`, 탭은 `selected`. 묶음 제목에는 `accessibilityRole="header"`
  - 화면마다 읽는 순서는 `apps/toss/src/testing/spoken.ts` 로 뽑아 본다
- 채운 주황 버튼은 Flutter 화면과 같은 자리에만 쓴다. 새로 늘리지 않는다.
- 그림은 세 가지로 나눈다.
  - `Icon`: 24 선 아이콘 (이동·닫기·탭)
  - `Emoji`: 색 그림. 기기 이모지 글자 대신 SVG 로 그린다. 새 그림은 `tool/gen_emoji.py` 에 이름을 더해 만든다
  - `PetArt`: 펫. 18장의 3D 그림이 나오면 이 파일만 바꾼다
- 화면에 들어오자마자 시트를 띄우지 않는다 (토스 검수). 알릴 것은 카드 안에 둔다.
