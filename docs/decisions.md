# 결정 사항 / 미확정 사항

## 확정 (v0.1 문서 기준)

- 모바일: Flutter + Riverpod + GoRouter, Android 우선 (ios/ 유지)
- 백엔드: Supabase(PostgreSQL) — Auth, Data API, RPC, Edge Functions
- 분석·푸시·오류: Firebase Analytics, FCM, Crashlytics (데이터 원장은 Supabase 에만)
- 재화 분리: `care`(육성 재화) / `point`(교환 포인트). `point` 는 앱 요청 미션으로 지급 불가(DB check 제약)
- 앱 ID: `com.duckjuk.dukbune` (Android `applicationId`, iOS 번들 ID 동일. 2026-12-09 확정, Play·App Store 첫 업로드 후에는 바꿀 수 없음)

## 착수 시 공동 확정할 것

- [ ] 서비스명·상표·앱 ID
- [ ] 로그인 방식 (카카오/구글/애플/이메일)
- [ ] 광고·오퍼월·교환 공급사 SDK 와 Flutter 지원 여부
- [ ] 포인트 가치·일일 예산·정산 기준
- [ ] 만보기 포함 여부
- [ ] 역할 분담·출시 일정

## 앱 ID 교체 절차 (Play 등록 전에만 가능, 2026-12-09 1회 수행)

1. `app/android/app/build.gradle.kts` 의 `namespace`, `applicationId`
2. `app/android/app/src/main/kotlin/...` 패키지 경로와 `MainActivity.kt` 의 `package`
3. `app/ios/Runner.xcodeproj` 의 `PRODUCT_BUNDLE_IDENTIFIER`
4. `AndroidManifest.xml` 의 `android:label`, `app/lib/app/app.dart` 의 `title`
5. `flutterfire configure` 재실행 (Firebase 앱 재등록)
6. Supabase Auth 의 redirect URL / 소셜 로그인 설정 갱신

## DB 설계 메모

- `users.id` 는 서비스 자체 ID. Supabase Auth 의 `auth.uid()` 는 `auth_links(provider='supabase', subject)` 로 연결 → 인증 수단 교체 시 회원 ID 유지
- 잔액 변경은 `private.post_ledger` 한 곳에서만. 같은 idempotency key 는 같은 결과
- 회원 탈퇴 시 거래 기록(`wallets`, `wallet_ledger`, `redemptions`, `mission_claims`)은 `on delete restrict` — 탈퇴는 `users.status='withdrawn'` + 개인정보 삭제로 처리하고 법정 보존 기간 후 파기 (정책 확정 필요)
- 서비스 중단 스위치: `feature_flags` (`rewards`, `redemption`). 운영 DB 기본값은 `redemption=false`

## 로컬 Supabase 임시 조치 (2026-12-04, CLI 3.5.0)

`supabase/config.jsonc` 에서 아래 서비스를 로컬에서만 끄고 있다(있었다). 원격 프로젝트에는 영향 없음.

| 서비스 | 증상 | 되돌릴 시점 |
| --- | --- | --- |
| `storage` | storage-api v1.103.0 이미지의 `/app/package.json` 이 빈 파일 → `Invalid package config` 로 기동 실패 | 펫 사진 업로드(S3) 전 |
| `edge_runtime` | edge-runtime v1.80.0 이미지가 Apple Silicon 에서 segfault(exit 139). v1.79.0 은 정상 | **되돌림 (2026-12-18)**: CLI 3.7.0 의 edge-runtime v1.82.0 은 정상. 다시 켬 |

`brew upgrade supabase` 후 `"enabled": true` 로 바꾸고 `supabase start` 가 되는지 확인한다.
