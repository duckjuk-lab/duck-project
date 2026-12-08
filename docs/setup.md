# 개발 환경 세팅

두 개발자 PC 를 같은 버전으로 맞추는 절차. 완료 기준(S0): 두 PC 에서 같은 앱이 실행되고 테스트가 통과한다.

## 1. 고정 버전

| 도구 | 버전 | 고정 위치 |
| --- | --- | --- |
| Flutter | 3.50.1 (Dart 3.14) | `.fvmrc` |
| Supabase CLI | 3.5.0 | CI(`.github/workflows/ci.yml`) |
| Postgres | 17 | `supabase/config.jsonc` |
| JDK | 17 이상 (Android Studio 내장 JBR 권장) | `app/android/app/build.gradle.kts` |
| 패키지 | — | `app/pubspec.lock` (커밋) |

## 2. 설치 (macOS)

```bash
brew tap leoafarias/fvm && brew install fvm
brew install supabase/tap/supabase
npm install -g firebase-tools
fvm install            # .fvmrc 의 Flutter 설치
fvm dart pub global activate flutterfire_cli
```

- Docker Desktop: 로컬 Supabase 용
- Android Studio stable: SDK Platform·Build Tools·**Command-line Tools**·에뮬레이터 설치
  - Android Studio 없이 하려면: `brew install --cask android-commandlinetools` 후
    `sdkmanager --sdk_root=$HOME/Library/Android/sdk "cmdline-tools;latest"`
- 이후 `fvm flutter doctor --android-licenses` 로 라이선스 동의

### 에뮬레이터 (팀 공통)

화면 시안 비교용으로 Pixel 8 (1080×2400, 420dpi → 약 412×915 dp) 을 쓴다.

```bash
SDK=$HOME/Library/Android/sdk
$SDK/cmdline-tools/latest/bin/sdkmanager "system-images;android-34;google_apis;arm64-v8a"   # Intel Mac 은 x86_64
echo no | $SDK/cmdline-tools/latest/bin/avdmanager create avd \
  -n duck_pixel_8_api34 -k "system-images;android-34;google_apis;arm64-v8a" -d pixel_8
fvm flutter emulators --launch duck_pixel_8_api34
```
- 셸에서 `flutter` 대신 항상 `fvm flutter` 를 쓴다. VS Code 는 `.vscode/settings.json` 이 `.fvm/flutter_sdk` 를 가리킨다.

확인:

```bash
fvm flutter doctor -v
```

## 3. 로컬 실행

```bash
# DB (Docker 실행 상태에서)
supabase start             # 마이그레이션 + seed.sql 적용
supabase status            # API URL, Publishable key 확인

# 앱
cd app
cp env/local.example.json env/local.json   # Publishable key 붙여넣기
fvm flutter pub get
fvm flutter run --dart-define-from-file=env/local.json
```

- Android 에뮬레이터에서 호스트 PC 는 `10.0.2.2`. 실기기는 PC 의 LAN IP 로 바꾼다.
- 로컬 DB 에는 가상 보상·테스트 계정만 둔다.
- Supabase Studio: http://127.0.0.1:54323

## 4. 검증 (PR 전)

```bash
cd app && fvm dart format lib test && fvm flutter analyze && fvm flutter test
cd .. && supabase db reset && supabase test db
```

## 5. 환경 분리

| 환경 | Supabase | Firebase | 앱 설정 파일 |
| --- | --- | --- | --- |
| local | Docker (`supabase start`) | 끔 (`FIREBASE_ENABLED=false`) | `env/local.json` |
| dev | 무료 원격 프로젝트 (필요 시) | dev 프로젝트 | `env/dev.json` |
| prod | 별도 Pro 프로젝트 | prod 프로젝트 | `env/prod.json` |

- `env/*.json` 은 Git 에 올리지 않는다. `*.example.json` 만 커밋한다.
- 앱에는 공개 값(URL, publishable key)만 넣는다. service_role/secret key, 광고·교환 secret, 서명 키는 서버(`supabase secrets set`) 또는 GitHub Actions Secret 에만 둔다.

### 원격 Supabase 연결 (dev/prod 생성 후)

```bash
supabase login
supabase link --project-ref <project-ref>
supabase db push            # 마이그레이션 적용 (스테이징 검증 후 운영)
```

### Firebase 연결 (프로젝트 생성 후)

```bash
firebase login
cd app
flutterfire configure --project=<firebase-project-id> --platforms=android,ios \
  --android-package-name=com.example.duck_app --ios-bundle-id=com.example.duckApp
```

`lib/firebase_options.dart` 가 덮어써진다. 그 뒤 `env/<환경>.json` 의 `FIREBASE_ENABLED` 를 `true` 로 바꾼다.
dev/prod 를 다른 Firebase 프로젝트로 나눌 때는 `--out` 옵션으로 파일을 분리하고 `bootstrap.dart` 에서 `Env.appEnv` 로 고른다.

## 6. Git 규칙

- `main` 보호 브랜치 + 기능별 짧은 브랜치 → PR → CI 통과 → 머지
- 금전성 보상·권한·DB 변경은 상대방 리뷰 필수 (`.github/pull_request_template.md`)
- GitHub 저장소를 만든 뒤 Settings → Branches 에서 `main` 에 "Require a pull request", "Require status checks (CI)" 를 켠다.
