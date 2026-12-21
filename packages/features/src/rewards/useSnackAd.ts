import { useApi, useClock } from '../app/api';
import { routes, useNavigator } from '../app/navigation';
import { adErrorMessage, adMissMessage, snackAdPlacement, useAdAvailable, useAdUsed, useWatchAd } from '../app/server';
import { useSample, useSampleActions, useSampleStore } from '../sample/store';
import { adDailyLimit } from '@dukbune/core';
import { showToast } from '@dukbune/ui';

const cooldownMs = 5 * 60_000;

/**
 * 광고 보고 간식 받기 (홈·더기 말풍선·혜택 탭이 함께 쓴다). Flutter: rewards/presentation/watch_ad.dart
 * 볼 수 있으면 보고 보상 화면으로, 아니면 언제 볼 수 있는지 알려 준다.
 * 광고 사이 5분 대기는 서버에 없는 규칙이라 예시(가짜 API)에서만 흉내 낸다.
 */
export function useSnackAd() {
  const clock = useClock();
  const nav = useNavigator();
  const api = useApi();
  const store = useSampleStore();
  const actions = useSampleActions();
  const nextAt = useSample((s) => s.adNextAt);
  const watched = useAdUsed(snackAdPlacement);
  const available = useAdAvailable(snackAdPlacement);
  const ad = useWatchAd(snackAdPlacement);
  const reachedLimit = watched >= adDailyLimit;
  const waitMs = () => Math.max(0, (nextAt?.getTime() ?? 0) - clock().getTime());

  const watch = () => {
    if (ad.isPending) return;
    if (reachedLimit) return showToast('오늘 볼 수 있는 광고를 다 봤어요');
    const left = Math.floor(waitMs() / 1000);
    if (left > 0) return showToast(`${left >= 60 ? `${Math.floor(left / 60)}분 ` : ''}${left % 60}초 뒤에 다시 볼 수 있어요`);
    ad.mutate(undefined, {
      onSuccess: (r) => {
        if (r.kind !== 'rewarded') return showToast(adMissMessage(r.reason));
        store.setState({ lastAdBonus: r.pointsPending, adNextAt: api.samples ? new Date(clock().getTime() + cooldownMs) : null });
        if (api.samples) actions.adWatched();
        nav.push(routes.adBonus);
      },
      onError: (e) => showToast(adErrorMessage(e)),
    });
  };

  return { watched, reachedLimit, available, pending: ad.isPending, waitMs, watch };
}
