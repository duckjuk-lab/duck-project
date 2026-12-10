# duck-project

오리 캐릭터 기반 리워드 앱 → 반려동물 종합 플랫폼 (서비스명 미정)

| 경로 | 내용 |
| --- | --- |
| `app/` | Flutter 앱 (Riverpod, GoRouter, Supabase, Firebase) |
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

자세한 절차: [docs/setup.md](docs/setup.md) · 결정/미확정 사항: [docs/decisions.md](docs/decisions.md) · 디자인 토큰·브랜드 색 바꾸기: [docs/design-system.md](docs/design-system.md)
