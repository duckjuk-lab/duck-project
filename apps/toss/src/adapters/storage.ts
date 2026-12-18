import type { StorageService } from '@dukbune/platform';

/** 토스 Storage SDK (미니앱마다 따로 쓰는 기기 저장소). 테스트에서 바꿔 끼운다 */
export interface TossStorageSdk {
  getItem(key: string): Promise<string | null>;
  setItem(key: string, value: string): Promise<void>;
  removeItem(key: string): Promise<void>;
}

/** 키 앞에 붙인다. 나중에 지울 때 우리 것만 고를 수 있게 */
const prefix = 'dukbune.';

export function createTossStorage(sdk: TossStorageSdk): StorageService {
  return {
    getItem: (key) => sdk.getItem(prefix + key),
    setItem: (key, value) => sdk.setItem(prefix + key, value),
    removeItem: (key) => sdk.removeItem(prefix + key),
  };
}
