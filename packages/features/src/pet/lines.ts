import type { Hunger, Meal } from '@dukbune/core';

/** 펫 방에서 펫이 하는 말. Flutter: pet/application/pet.dart */
export const petTouchLines: Record<Hunger, readonly string[]> = {
  full: ['헤헤, 좋아요', '더 쓰다듬어 주세요', '기분 최고예요', '간질간질해요', '같이 놀아요!'],
  peckish: ['배가 조금 고파요', '밥 시간 언제예요?', '간식 생각나요', '쓰다듬어 줘서 좋아요', '꼬르륵…'],
  hungry: ['배에서 소리 나요', '먹이 주세요', '밥 먹고 싶어요', '꼬르륵 소리 들려요?', '조금만 주세요…'],
  waiting: ['보고 싶었어요!', '어디 갔었어요?', '다시 와 줘서 좋아요', '기다리고 있었어요', '반가워요!'],
};
/** 48시간 넘게 쉬었다 먹이를 받았을 때 (기획서 P0-11) */
export const petReunionLine = '다시 만나서 반가워요';
/** 너무 많이 쓰다듬으면 한 번 하는 말 */
export const petTickledLine = '간지러워요!';
export const petFedLine = '냠냠, 맛있어요!';
/** 밥 시간에 처음 먹었을 때 */
export const mealFedLines: Record<Meal, string> = { breakfast: '아침밥 최고예요!', lunch: '점심 먹으니 힘이 나요', dinner: '저녁 먹고 졸려요…' };
