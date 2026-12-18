# duck-project

오리 캐릭터 기반 리워드 앱 → 반려동물 종합 플랫폼 (서비스명 미정)

| 경로 | 내용 |
| --- | --- |
| `apps/toss/` | 앱인토스 미니앱 (React Native, Granite). 전환 계획: [docs/rn-migration-plan.md](docs/rn-migration-plan.md) |
| `packages/` | RN 공통 코드: `core`(규칙) · `api`(Supabase) · `platform`(어댑터 약속 + 가짜 구현) · `ui`(토큰·컴포넌트) · `features`(화면) |
| `app/` | Flutter 앱 (Riverpod, GoRouter, Supabase, Firebase). RN 독립 앱 출시 뒤 보관 |
| `app/lib/features/` | auth · home · duck · rewards · missions · redemption · pets · settings (각 presentation / application / data) |
| `supabase/migrations/` | 스키마, RLS, 보상 RPC |
| `supabase/tests/` | pgTAP 권한·중복 지급 테스트 |
| `supabase/functions/` | 공급사 콜백·교환 (S4) |
| `admin/` | 운영자 페이지 (추후) |
| `docs/` | 세팅 절차, 결정 사항, 디자인 시스템 |

## 빠른 시작

```bash
supabase start
cd app && cp env/local.example.json env/local.json   # Publishable key 입력
fvm flutter run --dart-define-from-file=env/local.json
```

RN (Node 22+, pnpm 10):

```bash
pnpm install
pnpm check                          # 타입체크 + 린트 + 테스트
pnpm --filter @dukbune/toss dev     # 토스 샌드박스 앱으로 미니앱 열기
```

자세한 절차: [docs/setup.md](docs/setup.md) · 결정/미확정 사항: [docs/decisions.md](docs/decisions.md) · 디자인 토큰·브랜드 색 바꾸기: [docs/design-system.md](docs/design-system.md)
