# 시안 둘러보기 웹 (Vercel 배포)

앱 시안을 링크 하나로 어디서나 볼 수 있게, Flutter 앱을 **웹으로 빌드해 Vercel 에 올린다.**
폰 브라우저에서는 앱처럼 화면 전체로, PC 에서는 가운데 폰 크기 틀 안에 보인다.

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
미리보기를 누르면 원래 크기로 열리고 그 안에서 직접 눌러 볼 수 있다. 칸마다 상태가 따로라 서로 영향을 주지 않는다.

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
