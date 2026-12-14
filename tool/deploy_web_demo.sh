#!/usr/bin/env bash
# 시안 둘러보기 웹을 빌드해 Vercel 에 배포한다 (docs/web-demo.md).
#
#   tool/deploy_web_demo.sh           # 미리보기 주소로 배포
#   tool/deploy_web_demo.sh --prod    # 고정 주소(*.vercel.app)로 배포
#
# 서버 주소·키 없이 예시 데이터로만 빌드한다. env/*.json 은 쓰지 않는다.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEPLOY_DIR="$ROOT/.deploy/dukbune-demo"

cd "$ROOT/app"
fvm flutter build web --release --dart-define=DEMO=true --dart-define=APP_ENV=local

# 혹시라도 서버 주소·키가 섞여 들어갔으면 멈춘다
if grep -qE 'supabase\.co|sb_publishable|sb_secret' build/web/main.dart.js; then
  echo "빌드 결과에 서버 주소나 키가 들어 있어요. 배포를 멈춥니다." >&2
  exit 1
fi

# flutter build 는 build/web 을 매번 지우므로, Vercel 연결 정보(.vercel)는 따로 둔 폴더에 남긴다
mkdir -p "$DEPLOY_DIR"
rsync -a --delete --exclude .vercel "$ROOT/app/build/web/" "$DEPLOY_DIR/"

cd "$DEPLOY_DIR"
vercel deploy --yes "$@"
