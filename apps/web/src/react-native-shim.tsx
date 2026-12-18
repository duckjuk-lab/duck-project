/**
 * 'react-native' 대신 쓰는 모듈: react-native-web 그대로에 두 가지만 바꾼다.
 * - Touchable: react-native-svg 가 찾는데 react-native-web 0.22 에는 없다. 우리 아이콘은 SVG 자체에 터치를 걸지 않으므로 빈 함수로 둔다.
 * - Modal: react-native-web 은 페이지 전체(body)에 띄워 PC 의 폰 틀 밖까지 덮는다. 미리보기 화면마다 둔 자리(ModalHost)가 있으면 그 안에 띄운다.
 */
import { createContext, useContext, type ReactNode } from 'react';
import { createPortal } from 'react-dom';
import { Modal as WebModal, StyleSheet, View } from 'react-native-web';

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
