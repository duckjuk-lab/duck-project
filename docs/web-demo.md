# 화면 미리보기 웹 (Vercel 배포)

앱 화면을 링크 하나로 어디서나 볼 수 있게 웹으로 빌드해 Vercel 에 올린다.
폰 브라우저에서는 앱처럼 화면 전체로, PC 에서는 가운데 폰 크기 틀 안에 보인다.

> **2026-12-19부터 RN 판(`apps/web`)이 기본이다.** 아래 0장. Flutter 판(1~5장)은 Flutter 앱을 보관할 때까지 남겨 둔다.

## 0. RN 판 (`apps/web`, react-native-web)

`packages/features` 의 화면을 그대로 react-native-web 으로 그린다. 토스 미니앱·독립 앱과 **같은 화면 코드**라 따로 고칠 것이 없다.

| 항목 | 내용 |
| --- | --- |
| 데이터 | 서버 없이 `createMockApi` (예시 퀴즈·알림·공지 등). 광고는 가짜 광고로 바로 보상 |
| 채널 | 기본은 토스. 맨 위 막대는 토스 앱이 그리는 내비게이션 바 흉내(뒤로·⋯·✕)이고, 그래서 화면의 자체 뒤로 버튼은 숨는다 (토스 검수). 단독 앱 모습은 화면 모음 "특별한 상태"에 있다 |
| 새로고침 | 처음 상태로 돌아간다 |
| 크기 | 빌드 결과 약 0.5MB (Flutter 판은 약 50MB) |
| 주소 | `#/` 앱 처음부터(온보딩 마친 회원) · `#/gallery` 화면 모음 · `#/gallery/<칸 id>` 그 칸을 앱처럼 연다 (예: `#/gallery/quiz`). 칸 id 는 이름이라 칸을 넣고 빼도 주소가 밀리지 않는다 |

- 화면 목록: `apps/web/src/scenarios.ts`. 새 화면을 만들면 `apps/web/src/screens.tsx`(경로 → 화면)와 여기에 넣는다. 처음 상태가 필요하면 `setup` 으로 가짜 API 를 미리 움직인다 (예: 출석 뒤)
- 'react-native' 는 `apps/web/src/react-native-shim.tsx` 로 바꿔 쓴다: react-native-web + react-native-svg 가 찾는 `Touchable` + 폰 틀 안에 뜨는 `Modal`
- 웹에서만 깨지는 화면이 있으면 먼저 `Tap` 처럼 공용 부품을 의심한다 (예: 누르는 영역의 `flex` 는 바깥에 있어야 줄 안에서 늘어난다)

### 큰 글자로 보기

주소의 `#` 앞에 `?font=1.6` 처럼 붙이면 휴대폰 글자 크기를 키운 것처럼 보여 준다 (1~2, 예: `/?font=2#/gallery/home`). 웹은 휴대폰 글자 설정을 따르지 않아 미리보기에서 흉내 낸다.

### 느리거나 끊긴 네트워크로 보기

주소의 `#` 앞에 붙인다 (예: `/?net=off#/gallery/home`). `font` 와 같이 쓸 수 있다 (`/?net=off&font=2#/...`).

- `?net=slow`: 모든 요청이 7초 걸린다
- `?net=off`: 모든 요청이 실패한다
- `?net=send`: 읽기는 되고 출석·먹이·퀴즈·문의 같은 보내기만 실패한다

### 로컬에서 보기

```bash
pnpm --filter @dukbune/web dev
```

http://localhost:5173 (Claude 데스크톱 앱에서는 `.claude/launch.json` 의 `web-preview`, 5178)

### 배포

```bash
tool/deploy_rn_preview.sh --prod
```

- 처음 실행하면 Vercel 에 `dukbune-preview` 프로젝트가 만들어지고 연결 정보가 `.deploy/dukbune-preview/.vercel` 에 저장된다 (git 에 올리지 않음). 고정 주소는 `https://dukbune-preview.vercel.app` (이름이 이미 있으면 Vercel 이 뒤에 글자를 붙인다)
- 예전 Flutter 주소(`dukbune-demo`)를 RN 판으로 바꾸려면 `DEPLOY_NAME=dukbune-demo tool/deploy_rn_preview.sh --prod`
- 빌드 결과에 서버 주소·키(`supabase.co`·`sb_publishable`·`sb_secret`·`service_role`)가 보이면 배포를 멈춘다
- 링크 공개 범위·내리는 법은 5장과 같다

