import { adFood, attendanceFood } from '@dukbune/core';

/** 더기 말풍선을 누르면 할 일 */
export type BubbleAction = 'attend' | 'watchAd' | 'quiz' | 'feed';

export interface BubbleInput {
  attendedToday: boolean;
  adsWatched: number;
  adCap: number;
  quizDone: boolean;
  /** 광고를 낼 수 없으면(토스 500명 전 등) 광고를 권하지 않는다 */
  adsAvailable?: boolean;
}

/**
 * 더기 말풍선: 지금 상황에 맞는 안내 한 줄과 누르면 할 일 (기획서 S5). Flutter: home_screen.dart _mascotBubble
 * 펫 말풍선(감정)과 달리 더기는 안내만 한다.
 * 1차 미니앱에서 빠진 것: 목표 상품·충전소 안내(교환·오퍼월 꺼짐), 오늘 할 일 안내, 광고 사이 대기 시간.
 */
export function mascotBubble(input: BubbleInput): { message: string; action: BubbleAction } {
  if (!input.attendedToday) return { message: `출석하면 먹이 ${attendanceFood}개, 오늘도 와 줘서 고마워요`, action: 'attend' };
  if (input.adsAvailable === false) {
    if (!input.quizDone) return { message: '오늘의 퀴즈를 맞히면 먹이를 받아요', action: 'quiz' };
    return { message: '먹이를 줘 볼까요?', action: 'feed' };
  }
  if (input.adsWatched >= input.adCap) {
    if (!input.quizDone) return { message: '간식은 다 받았어요. 퀴즈도 풀어 볼까요?', action: 'quiz' };
    return { message: '간식은 다 받았어요. 먹이를 줘 볼까요?', action: 'feed' };
  }
  return { message: `광고 하나 보면 먹이가 ${adFood}개 생겨요`, action: 'watchAd' };
}
