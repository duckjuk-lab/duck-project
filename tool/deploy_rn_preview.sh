#!/usr/bin/env bash
# RN 화면 미리보기(apps/web)를 빌드해 Vercel 에 배포한다 (docs/web-demo.md).
#
#   tool/deploy_rn_preview.sh           # 미리보기 주소로 배포 (배포마다 새 주소)
#   tool/deploy_rn_preview.sh --prod    # 고정 주소(*.vercel.app)로 배포
#
# 가짜 API·가짜 플랫폼으로만 돈다. 서버 주소·키는 빌드에 들어가지 않는다.
# 다른 Vercel 프로젝트로 올리려면 DEPLOY_NAME 을 바꾼다 (기본 dukbune-preview).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NAME="${DEPLOY_NAME:-dukbune-preview}"
DEPLOY_DIR="$ROOT/.deploy/$NAME"
DIST="$ROOT/apps/web/dist"

cd "$ROOT"
pnpm --filter @dukbune/web build

# 혹시라도 서버 주소·키가 섞여 들어갔으면 멈춘다
if grep -rqE 'supabase\.co|sb_publishable|sb_secret|service_role' "$DIST"; then
  echo "빌드 결과에 서버 주소나 키가 들어 있어요. 배포를 멈춥니다." >&2
  exit 1
fi

# 빌드는 dist 를 매번 지우므로, Vercel 연결 정보(.vercel)는 따로 둔 폴더에 남긴다
mkdir -p "$DEPLOY_DIR"
rsync -a --delete --exclude .vercel --exclude .gitignore "$DIST/" "$DEPLOY_DIR/"

# 처음 배포하면 폴더 이름(= $NAME)으로 Vercel 프로젝트가 만들어진다
cd "$DEPLOY_DIR"
# 설치된 CLI 가 오래되면 Vercel 이 배포를 거절한다 → 늘 최신 버전으로 올린다 (로그인은 `vercel login` 한 것을 같이 쓴다)
npx --yes vercel@latest deploy --yes "$@"
