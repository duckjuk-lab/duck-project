#!/bin/zsh
# 시안 이모지 SVG(<filter> 포함)를 Flutter 용 PNG 1x/2x/3x 로 변환한다. Google Chrome 필요.
# usage: tool/render_emoji.sh <svg_dir> app/assets/emoji
set -e
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
SRC=$1; OUT=$2; TMP=$(mktemp -d)
for scale in 1 2 3; do
  px=$((176*scale))
  case $scale in 1) dir=$OUT;; *) dir=$OUT/$scale.0x;; esac
  mkdir -p $dir
  for f in $SRC/*.svg; do
    name=$(basename $f .svg)
    cat > $TMP/w.html <<HTML
<!doctype html><html><head><style>html,body{margin:0;background:transparent}img{display:block;width:${px}px;height:${px}px}</style></head><body><img src="file://$f"></body></html>
HTML
    "$CHROME" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files \
      --default-background-color=00000000 --window-size=$px,$px \
      --screenshot=$dir/$name.png file://$TMP/w.html >/dev/null 2>&1
  done
done
rm -rf $TMP