### 테스트 사이트 (개발 DB 에 붙은 앱)

https://dukbune-test.vercel.app — 화면 모음과 같은 화면 코드에 **개발 DB(`duck-dev`)** 를 붙였다. 테스트 계정으로 로그인해 며칠씩 써 보는 용도.

| 항목 | 내용 |
| --- | --- |
| 로그인 | 이메일·비밀번호. 사이트에 가입은 없다. 계정은 Supabase `duck-dev` → Authentication → Users → **Add user** 에서 만들고 **Auto Confirm User** 를 켠다 |
| 저장되는 것 | 동의·펫·출석·퀴즈·먹이·미션 상자·애정도·관심 등록·문의 (전부 서버 RPC). 목표 상품과 연 상자 표시는 그 브라우저에만 |
| 광고 | 가짜. 누르면 끝까지 봤는지 묻고, 봤다고 하면 서버가 먹이를 실제로 준다 |
| 준비 중 | 룰렛·충전소·광고 포인트·기프티콘 발급 |
| 탈퇴 | 진짜로 지운다. 계정도 사라지므로 처음부터 다시 보려면 계정을 새로 만든다 |

```bash
tool/deploy_rn_test.sh --prod
```

- 서버 주소와 공개 키는 `app/env/dev.json` 에서 읽는다. 개발 환경이 아니거나 공개 키가 아니면 멈춘다. 비밀 키는 절대 넣지 않는다
- 화면 모음(`dukbune-preview`)에는 여전히 서버 주소·키가 들어가지 않는다
- 로컬에서 볼 때: `BUILD_ONLY=1 tool/deploy_rn_test.sh` 뒤 `pnpm --filter @dukbune/web exec vite preview --outDir dist-test`

---

## Flutter 판

## 1. 어떻게 동작하나

| 항목 | 내용 |
| --- | --- |
| 빌드 | `flutter build web --dart-define=DEMO=true`. `env/*.json` 을 쓰지 않는다 |
| 데이터 | 서버(Supabase) 없이 앱 안의 예시 데이터 (포인트 12,480P, 충전소 미션 9개 등) |
| 로그인 | 건너뛴다. 로그인·온보딩을 마친 상태로 홈부터 열린다 (`Env.demo`) |
| 새로고침 | 처음 상태로 돌아간다. 누른 기록은 저장하지 않는다 |
| Firebase | 웹에서는 켜지 않는다 (Crashlytics 가 웹을 지원하지 않음) |
| PC 화면 | `PhoneFrame` 이 390 x 844 폰 크기 틀로 보여 준다. 폰 브라우저·앱에서는 아무 일도 하지 않는다 |
| 주소 | `https://<프로젝트>.vercel.app/#/home` 처럼 `#/` 뒤에 화면 경로가 붙는다. 화면 주소를 바로 공유할 수 있다 (예: `#/point-station`) |

### 화면 모음 (`#/gallery`)

`https://<프로젝트>.vercel.app/#/gallery` 를 열면 모든 화면(온보딩·탭·보상·교환·MY·고객센터)과
평소엔 보기 어려운 상태(밥 시간, 연속이 끊김, 포인트·광고 모자람, 발송 준비 중 등)를 한 페이지에 작게 모아 보여 준다.
미리보기를 누르면 그 화면이 실제 앱처럼 화면 전체로 열린다 (폰에서는 꽉 채워, PC 에서는 가운데 폰 틀에).
그 안에서 탭·화면 이동·시트까지 앱과 똑같이 눌러 볼 수 있다. 칸마다 상태가 따로라 서로 영향을 주지 않고, 열 때마다 처음 상태다.

