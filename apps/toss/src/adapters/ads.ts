import type { LoadFullScreenAdParams, ShowFullScreenAdParams } from '@apps-in-toss/framework';
import type { AdService, RewardedAdResult } from '@dukbune/platform';

/** 토스 전면·보상형 광고 SDK 에서 쓰는 두 함수 (테스트에서 바꿔 끼운다) */
export interface TossAdSdk {
  load: ((params: LoadFullScreenAdParams) => () => void) & { isSupported: () => boolean };
  show: ((params: ShowFullScreenAdParams) => () => void) & { isSupported: () => boolean };
}

/** 광고를 불러오는 데 이만큼 넘게 걸리면 "지금은 볼 수 없어요" 로 끝낸다 */
const loadTimeoutMs = 15_000;

/**
 * 보상형 광고. 광고 그룹 id 는 서버 ad_placements.ad_unit_ids.toss_ads 에서 받는다.
 * 끝까지 봐서 SDK 가 userEarnedReward 를 보냈을 때만 rewarded: true (그때만 앱이 claim_ad_reward 를 부른다).
 * 토스 광고는 서버 확인 값이 없어 token 은 비워 둔다 → 서버는 먹이만 주고 포인트는 주지 않는다.
 */
export function createTossAds(deps: { sdk: TossAdSdk; adGroupIdFor: (placement: string) => Promise<string | null>; timeoutMs?: number }): AdService {
  const timeoutMs = deps.timeoutMs ?? loadTimeoutMs;

  const load = (adGroupId: string) =>
    new Promise<boolean>((resolve) => {
      let done = false;
      const finish = (ok: boolean) => {
        if (done) return;
        done = true;
        clearTimeout(timer);
        resolve(ok);
      };
      const timer = setTimeout(() => finish(false), timeoutMs);
      deps.sdk.load({ options: { adGroupId }, onEvent: (e) => e.type === 'loaded' && finish(true), onError: () => finish(false) });
    });

  const show = (adGroupId: string) =>
    new Promise<RewardedAdResult>((resolve) => {
      let earned = false;
      let done = false;
      const finish = (r: RewardedAdResult) => {
        if (done) return;
        done = true;
        resolve(r);
      };
      deps.sdk.show({
        options: { adGroupId },
        onEvent: (e) => {
          if (e.type === 'userEarnedReward') earned = true;
          else if (e.type === 'dismissed') finish(earned ? { rewarded: true } : { rewarded: false, reason: 'closed_early' });
          else if (e.type === 'failedToShow') finish({ rewarded: false, reason: 'unavailable' });
        },
        onError: () => finish({ rewarded: false, reason: 'unavailable' }),
      });
    });

  return {
    async showRewarded(placement) {
      if (!deps.sdk.load.isSupported() || !deps.sdk.show.isSupported()) return { rewarded: false, reason: 'unavailable' };
      const adGroupId = await deps.adGroupIdFor(placement).catch(() => null);
      if (!adGroupId) return { rewarded: false, reason: 'unavailable' };
      if (!(await load(adGroupId))) return { rewarded: false, reason: 'not_loaded' };
      return show(adGroupId);
    },
  };
}

/** 광고 자리 → 토스 광고 그룹 id. 서버 설정을 한 번 받아 두고 쓴다 */
export function adGroupResolver(fetchPlacements: () => Promise<{ placement: string; adUnitIds: Record<string, string> }[]>) {
  let cache: Promise<Map<string, string>> | null = null;
  return async (placement: string) => {
    cache ??= fetchPlacements()
      .then((list) => new Map(list.flatMap((p) => (p.adUnitIds.toss_ads ? [[p.placement, p.adUnitIds.toss_ads] as const] : []))))
      .catch((e: unknown) => {
        cache = null; // 실패하면 다음에 다시 받는다
        throw e;
      });
    return (await cache).get(placement) ?? null;
  };
}
