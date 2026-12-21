#!/usr/bin/env python3
"""브랜드 기준색 하나로 앱 전체 색 테마를 바꾼다.

하는 일
  1. 기준색에서 진한·연한 단계, 글자색을 계산해 app/lib/core/design/tokens.dart 의
     BRAND 블록을 다시 쓴다. 대비(WCAG)가 모자라면 진한 단계를 더 어둡게 맞춘다.
     RN 의 packages/ui/src/tokens.ts BRAND 블록과 토스 브랜드색(apps/toss/granite.config.ts)도 같이 쓴다.
  2. 앱 아이콘·스플래시 이미지(app/assets/icon/*.png)를 새 색으로 다시 그린다.
  3. pubspec.yaml 의 아이콘·스플래시 배경색을 바꾸고,
     flutter_launcher_icons · flutter_native_splash 로 Android/iOS 리소스를 다시 만든다.

usage
  python3 tool/brand.py "#E9781F"                # 전부
  python3 tool/brand.py "#E9781F" --dry-run      # 계산한 팔레트와 대비만 보기
  python3 tool/brand.py "#E9781F" --no-native    # 1·2 만 (Flutter 도구 실행 안 함)
  python3 tool/brand.py "#E9781F" --on-primary dark   # 버튼 글자를 먹색으로 고정

필요: Python 3, Pillow (pip install pillow), fvm
"""

from __future__ import annotations

import argparse
import colorsys
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "app"
TOKENS = APP / "lib/core/design/tokens.dart"
RN_TOKENS = ROOT / "packages/ui/src/tokens.ts"
TOSS_CONFIG = ROOT / "apps/toss/granite.config.ts"
PUBSPEC = APP / "pubspec.yaml"
ICON_DIR = APP / "assets/icon"
CHICK = APP / "assets/emoji/3.0x/baby-chick.png"
# Flutter 도구가 필요 없이 고쳐 쓰는 파일. 실행 전 내용으로 되돌린다.
# (flutter_native_splash 는 AndroidManifest 를 다시 쓰면서 세로 고정 설정을 지운다)
KEEP = [
    APP / "android/app/src/main/AndroidManifest.xml",
    APP / "ios/Runner/Info.plist",
    APP / "ios/Runner.xcodeproj/project.pbxproj",
]

WHITE = (255, 255, 255)
INK = (0x22, 0x22, 0x22)

RGB = tuple[int, int, int]


# ── 색 계산 ──────────────────────────────────────────────


def parse_hex(s: str) -> RGB:
    m = re.fullmatch(r"#?([0-9a-fA-F]{6})", s.strip())
    if not m:
        sys.exit(f"색은 #RRGGBB 로 적어 주세요: {s}")
    v = m.group(1)
    return tuple(int(v[i : i + 2], 16) for i in (0, 2, 4))  # type: ignore[return-value]


def hex6(c: RGB) -> str:
    return "#{:02X}{:02X}{:02X}".format(*c)


