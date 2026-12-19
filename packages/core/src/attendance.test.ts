import { describe, expect, it } from 'vitest';
import {
  attendanceFromRecord,
  attendanceRecordFromRow,
  canProtectStreak,
  daysToAttendanceGift,
  emptyAttendanceRecord,
  isGiftDay,
  nextAttendanceDay,
  nextProtectOn,
  type AttendanceRecord,
} from './index';

// Flutter: app/test/features/rewards/attendance_record_test.dart
const now = new Date(2026, 11, 18, 9);
const on = (daysAgo: number, streak = 5): AttendanceRecord => ({
  ...emptyAttendanceRecord,
  streak,
  lastDay: new Date(2026, 11, 18 - daysAgo),
});

describe('출석', () => {
  it('선물 상자를 받은 뒤에도 남은 날을 7일 주기로 센다', () => {
    const at = (streak: number, attendedToday: boolean) => daysToAttendanceGift({ streak, attendedToday, brokenStreak: 0, lastProtectedAt: null });
    expect([at(6, false), at(7, true), at(7, false), at(8, true), at(13, true)]).toEqual([0, 0, 6, 6, 1]);
  });

  it('서버 행을 읽는다', () => {
    const r = attendanceRecordFromRow({ streak: 4, last_day: '2026-12-17', last_protected_on: null, month_days: 9 });
    expect(r.streak).toBe(4);
    expect(r.lastDay).toEqual(new Date(2026, 11, 17));
    expect(r.monthDays).toBe(9);
  });

  it('오늘 했으면 출석함, 어제 했으면 이어진다', () => {
    const today = attendanceFromRecord(on(0), now);
    expect([today.attendedToday, today.streak]).toEqual([true, 5]);
    const yesterday = attendanceFromRecord(on(1), now);
    expect([yesterday.attendedToday, nextAttendanceDay(yesterday)]).toEqual([false, 6]);
  });

  it('어제 하루 빠지면 끊긴 연속, 더 빠지면 처음부터', () => {
    const missed = attendanceFromRecord(on(2), now);
    expect([missed.streak, missed.brokenStreak]).toEqual([0, 5]);
    expect(canProtectStreak(missed, now)).toBe(true);
    const gone = attendanceFromRecord(on(3), now);
    expect([gone.streak, gone.brokenStreak, nextAttendanceDay(gone)]).toEqual([0, 0, 1]);
  });

  it('처음 쓰는 사람은 1일째부터', () => {
    const first = attendanceFromRecord(emptyAttendanceRecord, now);
    expect([first.attendedToday, nextAttendanceDay(first)]).toEqual([false, 1]);
    expect(daysToAttendanceGift(first)).toBe(6);
  });

  it('연속 지키기는 3일 이상 끊겼을 때만, 7일에 한 번', () => {
    expect(canProtectStreak(attendanceFromRecord(on(2, 2), now), now)).toBe(false);
    const recent = attendanceFromRecord({ ...on(2), lastProtectedOn: new Date(2026, 11, 13) }, now);
    expect(nextProtectOn(recent, now)).toEqual(new Date(2026, 11, 20));
    expect(canProtectStreak(recent, now)).toBe(false);
    const old = attendanceFromRecord({ ...on(2), lastProtectedOn: new Date(2026, 11, 11) }, now);
    expect(canProtectStreak(old, now)).toBe(true);
  });

  it('7일째 출석한 날이 상자 날', () => {
    expect(isGiftDay({ streak: 7, attendedToday: true, brokenStreak: 0, lastProtectedAt: null })).toBe(true);
    expect(isGiftDay({ streak: 7, attendedToday: false, brokenStreak: 0, lastProtectedAt: null })).toBe(false);
    expect(isGiftDay({ streak: 6, attendedToday: true, brokenStreak: 0, lastProtectedAt: null })).toBe(false);
  });
});
