#!/usr/bin/env python3
"""Fluent Emoji PNG(app/assets/emoji/2.0x)를 WebP data URI 로 바꿔 packages/ui/src/emojiData.ts 를 만든다.

웹·토스(Granite)·스토어 앱이 같은 파일을 그대로 쓰도록 파일 주소 대신 글자로 넣는다.
쓰기: python3 tool/gen_emoji.py [PNG 폴더]   (cwebp 필요: brew install webp)
"""
import base64, pathlib, subprocess, sys, tempfile

root = pathlib.Path(__file__).resolve().parent.parent
src = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else root / 'app/assets/emoji/2.0x'
out = root / 'packages/ui/src/emojiData.ts'
lines = ['/* eslint-disable */', '// tool/gen_emoji.py 가 만든 파일. 손으로 고치지 않는다. 그림: Microsoft Fluent Emoji (MIT)', 'export const emojiData = {']
with tempfile.TemporaryDirectory() as tmp:
    for png in sorted(src.glob('*.png')):
        webp = pathlib.Path(tmp) / (png.stem + '.webp')
        subprocess.run(['cwebp', '-quiet', '-q', '82', '-alpha_q', '90', '-m', '6', str(png), '-o', str(webp)], check=True)
        lines.append(f"  '{png.stem}': 'data:image/webp;base64,{base64.b64encode(webp.read_bytes()).decode()}',")
lines += ['} as const;', '']
out.write_text('\n'.join(lines))
print(out, len(lines) - 5, out.stat().st_size // 1024, 'KB')
