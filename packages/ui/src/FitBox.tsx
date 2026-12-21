import { useState, type ReactNode } from 'react';
import { View } from 'react-native';
import { isLargeText } from './Text';

/** 자연스러운 크기를 재려고 넉넉히 두는 폭 */
const roomyWidth = 1000;

/**
 * 칸보다 넓으면 통째로 줄인다 (Flutter FittedBox scaleDown, 왼쪽 위 기준). 글자를 크게 쓰는 사람에게는 줄이지 않고 줄바꿈한다.
 * always: 금액처럼 줄바꿈하면 안 되는 한 줄은 글자를 크게 써도 칸에 맞춘다
 */
export function FitBox({ children, always }: { children: ReactNode; always?: boolean }) {
  const [room, setRoom] = useState(0);
  const [content, setContent] = useState({ width: 0, height: 0 });
  if (!always && isLargeText()) return <View>{children}</View>;
  const scale = room > 0 && content.width > room ? room / content.width : 1;
  return (
    <View onLayout={(e) => setRoom(e.nativeEvent.layout.width)} style={{ height: content.height > 0 ? content.height * scale : undefined }}>
      <View style={{ position: content.height > 0 ? 'absolute' : 'relative', left: 0, top: 0, width: roomyWidth, transform: [{ scale }], transformOrigin: 'left top' }}>
        <View
          style={{ alignSelf: 'flex-start' }}
          onLayout={(e) => {
            const { width, height } = e.nativeEvent.layout;
            setContent((c) => (c.width === width && c.height === height ? c : { width, height }));
          }}
        >
          {children}
        </View>
      </View>
    </View>
  );
}
