/**
 * 'react-native' 대신 쓰는 모듈: react-native-web 그대로에 세 가지만 바꾼다.
 * - Touchable: react-native-svg 가 찾는데 react-native-web 0.22 에는 없다. 우리 아이콘은 SVG 자체에 터치를 걸지 않으므로 빈 함수로 둔다.
 * - Modal: react-native-web 은 페이지 전체(body)에 띄워 PC 의 폰 틀 밖까지 덮는다. 미리보기 화면마다 둔 자리(ModalHost)가 있으면 그 안에 띄운다.
 * - Text: 주소에 ?font=1.6 을 붙이면 휴대폰 글자 크기 설정을 키운 것처럼 그린다 (react-native-web 은 배율을 모른다).
 */
import { createContext, useContext, type ReactNode } from 'react';
import { createPortal } from 'react-dom';
import type { TextProps } from 'react-native';
import { Modal as WebModal, PixelRatio as WebPixelRatio, StyleSheet, Text as WebText, View } from 'react-native-web';

export * from 'react-native-web';

const noop = () => undefined;
export const Touchable = {
  Mixin: {
    touchableHandleStartShouldSetResponder: () => false,
    touchableHandleResponderTerminationRequest: () => true,
    touchableHandleResponderGrant: noop,
    touchableHandleResponderMove: noop,
    touchableHandleResponderRelease: noop,
    touchableHandleResponderTerminate: noop,
    touchableGetInitialState: () => ({}),
  },
};

export const ModalHostContext = createContext<HTMLElement | null>(null);

interface ModalProps {
  visible?: boolean;
  children?: ReactNode;
  [key: string]: unknown;
}

export function Modal(props: ModalProps) {
  const host = useContext(ModalHostContext);
  if (!host) return <WebModal {...props} />;
  if (props.visible === false) return null;
  return createPortal(<View style={[StyleSheet.absoluteFill, { pointerEvents: 'auto' }]}>{props.children}</View>, host);
}

const fontScale = Math.min(Math.max(Number(new URLSearchParams(window.location.search).get('font')) || 1, 1), 2);

/** 큰 글자 배치(위아래로 놓기, 줄이지 않고 줄바꿈)도 같은 배율을 보게 한다 */
export const PixelRatio = { get: () => WebPixelRatio.get(), getFontScale: () => fontScale, getPixelSizeForLayoutSize: (n: number) => WebPixelRatio.getPixelSizeForLayoutSize(n), roundToNearestPixel: (n: number) => WebPixelRatio.roundToNearestPixel(n) };

/** RN 과 같은 규칙: 글자 크기·줄 높이·자간이 함께 커지고 maxFontSizeMultiplier 에서 멈춘다 */
export function Text({ allowFontScaling = true, maxFontSizeMultiplier, ...props }: TextProps) {
  const scale = allowFontScaling ? Math.min(fontScale, maxFontSizeMultiplier || fontScale) : 1;
  if (scale === 1) return <WebText {...props} />;
  const flat = StyleSheet.flatten(props.style) ?? {};
  const scaled = Object.fromEntries((['fontSize', 'lineHeight', 'letterSpacing'] as const).flatMap((k) => (typeof flat[k] === 'number' ? [[k, flat[k] * scale]] : [])));
  return <WebText {...props} style={[flat, scaled]} />;
}