- 목록으로 돌아가기: 오른쪽 아래 `목록` 버튼, 또는 브라우저 뒤로가기(폰의 뒤로 버튼·뒤로 밀기). 보던 스크롤 위치 그대로 돌아온다
  - 폰: 화면 오른쪽 끝에 붙은 손잡이. 처음 1.8초만 `‹ 목록` 으로 펼쳐 보였다가 `‹` 만 남기고 접힌다 (앱 화면을 덜 가리게)
  - PC: 폰 틀 바깥 창 오른쪽 아래의 흰 `목록` 버튼
- 연 화면의 주소는 `#/gallery/<묶음>-<칸>` (예: `#/gallery/1-0` = 홈). 이 주소를 공유하면 그 화면부터 열린다.
  번호는 `gallerySections` 순서라 칸을 중간에 넣으면 뒤 번호가 밀린다
- 연 화면 안에서 다른 화면으로 넘어가도 주소는 바뀌지 않는다. 브라우저 뒤로가기는 앱 안의 이전 화면이 아니라 목록으로 간다 (앱 안에서 돌아가려면 화면의 뒤로 버튼)

- 화면 목록은 `app/lib/app/gallery.dart` 의 `gallerySections`. 새 화면을 만들면 여기에도 넣는다
- 앱이 열린 탭에서 주소만 `#/gallery` 로 바꾸면 안 열린다. 새 탭으로 열거나 새로고침한다

서버 주소·키가 빌드에 들어가지 않으므로 링크가 퍼져도 dev 서버에는 영향이 없다.
배포 스크립트는 빌드 결과에 서버 주소·키가 보이면 배포를 멈춘다.

## 2. 처음 한 번 준비

1. Vercel 무료(Hobby) 계정 만들기: https://vercel.com/signup (GitHub 계정으로 가입하면 편하다)
2. 터미널에서 Vercel CLI 로그인

   ```bash
   vercel login
   ```

   브라우저가 열리면 로그인한다. CLI 가 없으면 `npm i -g vercel` 로 설치한다.

## 3. 배포

저장소 루트에서:

```bash
tool/deploy_web_demo.sh --prod
```

- 처음 실행하면 Vercel 에 `dukbune-demo` 프로젝트가 만들어지고, 연결 정보가 `.deploy/dukbune-demo/.vercel` 에 저장된다 (git 에 올리지 않음).
- 끝나면 터미널에 주소가 나온다. `--prod` 로 올리면 고정 주소 `https://dukbune-demo.vercel.app` (이름이 이미 있으면 Vercel 이 뒤에 글자를 붙인다).
- `--prod` 없이 올리면 배포마다 새 미리보기 주소가 생긴다. 고치기 전 시안을 남겨 두고 비교할 때 쓴다.

**시안을 고친 뒤에는 같은 명령을 다시 실행하면 된다.** 같은 고정 주소가 새 시안으로 바뀐다.

## 4. 로컬에서 먼저 보기

```bash
cd app && fvm flutter build web --release --dart-define=DEMO=true
```

```bash
cd app/build/web && python3 -m http.server 8765
```

브라우저에서 http://localhost:8765 를 연다.

## 5. 알아 둘 것

- **링크를 아는 사람은 누구나 볼 수 있다.** 고정 주소(production)에 비밀번호를 거는 기능은 Vercel 유료(Pro) 플랜이다. 무료 플랜의 "Vercel Authentication" 보호는 미리보기 주소만 막는다. 외부에 보이면 안 되는 내용(실제 광고주명, 계약 조건 등)은 시안에 넣지 않는다.
- 공개 링크를 내리려면 Vercel 대시보드 → 프로젝트 → Settings → 맨 아래 Delete Project.
- 첫 로딩이 조금 걸린다 (빌드 결과 약 50MB 중 처음에 필요한 것만 받는다). 두 번째부터는 캐시로 빠르다.
- 웹은 시안 확인용이다. 출시는 안드로이드 앱만 한다. 웹에서만 깨지는 화면은 앱 버그가 아닐 수 있다.
- 서버와 연결된 실제 동작(로그인, 지갑 잔액, 콜백 지급)은 웹 시안으로 확인할 수 없다. 에뮬레이터에서 `env/dev.json` 으로 확인한다.
