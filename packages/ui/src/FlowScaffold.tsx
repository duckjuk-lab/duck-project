import { createContext, useContext, useEffect, useState, type ReactNode } from 'react';
import { Keyboard, Platform, ScrollView, View } from 'react-native';
import { SafeAreaInsetsContext, SafeAreaView } from 'react-native-safe-area-context';
import { Icon, type IconName } from './Icon';
import { Tap } from './Tap';
import { Text } from './Text';
import { colors, radius, size, space, type ColorName } from './tokens';

export type FlowLeading = 'back' | 'close' | 'none';

/**
 * 앱을 띄운 곳(토스)이 내비게이션 바의 뒤로가기를 그리면 true.
 * 토스 검수: 토스 내비 바의 뒤로가기와 앱 자체 뒤로가기를 같이 보이면 안 된다 → 헤더의 뒤로·닫기 버튼을 숨긴다.
 */
const HostNavigationContext = createContext(false);
export const HostNavigationProvider = HostNavigationContext.Provider;
/** 앱을 띄운 곳이 뒤로가기를 그리는지. 자체 뒤로 버튼을 그리는 곳은 이 값을 보고 숨긴다 */
export const useHostNavigation = () => useContext(HostNavigationContext);

/** 헤더의 아이콘 버튼 (터치 영역 48) */
export function HeaderIconButton({ icon, label, onPress }: { icon: IconName; label: string; onPress: () => void }) {
  return (
    <Tap onPress={onPress} accessibilityLabel={label} style={{ width: size.iconButton, height: size.iconButton, borderRadius: radius.pill, alignItems: 'center', justifyContent: 'center' }}>
      <Icon name={icon} size="xl" />
    </Tap>
  );
}

export function FlowHeader({ title = '', leading = 'back', onLeading, trailing }: { title?: string; leading?: FlowLeading; onLeading?: () => void; trailing?: ReactNode }) {
  const hostHasBack = useHostNavigation();
  return (
    <View style={{ height: size.header, justifyContent: 'center', alignItems: 'center' }}>
      {/* 뒤로 버튼을 제목보다 먼저 둔다: 화면 낭독기가 이 순서로 읽는다 */}
      {leading !== 'none' && onLeading && !hostHasBack ? (
        <View style={{ position: 'absolute', left: space.s8 }}>
          <HeaderIconButton icon={leading} label={leading === 'back' ? '뒤로' : '닫기'} onPress={onLeading} />
        </View>
      ) : null}
      {title ? (
        <Text size="title5" weight="heavy" compact accessibilityRole="header">
          {title}
        </Text>
      ) : null}
      {trailing ? <View style={{ position: 'absolute', right: space.s12 }}>{trailing}</View> : null}
    </View>
  );
}

/**
 * 키보드가 가리는 높이 (아래 안전 영역 제외). iOS 는 키보드가 화면을 덮기만 해서 아래 버튼을 직접 올려야 한다.
 * 안드로이드는 창이 스스로 줄어들어 0 이다. KeyboardAvoidingView 는 위에 토스 머리가 있으면 그만큼 덜 올라가서 쓰지 않는다.
 */
function useKeyboardCover(): number {
  const bottomInset = useContext(SafeAreaInsetsContext)?.bottom ?? 0;
  const [height, setHeight] = useState(0);
  useEffect(() => {
    if (Platform.OS !== 'ios') return;
    const show = Keyboard.addListener('keyboardWillShow', (e) => {
      Keyboard.scheduleLayoutAnimation(e);
      setHeight(e.endCoordinates.height);
    });
    const hide = Keyboard.addListener('keyboardWillHide', (e) => {
      Keyboard.scheduleLayoutAnimation(e);
      setHeight(0);
    });
    return () => {
      show.remove();
      hide.remove();
    };
  }, []);
  return Math.max(height - bottomInset, 0);
}

export interface FlowScaffoldProps {
  children: ReactNode;
  title?: string;
  leading?: FlowLeading;
  onLeading?: () => void;
  /** 기본 헤더 대신 쓸 머리 (온보딩 단계 표시 등) */
  header?: ReactNode;
  /** 화면 아래 고정 버튼 영역 */
  bottom?: ReactNode;
  /** 본문이 짧아도 화면을 채운다 (가운데 정렬·Spacer 자리) */
  fill?: boolean;
  backgroundColor?: ColorName;
  testID?: string;
}

/**
 * 탭 바깥의 전체 화면 (온보딩, 보상 결과, 교환).
 * 위: 뒤로/닫기 + 제목, 가운데: 스크롤 본문, 아래: 고정 버튼 영역.
 * 토스 미니앱은 위쪽 내비게이션 바를 토스가 그리므로 아래쪽 안전 영역만 띄운다.
 */
export function FlowScaffold({ children, title, leading = 'back', onLeading, header, bottom, fill, backgroundColor = 'surface', testID }: FlowScaffoldProps) {
  const keyboard = useKeyboardCover();
  return (
    <SafeAreaView testID={testID} edges={['bottom']} style={{ flex: 1, backgroundColor: colors[backgroundColor] }}>
      {header ?? <FlowHeader title={title} leading={leading} onLeading={onLeading} />}
      <ScrollView style={{ flex: 1 }} contentContainerStyle={fill ? { flexGrow: 1 } : undefined} keyboardShouldPersistTaps="handled">
        {children}
      </ScrollView>
      {bottom ? <View style={{ paddingHorizontal: space.s20, paddingTop: space.s8, paddingBottom: space.s16 }}>{bottom}</View> : null}
      <View testID="keyboard-space" style={{ height: keyboard }} />
    </SafeAreaView>
  );
}
