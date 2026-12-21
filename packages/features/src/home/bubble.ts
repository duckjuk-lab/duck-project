import { adFood, attendanceFood } from '@dukbune/core';

/** 더기 말풍선을 누르면 할 일 */
export type BubbleAction = 'attend' | 'watchAd' | 'quiz' | 'feed' | 'goalOffer' | 'today';

export interface BubbleInput {
  attendedToday: boolean;
  adsWatched: number;
  adCap: number;
  quizDone: boolean;
  /** 광고를 낼 수 없으면(토스 500명 전 등) 광고를 권하지 않는다 */
  adsAvailable?: boolean;
  /** 목표 상품까지 모자란 포인트를 채울 수 있는 충전소 미션 이름 */
  goalOffer?: string | null;
  /** 그 미션으로 목표를 다 채우지 못하면, 하고 났을 때 모이는 비율 */
  goalPercent?: number | null;
  /** 다음 광고까지 남은 시간 */
  adWaitMs?: number;
  /** 남은 오늘 할 일 */
  tasksLeft?: number;
  todayBoxOpened?: boolean;
}

/**
 * 더기 말풍선: 지금 상황에 맞는 안내 한 줄과 누르면 할 일 (기획서 S5). Flutter: home_screen.dart _mascotBubble
 * 펫 말풍선(감정)과 달리 더기는 안내만 한다.
 */
export function mascotBubble(input: BubbleInput): { message: string; action: BubbleAction } {
  const { quizDone, tasksLeft = 0, adWaitMs = 0 } = input;
  if (!input.attendedToday) return { message: `출석하면 먹이 ${attendanceFood}개, 오늘도 와 줘서 고마워요`, action: 'attend' };
  if (input.goalOffer && input.goalPercent != null) return { message: `${input.goalOffer} 하면 목표의 ${input.goalPercent}%가 모여요`, action: 'goalOffer' };
  if (input.goalOffer) return { message: `${input.goalOffer} 하나면 목표까지 바로 모여요`, action: 'goalOffer' };
  if (input.adsAvailable === false) {
    if (!quizDone) return { message: '오늘의 퀴즈를 맞히면 먹이를 받아요', action: 'quiz' };
    return { message: '먹이를 줘 볼까요?', action: 'feed' };
  }
  if (input.adsWatched >= input.adCap) {
    if (!quizDone) return { message: '간식은 다 받았어요. 퀴즈도 풀어 볼까요?', action: 'quiz' };
    if (tasksLeft > 0) return { message: `오늘 할 일 ${tasksLeft}개 남았어요`, action: 'today' };
    return { message: input.todayBoxOpened ? '오늘 다 했어요, 최고!' : '오늘 할 일 끝! 오늘 상자를 열어 보세요', action: 'today' };
  }
  if (adWaitMs > 0) {
    const minutes = Math.ceil(adWaitMs / 60_000);
    if (!quizDone) return { message: `${minutes}분 뒤 간식이 와요. 그동안 퀴즈 하나!`, action: 'quiz' };
    if (tasksLeft > 0) return { message: `오늘 할 일 ${tasksLeft}개 남았어요`, action: 'today' };
    return { message: `${minutes}분 뒤 간식 받을 수 있어요`, action: 'watchAd' };
  }
  return { message: `광고 하나 보면 먹이가 ${adFood}개 생겨요`, action: 'watchAd' };
}
