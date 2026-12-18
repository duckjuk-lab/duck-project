import { describe, expect, it } from 'vitest';
import { clockLabel, dayHeading, daysTogether, inquiryReady, noticeLabel, timeAgo, visibleFaqs } from './index';

describe('고객센터·시각', () => {
  it('꺼진 기능의 질문은 숨긴다', () => {
    const topics = new Set(visibleFaqs({ redemption: false, offerwall: false }).map((f) => f.topic));
    expect(topics.has('교환')).toBe(false);
    expect(topics.has('충전소')).toBe(false);
    expect(topics.has('펫')).toBe(true);
  });

  it('문의는 공백 빼고 5~1000자', () => {
    expect(inquiryReady('  안녕  ')).toBe(false);
    expect(inquiryReady('안녕하세요')).toBe(true);
    expect(inquiryReady('가'.repeat(1001))).toBe(false);
  });

  it('공지 종류 이름', () => {
    expect(noticeLabel('odds_change')).toBe('확률 변경');
    expect(noticeLabel('모름')).toBe('안내');
  });

  it('시각 표기', () => {
    const now = new Date(2026, 11, 18, 15, 5);
    expect(timeAgo(new Date(2026, 11, 18, 15, 4, 30), now)).toBe('방금');
    expect(timeAgo(new Date(2026, 11, 18, 14, 50), now)).toBe('15분 전');
    expect(timeAgo(new Date(2026, 11, 18, 9), now)).toBe('6시간 전');
    expect(timeAgo(new Date(2026, 11, 15, 9), now)).toBe('3일 전');
    expect(dayHeading(new Date(2026, 11, 18, 1), now)).toBe('12월 18일 오늘');
    expect(dayHeading(new Date(2026, 11, 17, 23), now)).toBe('12월 17일 어제');
    expect(dayHeading(new Date(2026, 11, 3), now)).toBe('12월 3일');
    expect(clockLabel(now)).toBe('오후 3:05');
    expect(clockLabel(new Date(2026, 11, 18, 0, 7))).toBe('오전 12:07');
    expect(daysTogether(new Date(2026, 11, 1, 22), now)).toBe(18);
  });
});
