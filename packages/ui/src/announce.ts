import { useEffect, useRef } from 'react';
import { AccessibilityInfo, Platform } from 'react-native';

/** show: 나타날 때와 바뀔 때 읽는다 (안내·오류). change: 처음에는 읽지 않고 바뀔 때만 읽는다 (펫 기분) */
export type AnnounceWhen = 'show' | 'change';

/** 눈으로만 보이는 일을 화면 낭독기로 알린다 (쓰다듬기 하트 등) */
export function announce(text: string) {
  AccessibilityInfo.announceForAccessibility(text);
}

/**
 * 화면에 뜬 안내를 아이폰에서도 저절로 읽게 한다.
 * accessibilityLiveRegion 은 안드로이드에서만 되므로(VoiceOver 는 모른다) 아이폰은 직접 말한다.
 * 안드로이드·웹은 live region 이 읽어서 여기서는 아무것도 하지 않는다 (두 번 읽지 않게).
 */
export function useAnnounce(text: string | undefined, when: AnnounceWhen | undefined) {
  const first = useRef(true);
  useEffect(() => {
    const mounted = first.current;
    first.current = false;
    if (Platform.OS !== 'ios' || !text || !when || (when === 'change' && mounted)) return;
    // queue: 방금 누른 버튼 이름을 읽는 중이면 끊지 않고 이어서 읽는다
    AccessibilityInfo.announceForAccessibilityWithOptions(text, { queue: true });
  }, [text, when]);
}

/** 글자 여러 개가 한꺼번에 뜨는 안내(채점 결과 등)를 한 번에 읽는다. 감싸는 View 에 accessibilityLiveRegion 을 함께 둔다 */
export function Announce({ text }: { text: string }) {
  useAnnounce(text, 'show');
  return null;
}