def luminance(c: RGB) -> float:
    def ch(v: int) -> float:
        s = v / 255
        return s / 12.92 if s <= 0.03928 else ((s + 0.055) / 1.055) ** 2.4

    r, g, b = (ch(v) for v in c)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a: RGB, b: RGB) -> float:
    la, lb = sorted((luminance(a), luminance(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def with_lightness(base: RGB, lightness: float, sat_scale: float = 1.0) -> RGB:
    h, _, s = colorsys.rgb_to_hls(*(v / 255 for v in base))
    r, g, b = colorsys.hls_to_rgb(h, max(0.0, min(1.0, lightness)), min(1.0, s * sat_scale))
    return (round(r * 255), round(g * 255), round(b * 255))


def lightness(c: RGB) -> float:
    return colorsys.rgb_to_hls(*(v / 255 for v in c))[1]


def mix(a: RGB, b: RGB, t: float) -> RGB:
    """a 에서 b 쪽으로 t 만큼"""
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))  # type: ignore[return-value]


def darken_until(c: RGB, against: RGB, ratio: float) -> RGB:
    """against 와의 대비가 ratio 이상이 될 때까지 어둡게"""
    l = lightness(c)
    while contrast(c, against) < ratio and l > 0:
        l -= 0.01
        c = with_lightness(c, l)
    return c


def palette(primary: RGB, on_primary: str) -> tuple[dict[str, RGB], list[str]]:
    notes: list[str] = []
    l = lightness(primary)

    if on_primary == "auto":
        # 흰 글자가 4.5:1 을 넘으면 흰색, 아니면 둘 중 대비가 큰 쪽
        if contrast(WHITE, primary) >= 4.5 or contrast(WHITE, primary) >= contrast(INK, primary):
            on = WHITE
        else:
            on = INK
    else:
        on = WHITE if on_primary == "white" else INK
    on_ratio = contrast(on, primary)
    if on_ratio < 3.0:
        notes.append(
            f"버튼 글자({hex6(on)}) 대비가 {on_ratio:.2f}:1 이에요. 큰 글자 기준 3:1 에도 못 미쳐 "
            "접근성 테스트(test/a11y_test.dart)가 실패해요. 기준색을 조금 진하게 하거나 --on-primary 를 바꿔 보세요."
        )
    elif on_ratio < 4.5:
        notes.append(
            f"버튼 글자({hex6(on)}) 대비가 {on_ratio:.2f}:1 이라 큰 글자(18 이상, 또는 14 이상 w700)에만 "
            "충분해요. 브랜드색 위 글자는 그 크기 이상으로 두세요."
        )

    tint = with_lightness(primary, 0.965)
    soft = with_lightness(primary, 0.94)
    # primaryStrong 은 흰 바탕·연한 브랜드 바탕 위 글자로도 쓰므로 가장 진한 바탕(soft) 기준 4.5:1 이상
    # 채도는 기존 시안(파랑)의 단계별 비율을 따른다
    strong = darken_until(with_lightness(primary, l - 0.06, 0.86), soft, 4.5)
    deep = with_lightness(primary, lightness(strong) - 0.08, 0.73)

    sub = mix(primary, on, 0.85)
    if contrast(sub, primary) < 3.0:
        # 밝은 기준색은 보조 글자를 옅게 할 여유가 없어 본 글자색을 그대로 쓴다 (위계는 크기·굵기로)
        sub = on

    p = {
        "primary": primary,
        "primaryStrong": strong,
        "primaryDeep": deep,
        "primaryTint": tint,
        "primarySoft": soft,
        "onPrimary": on,
        "onPrimarySub": sub,
        "inverse": with_lightness(primary, 0.19, 0.85),
        "inverseRaised": with_lightness(primary, 0.29, 0.75),
        "onInverseSub": with_lightness(primary, 0.87, 0.75),
    }
    return p, notes


# ── 파일 쓰기 ──────────────────────────────────────────────


def write_tokens(p: dict[str, RGB]) -> None:
    text = TOKENS.read_text()
    m = re.search(r"// BRAND:START.*?// BRAND:END", text, re.S)
    if not m:
        sys.exit("tokens.dart 에서 BRAND:START ~ BRAND:END 구간을 찾지 못했어요")
    block = m.group(0)
    for name, c in p.items():
        block, n = re.subn(
            rf"(static const {name} = Color\(0x)FF[0-9A-Fa-f]{{6}}(\);)",
            lambda mm: f"{mm.group(1)}FF{hex6(c)[1:]}{mm.group(2)}",
            block,
        )
        if n != 1:
            sys.exit(f"tokens.dart BRAND 구간에 {name} 가 정확히 한 번 있어야 해요")
    TOKENS.write_text(text[: m.start()] + block + text[m.end() :])


def write_rn_tokens(p: dict[str, RGB]) -> None:
    """RN 토큰과 토스 미니앱 설정의 브랜드색"""
    text = RN_TOKENS.read_text()
    m = re.search(r"// BRAND:START.*?// BRAND:END", text, re.S)
    if not m:
        sys.exit("tokens.ts 에서 BRAND:START ~ BRAND:END 구간을 찾지 못했어요")
    block = m.group(0)
    for name, c in p.items():
        block, n = re.subn(rf"(\b{name}: ')#[0-9A-Fa-f]{{6}}(',)", rf"\g<1>{hex6(c)}\g<2>", block)
        if n != 1:
            sys.exit(f"tokens.ts BRAND 구간에 {name} 가 정확히 한 번 있어야 해요")
    config, n = re.subn(r"(primaryColor: ')#[0-9A-Fa-f]{6}(')", rf"\g<1>{hex6(p['primary'])}\g<2>", TOSS_CONFIG.read_text())
    if n != 1:
        sys.exit("granite.config.ts 에서 primaryColor 를 찾지 못했어요")
    RN_TOKENS.write_text(text[: m.start()] + block + text[m.end() :])
    TOSS_CONFIG.write_text(config)


def write_icons(primary: RGB) -> None:
    try:
        from PIL import Image, ImageDraw
    except ImportError:
        sys.exit("Pillow 가 필요해요: pip install pillow")
    chick = Image.open(CHICK).convert("RGBA")
    fill = (*primary, 255)

    def place(canvas, frac):
        s = int(canvas.width * frac)
        c = chick.resize((s, s), Image.LANCZOS)
        canvas.alpha_composite(c, ((canvas.width - s) // 2, (canvas.height - s) // 2))
        return canvas

    # 1. 앱 아이콘 원본 (iOS 는 투명 불가, 정사각 채움)
    place(Image.new("RGBA", (1024, 1024), fill), 0.62).convert("RGB").save(ICON_DIR / "app_icon.png")
    # 2. Android 적응형 아이콘 전경 (안전 영역 66% 안, 배경색은 pubspec)
    place(Image.new("RGBA", (1024, 1024), (0, 0, 0, 0)), 0.46).save(ICON_DIR / "app_icon_fg.png")
    # 3. 스플래시: 로그인 화면 로고처럼 둥근 사각형
    sp = Image.new("RGBA", (600, 600), (0, 0, 0, 0))
    ImageDraw.Draw(sp).rounded_rectangle((0, 0, 599, 599), radius=150, fill=fill)
    place(sp, 0.66).save(ICON_DIR / "splash.png")
    # 4. Android 12 스플래시: 원 안의 병아리 (원 색은 pubspec)
    place(Image.new("RGBA", (960, 960), (0, 0, 0, 0)), 0.42).save(ICON_DIR / "splash_android12.png")


def write_pubspec(primary: RGB) -> None:
    text = PUBSPEC.read_text()
    for key in ("adaptive_icon_background", "icon_background_color"):
        text, n = re.subn(rf'({key}: ")#[0-9A-Fa-f]{{6}}(")', rf"\g<1>{hex6(primary)}\g<2>", text)
        if n != 1:
            sys.exit(f"pubspec.yaml 에서 {key} 를 찾지 못했어요")
    PUBSPEC.write_text(text)


def run_native() -> None:
    backup = {f: f.read_bytes() for f in KEEP if f.exists()}
    try:
        for cmd in (
            ["fvm", "dart", "run", "flutter_launcher_icons"],
            ["fvm", "dart", "run", "flutter_native_splash:create"],
        ):
            print("$", " ".join(cmd))
            subprocess.run(cmd, cwd=APP, check=True, stdout=subprocess.DEVNULL)
    finally:
        for f, data in backup.items():
            f.write_bytes(data)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("color", help="브랜드 기준색 #RRGGBB")
    ap.add_argument("--on-primary", choices=["auto", "white", "dark"], default="auto",
                    help="브랜드색 채움 위 글자색 (기본: 대비로 자동)")
    ap.add_argument("--dry-run", action="store_true", help="계산 결과만 보여 주고 파일은 그대로")
    ap.add_argument("--no-native", action="store_true", help="Flutter 아이콘·스플래시 도구를 실행하지 않음")
    args = ap.parse_args()

    primary = parse_hex(args.color)
    p, notes = palette(primary, args.on_primary)

    print("팔레트")
    for name, c in p.items():
        print(f"  {name:<14} {hex6(c)}")
    print("대비")
    print(f"  버튼 글자 / primary      {contrast(p['onPrimary'], primary):.2f}:1")
    print(f"  primaryStrong / 흰 바탕  {contrast(p['primaryStrong'], WHITE):.2f}:1")
    print(f"  primaryStrong / 연한 바탕 {contrast(p['primaryStrong'], p['primarySoft']):.2f}:1")
    print(f"  보조 글자 / primary      {contrast(p['onPrimarySub'], primary):.2f}:1")
    for n in notes:
        print("주의:", n)
    if args.dry_run:
        return

    write_tokens(p)
    write_rn_tokens(p)
    write_icons(primary)
    write_pubspec(primary)
    if not args.no_native:
        if shutil.which("fvm") is None:
            sys.exit("fvm 이 없어 Android/iOS 리소스는 다시 만들지 못했어요. --no-native 로 건너뛸 수 있어요")
        run_native()
    print("완료: tokens.dart, tokens.ts, granite.config.ts, assets/icon, pubspec.yaml" + ("" if args.no_native else ", Android/iOS 아이콘·스플래시"))


if __name__ == "__main__":
    main()
