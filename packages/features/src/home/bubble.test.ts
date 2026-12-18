import { describe, expect, it } from 'vitest';
import { mascotBubble } from './bubble';

describe('더기 말풍선', () => {
  it('출석 전에는 출석으로 이끈다', () => {
    expect(mascotBubble({ attendedToday: false, adsWatched: 0, adCap: 10 }).action).toBe('attend');
  });
  it('출석 뒤에는 광고, 광고를 다 보면 먹이 주기로', () => {
    expect(mascotBubble({ attendedToday: true, adsWatched: 3, adCap: 10 })).toEqual({ message: '광고 하나 보면 먹이가 10개 생겨요', action: 'watchAd' });
    expect(mascotBubble({ attendedToday: true, adsWatched: 10, adCap: 10 }).action).toBe('feed');
  });
});
