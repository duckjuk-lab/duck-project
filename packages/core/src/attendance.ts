/**
 * 출석 규칙. Flutter: features/rewards/application/attendance.dart
 */
import { addDays, calendarDaysBetween, parseDay, startOfDay } from './day';
import { attendanceCycle, streakProtectEveryDays, streakProtectMinDays } from './rewards';

/** 서버 attendance_status 한 줄 */
export interface AttendanceRecord {
  streak: number;
  lastDay: Date | null;
  lastProtectedOn: Date | null;
  /** 이번 달 출석 날 수 */
  monthDays: number;
}

export const emptyAttendanceRecord: AttendanceRecord = { streak: 0, lastDay: null, lastProtectedOn: null, monthDays: 0 };

export function attendanceRecordFromRow(row: {
  streak?: number | null;
  last_day?: string | null;
  last_protected_on?: string | null;
  month_days?: number | null;
}): AttendanceRecord {
  return {
    streak: row.streak ?? 0,
    lastDay: row.last_day ? parseDay(row.last_day) : null,
    lastProtectedOn: row.last_protected_on ? parseDay(row.last_protected_on) : null,
    monthDays: row.month_days ?? 0,
  };
}

export interface AttendanceState {
  /** 이어서 출석한 날 수 (오늘 출석했으면 오늘 포함) */
  streak: number;
  attendedToday: boolean;
  /** 어제 하루 빠져서 끊긴 연속 일수. 0이면 끊기지 않았다. 끊긴 동안 streak 은 0 */
  brokenStreak: number;
  /** 마지막으로 연속을 지킨 때 */
  lastProtectedAt: Date | null;
}

/** 서버 기록을 오늘 기준 상태로 바꾼다. 어제 했으면 이어지고, 어제 하루 빠졌으면 끊긴 연속으로, 더 빠졌으면 0 */
export function attendanceFromRecord(r: AttendanceRecord, now: Date): AttendanceState {
  const gap = r.lastDay ? calendarDaysBetween(r.lastDay, now) : null;
  return {
    streak: gap === 0 || gap === 1 ? r.streak : 0,
    attendedToday: gap === 0,
    brokenStreak: gap === 2 ? r.streak : 0,
    lastProtectedAt: r.lastProtectedOn,
  };
}

/** 연속 지키기를 다시 쓸 수 있는 날. null 이면 지금 쓸 수 있다 */
export function nextProtectOn(s: AttendanceState, now: Date): Date | null {
  if (!s.lastProtectedAt) return null;
  const next = addDays(startOfDay(s.lastProtectedAt), streakProtectEveryDays);
  return now < next ? next : null;
}

/** 어제 끊긴 연속을 광고 보고 지킬 수 있는지 */
export function canProtectStreak(s: AttendanceState, now: Date): boolean {
  return !s.attendedToday && s.brokenStreak >= streakProtectMinDays && nextProtectOn(s, now) === null;
}

/** 오늘 출석으로 7일째 상자를 열었는지 */
export function isGiftDay(s: AttendanceState): boolean {
  return s.attendedToday && s.streak > 0 && s.streak % attendanceCycle === 0;
}

/** 오늘 출석하면 몇 일째인지 */
export function nextAttendanceDay(s: AttendanceState): number {
  return s.attendedToday ? s.streak : s.streak + 1;
}

/** 7일째 선물 상자까지 남은 날 (오늘 출석을 포함해 센다). 상자를 받은 다음 날부터 다시 센다 */
export function daysToAttendanceGift(s: AttendanceState): number {
  return (attendanceCycle - (nextAttendanceDay(s) % attendanceCycle)) % attendanceCycle;
}
