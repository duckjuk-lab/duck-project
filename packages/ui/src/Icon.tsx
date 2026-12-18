import type { ReactElement } from 'react';
import Svg, { Circle, Ellipse, G, Path, Rect } from 'react-native-svg';
import { colors, iconSize, iconStroke, type ColorName } from './tokens';

/** 시안의 선 아이콘 (24x24, 둥근 선 끝). Flutter: core/design/app_icon.dart */
const icons = {
  home: <Path d="M4 10.5 12 4l8 6.5V19a1 1 0 0 1-1 1h-4.5v-5h-5v5H5a1 1 0 0 1-1-1z" />,
  gift: (
    <>
      <Rect x="4" y="9" width="16" height="11" rx="2" />
      <Path d="M3 9h18M12 9v11M12 9c-1.5-3-5-4-5-1.5S10 9 12 9c2 0 5 0 5-1.5S13.5 6 12 9" />
    </>
  ),
  paw: (
    <>
      <Ellipse cx="5.4" cy="10.6" rx="1.8" ry="2.3" rotation={-22} origin="5.4, 10.6" />
      <Ellipse cx="9.3" cy="6.2" rx="1.9" ry="2.5" rotation={-8} origin="9.3, 6.2" />
      <Ellipse cx="14.7" cy="6.2" rx="1.9" ry="2.5" rotation={8} origin="14.7, 6.2" />
      <Ellipse cx="18.6" cy="10.6" rx="1.8" ry="2.3" rotation={22} origin="18.6, 10.6" />
      <Path d="M12 11.6c-2.8 0-6 3.4-6 6.1 0 1.6 1.2 2.6 2.8 2.6 1.3 0 2.1-.7 3.2-.7s1.9.7 3.2.7c1.6 0 2.8-1 2.8-2.6 0-2.7-3.2-6.1-6-6.1z" />
    </>
  ),
  person: (
    <>
      <Circle cx="12" cy="8.5" r="4" />
      <Path d="M4.5 20c1-4 4-6 7.5-6s6.5 2 7.5 6" />
    </>
  ),
  bell: (
    <>
      <Path d="M6 16V11a6 6 0 0 1 12 0v5l1.5 2h-15z" />
      <Path d="M10 20.5h4" />
    </>
  ),
  chevronRight: <Path d="M9 5l7 7-7 7" />,
  back: <Path d="M15 5l-7 7 7 7" />,
  close: <Path d="M6 6l12 12M18 6L6 18" />,
  check: <Path d="M5 12.5l4.5 4.5L19 7.5" />,
  plus: <Path d="M12 5v14M5 12h14" />,
  bowl: (
    <>
      <Path d="M3.5 12h17a8.5 6 0 0 1-17 0z" />
      <Path d="M7 12c0-2.5 2.2-4.5 5-4.5s5 2 5 4.5" />
    </>
  ),
  settings: (
    <>
      <Path d="M9.87 5.12L10.39 2.64L13.61 2.64L14.13 5.12L15.36 5.63L17.48 4.24L19.76 6.52L18.37 8.64L18.88 9.87L21.36 10.39L21.36 13.61L18.88 14.13L18.37 15.36L19.76 17.48L17.48 19.76L15.36 18.37L14.13 18.88L13.61 21.36L10.39 21.36L9.87 18.88L8.64 18.37L6.52 19.76L4.24 17.48L5.63 15.36L5.12 14.13L2.64 13.61L2.64 10.39L5.12 9.87L5.63 8.64L4.24 6.52L6.52 4.24L8.64 5.63Z" />
      <Circle cx="12" cy="12" r="3" />
    </>
  ),
  notice: <Path d="M4 5h16v11H9l-5 4z" />,
  heart: <Path d="M12 20s-7.5-4.6-7.5-10.2A4.3 4.3 0 0 1 12 7.2a4.3 4.3 0 0 1 7.5 2.6C19.5 15.4 12 20 12 20z" />,
  ticket: (
    <>
      <Path d="M4 7h16v3a2 2 0 0 0 0 4v3H4v-3a2 2 0 0 0 0-4z" />
      <Path d="M10 9v6" />
    </>
  ),
  calendarCheck: (
    <>
      <Rect x="4" y="5.5" width="16" height="14" rx="2.5" />
      <Path d="M8 3.5v4M16 3.5v4M9 13l2 2 4-4" />
    </>
  ),
} satisfies Record<string, ReactElement>;

export type IconName = keyof typeof icons;

export interface IconProps {
  name: IconName;
  size?: keyof typeof iconSize | number;
  color?: ColorName;
  strokeWidth?: keyof typeof iconStroke;
  /** 하단 탭 선택 상태처럼 안을 채운 모양 */
  filled?: boolean;
}

export function Icon({ name, size = 'lg', color = 'ink', strokeWidth = 'regular', filled }: IconProps) {
  const px = typeof size === 'number' ? size : iconSize[size];
  const c = colors[color];
  return (
    <Svg width={px} height={px} viewBox="0 0 24 24" accessible={false}>
      <G fill={filled ? c : 'none'} stroke={c} strokeWidth={iconStroke[strokeWidth]} strokeLinecap="round" strokeLinejoin="round">
        {icons[name]}
      </G>
    </Svg>
  );
}
