import type { ShareService } from '@dukbune/platform';

export interface TossShareSdk {
  getTossShareLink(path: string): Promise<string>;
  share(message: { message: string }): Promise<void>;
}

/** 미니앱 첫 화면 딥링크. granite.config 의 scheme·appName 과 같아야 한다 */
export const appDeepLink = 'intoss://dukbune';

/** 친구 초대: 토스 공유 링크(미니앱으로 바로 열림)를 메시지 끝에 붙여 공유한다 */
export function createTossShare(sdk: TossShareSdk): ShareService {
  return {
    async invite({ message }) {
      const link = await sdk.getTossShareLink(appDeepLink);
      await sdk.share({ message: `${message}\n${link}` });
    },
  };
}
