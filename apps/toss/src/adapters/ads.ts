import type { LoadFullScreenAdParams, ShowFullScreenAdParams } from '@apps-in-toss/framework';
import type { AdService, RewardedAdResult } from '@dukbune/platform';

/** 토스 전면·보상형 광고 SDK 에서 쓰는 두 함수 (테스트에서 바꿔 끼운다) */
export interface TossAdSdk {
  load: ((params: LoadFullScreenAdParams) => () => void) & { isSupported: () => boolean };
  show: ((params: ShowFullScreenAdParams) => () => void) & { isSupported: () => boolean };
}

/** 광고를 불러오는 데 이만큼 넘게 걸리면 "지금은 볼 수 없어요" 로 끝낸다 */
const loadTimeoutMs = 15_000;

/** 광고 운영 자격(자연 유입 방문자 500명 등)이 안 돼 광고가 막힌 지면. 받으면 광고 버튼을 숨겨야 한다 */
export const adBlockedErrorCode = 1005;

type LoadResult = 'loaded' | 'blocked' | 'failed';

const errorCode = (err: unknown) => (typeof err === 'object' && err !== null && 'code' in err ? Number((err as { code: unknown }).code) : null);

/**
 * 보상형 광고. 광고 그룹 id 는 서버 ad_placements.ad_unit_ids.toss_ads 에서 받는다.
 * 끝까지 봐서 SDK 가 userEarnedReward 를 보냈을 때만 rewarded: true (그때만 앱이 claim_ad_reward 를 부른다).
 * 토스 광고는 서버 확인 값이 없어 token 은 비워 둔다 → 서버는 먹이만 주고 포인트는 주지 않는다.
 * isAvailable 이 광고를 미리 불러 두면 showRewarded 는 바로 띄운다 (토스 가이드: load → loaded 뒤 show).
 * 1005 를 한 번 받으면 이 실행 동안은 광고를 다시 부르지 않는다.
 */
export function createTossAds(deps: { sdk: TossAdSdk; adGroupIdFor: (placement: string) => Promise<string | null>; timeoutMs?: number }): AdService {
  const timeoutMs = deps.timeoutMs ?? loadTimeoutMs;
  const loaded = new Set<string>();
  let blocked = false;

  const load = (adGroupId: string) =>
    new Promise<LoadResult>((resolve) => {
      let done = false;
      const finish = (r: LoadResult) => {
        if (done) return;
        done = true;
        clearTimeout(timer);
        if (r === 'blocked') blocked = true;
        if (r === 'loaded') loaded.add(adGroupId);
        resolve(r);
      };
      const timer = setTimeout(() => finish('failed'), timeoutMs);
      deps.sdk.load({
        options: { adGroupId },
        onEvent: (e) => e.type === 'loaded' && finish('loaded'),
        onError: (err) => finish(errorCode(err) === adBlockedErrorCode ? 'blocked' : 'failed'),
      });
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
        onError: (err) => {
          if (errorCode(err) === adBlockedErrorCode) blocked = true;
          finish({ rewarded: false, reason: 'unavailable' });
        },
      });
    });

  const groupFor = async (placement: string) => {
    if (blocked || !deps.sdk.load.isSupported() || !deps.sdk.show.isSupported()) return null;
    return deps.adGroupIdFor(placement).catch(() => null);
  };

  return {
    async isAvailable(placement) {
      const adGroupId = await groupFor(placement);
      if (!adGroupId) return false;
      if (loaded.has(adGroupId)) return true;
      return (await load(adGroupId)) !== 'blocked';
    },
    async showRewarded(placement) {
      const adGroupId = await groupFor(placement);
      if (!adGroupId) return { rewarded: false, reason: 'unavailable' };
      if (!loaded.has(adGroupId)) {
        const r = await load(adGroupId);
        if (r === 'blocked') return { rewarded: false, reason: 'unavailable' };
        if (r === 'failed') return { rewarded: false, reason: 'not_loaded' };
      }
      loaded.delete(adGroupId); // 불러 둔 광고는 한 번 띄우면 끝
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
