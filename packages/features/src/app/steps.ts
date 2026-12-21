import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { queryKeys, rejectReason } from '@dukbune/api';
import { usePlatform } from '@dukbune/platform';
import { useApi, useClock } from './api';

/** 걸음 보상: 이만큼 걸으면 먹이를 받는다 */
export const stepGoal = 5000;
export const stepFood = 3;

/** 오늘 걸음 수. 걸음을 읽을 수 없는 앱(토스)은 null */
export function useTodaySteps(): number | null {
  const platform = usePlatform();
  const { data } = useQuery({ queryKey: ['steps', platform.channel], queryFn: () => platform.device.todaySteps().catch(() => null) });
  return platform.capabilities.steps ? (data ?? null) : null;
}

/** 걸음 보상 받기. 하루 한 번은 서버(claim_food)가 지키고, 받았는지는 기기에 하루 단위로 적는다 */
export function useStepReward() {
  const api = useApi();
  const qc = useQueryClient();
  const { storage } = usePlatform();
  const key = `stepsClaimed:${useClock()().toDateString()}`;
  const claimed = useQuery({ queryKey: [key], queryFn: async () => (await storage.getItem(key)) === '1', staleTime: Infinity });
  const claim = useMutation({
    mutationFn: async () => {
      try {
        await api.rewards.claimFood('steps');
      } catch (e) {
        // 이미 받았으면 받은 것으로 보여 준다
        if (rejectReason(e) !== 'limit_reached') throw e;
      }
      await storage.setItem(key, '1');
    },
    onSuccess: () => qc.setQueryData([key], true),
    onSettled: () => qc.invalidateQueries({ queryKey: queryKeys.wallet }),
  });
  return { claimed: claimed.data === true, claim };
}
