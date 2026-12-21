import type { HapticsService } from '@dukbune/platform';

export interface TossHapticsSdk {
  generateHapticFeedback(options: { type: 'basicWeak' }): unknown;
}

/** 토스 진동. 지원하지 않는 토스 버전·기기에서는 조용히 넘어간다 */
export function createTossHaptics(sdk: TossHapticsSdk): HapticsService {
  return {
    light() {
      try {
        void Promise.resolve(sdk.generateHapticFeedback({ type: 'basicWeak' })).catch(() => undefined);
      } catch {
        // 진동은 없어도 되는 기능이라 화면을 막지 않는다
      }
    },
  };
}
