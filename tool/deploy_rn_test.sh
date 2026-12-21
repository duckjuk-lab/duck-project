#!/usr/bin/env bash
# 테스트 사이트(apps/web + 개발 DB)를 빌드해 Vercel 에 배포한다 (docs/web-demo.md 0장 "테스트 사이트").
#
#   tool/deploy_rn_test.sh           # 배포마다 새 주소
#   tool/deploy_rn_test.sh --prod    # 고정 주소(*.vercel.app)
#
# 서버 주소와 공개 키(Publishable key)는 app/env/dev.json(git 에 없음)에서 읽는다. 비밀 키가 보이면 멈춘다.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NAME="${DEPLOY_NAME:-dukbune-test}"
ENV_FILE="${ENV_FILE:-$ROOT/app/env/dev.json}"
DEPLOY_DIR="$ROOT/.deploy/$NAME"
DIST="$ROOT/apps/web/dist-test"

read_env() { node -e 'process.stdout.write(String(require(process.argv[1])[process.argv[2]] ?? ""))' "$ENV_FILE" "$1"; }

if [ "$(read_env APP_ENV)" != "dev" ]; then
  echo "$ENV_FILE 이 개발 환경(APP_ENV=dev)이 아니에요. 테스트 사이트는 개발 DB 에만 붙입니다." >&2
  exit 1
fi
VITE_SUPABASE_URL="$(read_env SUPABASE_URL)"
VITE_SUPABASE_PUBLISHABLE_KEY="$(read_env SUPABASE_PUBLISHABLE_KEY)"
case "$VITE_SUPABASE_PUBLISHABLE_KEY" in
  sb_publishable_*) ;;
  *) echo "SUPABASE_PUBLISHABLE_KEY 가 공개 키(sb_publishable_…)가 아니에요. 배포를 멈춥니다." >&2; exit 1 ;;
esac
export VITE_SUPABASE_URL VITE_SUPABASE_PUBLISHABLE_KEY

cd "$ROOT"
pnpm --filter @dukbune/web exec vite build --outDir dist-test --emptyOutDir

# 비밀 키가 섞여 들어갔으면 멈춘다
if grep -rqE 'sb_secret_[A-Za-z0-9]{8,}|eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}' "$DIST"; then
  echo "빌드 결과에 비밀 키로 보이는 값이 있어요. 배포를 멈춥니다." >&2
  exit 1
fi
[ "${BUILD_ONLY:-}" = 1 ] && exit 0

mkdir -p "$DEPLOY_DIR"
rsync -a --delete --exclude .vercel --exclude .gitignore "$DIST/" "$DEPLOY_DIR/"
cd "$DEPLOY_DIR"
npx --yes vercel@latest deploy --yes "$@"
