import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'tokens.dart';

/// 시안의 선 아이콘 (24x24 viewBox, 둥근 선 끝).
enum AppIconData {
  home(
    '<path d="M4 10.5 12 4l8 6.5V19a1 1 0 0 1-1 1h-4.5v-5h-5v5H5a1 1 0 0 1-1-1z"/>',
  ),
  gift(
    '<rect x="4" y="9" width="16" height="11" rx="2"/>'
    '<path d="M3 9h18M12 9v11M12 9c-1.5-3-5-4-5-1.5S10 9 12 9c2 0 5 0 5-1.5S13.5 6 12 9"/>',
  ),

  /// 발바닥 (펫 탭)
  paw(
    '<ellipse cx="5.4" cy="10.6" rx="1.8" ry="2.3" transform="rotate(-22 5.4 10.6)"/>'
    '<ellipse cx="9.3" cy="6.2" rx="1.9" ry="2.5" transform="rotate(-8 9.3 6.2)"/>'
    '<ellipse cx="14.7" cy="6.2" rx="1.9" ry="2.5" transform="rotate(8 14.7 6.2)"/>'
    '<ellipse cx="18.6" cy="10.6" rx="1.8" ry="2.3" transform="rotate(22 18.6 10.6)"/>'
    '<path d="M12 11.6c-2.8 0-6 3.4-6 6.1 0 1.6 1.2 2.6 2.8 2.6 1.3 0 2.1-.7 3.2-.7s1.9.7 3.2.7c1.6 0 2.8-1 2.8-2.6 0-2.7-3.2-6.1-6-6.1z"/>',
  ),
  person(
    '<circle cx="12" cy="8.5" r="4"/><path d="M4.5 20c1-4 4-6 7.5-6s6.5 2 7.5 6"/>',
  ),
  bell(
    '<path d="M6 16V11a6 6 0 0 1 12 0v5l1.5 2h-15z"/><path d="M10 20.5h4"/>',
  ),
  chevronRight('<path d="M9 5l7 7-7 7"/>'),
  back('<path d="M15 5l-7 7 7 7"/>'),
  close('<path d="M6 6l12 12M18 6L6 18"/>'),
  check('<path d="M5 12.5l4.5 4.5L19 7.5"/>'),
  plus('<path d="M12 5v14M5 12h14"/>'),
  bowl(
    '<path d="M3.5 12h17a8.5 6 0 0 1-17 0z"/>'
    '<path d="M7 12c0-2.5 2.2-4.5 5-4.5s5 2 5 4.5"/>',
  ),

  /// 톱니바퀴 (톱니 8개)
  settings(
    '<path d="M9.87 5.12L10.39 2.64L13.61 2.64L14.13 5.12L15.36 5.63L17.48 4.24L19.76 6.52L18.37 8.64L18.88 9.87L21.36 10.39L21.36 13.61L18.88 14.13L18.37 15.36L19.76 17.48L17.48 19.76L15.36 18.37'
    'L14.13 18.88L13.61 21.36L10.39 21.36L9.87 18.88L8.64 18.37L6.52 19.76L4.24 17.48L5.63 15.36L5.12 14.13L2.64 13.61L2.64 10.39L5.12 9.87L5.63 8.64L4.24 6.52L6.52 4.24L8.64 5.63Z"/>'
    '<circle cx="12" cy="12" r="3"/>',
  ),
  notice('<path d="M4 5h16v11H9l-5 4z"/>'),

  /// 하트 (쓰다듬기 반응)
  heart(
    '<path d="M12 20s-7.5-4.6-7.5-10.2A4.3 4.3 0 0 1 12 7.2a4.3 4.3 0 0 1 7.5 2.6C19.5 15.4 12 20 12 20z"/>',
  ),
  ticket(
    '<path d="M4 7h16v3a2 2 0 0 0 0 4v3H4v-3a2 2 0 0 0 0-4z"/><path d="M10 9v6"/>',
  ),
  calendarCheck(
    '<rect x="4" y="5.5" width="16" height="14" rx="2.5"/>'
    '<path d="M8 3.5v4M16 3.5v4M9 13l2 2 4-4"/>',
  );

  const AppIconData(this.markup);
  final String markup;
}

class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size = AppIconSize.lg,
    this.color = AppColors.ink,
    this.strokeWidth = AppIconStroke.regular,
    this.filled = false,
  });

  final AppIconData icon;
  final double size;
  final Color color;
  final double strokeWidth;

  /// 하단 탭 선택 상태처럼 안을 채운 모양
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final hex = _hex(color);
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
        '<g fill="${filled ? hex : 'none'}" stroke="$hex" stroke-width="$strokeWidth" '
        'stroke-linecap="round" stroke-linejoin="round">${icon.markup}</g></svg>';
    return SvgPicture.string(
      svg,
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
  }
}

/// 출석 도장으로 쓰는 오리발 (브랜드색 발 + 물갈퀴 선)
class DuckFootStamp extends StatelessWidget {
  const DuckFootStamp({super.key, this.size = 26});

  final double size;

  static final _svg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
      '<path fill="${_hex(AppColors.primary)}" d="M12 21.5 3 6.5Q6.5 10 9.2 8.6L12 2.5l2.8 6.1Q17.5 10 21 6.5Z"/>'
      '<path d="M12 16 5.5 8M12 16V5M12 16l6.5-8" stroke="${_hex(AppColors.onPrimary)}" stroke-width="1.1" '
      'fill="none" stroke-linecap="round"/></svg>';

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    _svg,
    width: size,
    height: size,
    excludeFromSemantics: true,
  );
}

String _hex(Color c) {
  String two(double v) =>
      (v * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  return '#${two(c.r)}${two(c.g)}${two(c.b)}';
}
