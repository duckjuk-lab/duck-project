import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';

/// 서버에 남은 출석 기록 (`attendance_status`)
class AttendanceRecord {
  const AttendanceRecord({
    this.streak = 0,
    this.lastDay,
    this.lastProtectedOn,
    this.monthDays = 0,
  });

  /// [lastDay] 까지 이어진 날 수
  final int streak;
  final DateTime? lastDay;
  final DateTime? lastProtectedOn;

  /// [lastDay] 가 속한 달에 출석한 날 수
  final int monthDays;

  factory AttendanceRecord.fromRow(Map<String, dynamic> row) {
    DateTime? day(String key) {
      final v = row[key] as String?;
      return v == null ? null : DateTime.parse(v);
    }

    return AttendanceRecord(
      streak: (row['streak'] as num?)?.toInt() ?? 0,
      lastDay: day('last_day'),
      lastProtectedOn: day('last_protected_on'),
      monthDays: (row['month_days'] as num?)?.toInt() ?? 0,
    );
  }
}

/// 출석 서버 저장 (RPC `check_in`). 날짜는 서버가 한국 날짜로 센다.
class AttendanceRepository {
  AttendanceRepository(this._client);

  final SupabaseClient _client;

  Future<AttendanceRecord> fetch() async {
    final row = await _client
        .from('attendance_status')
        .select('streak, last_day, last_protected_on, month_days')
        .maybeSingle();
    return row == null
        ? const AttendanceRecord()
        : AttendanceRecord.fromRow(row);
  }

  /// 오늘 출석. [protect] 면 어제 끊긴 연속을 잇는다. 이미 했거나 못 지키면 서버가 거절한다.
  Future<AttendanceRecord> checkIn({bool protect = false}) async {
    final rows = await _client.rpc<List<dynamic>>(
      'check_in',
      params: {'p_protect': protect},
    );
    return AttendanceRecord.fromRow(rows.first as Map<String, dynamic>);
  }
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final attendanceRepositoryProvider = Provider<AttendanceRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return AttendanceRepository(Supabase.instance.client);
});

/// 서버에 남은 출석 기록
final remoteAttendanceProvider = FutureProvider<AttendanceRecord?>((ref) async {
  return ref.watch(attendanceRepositoryProvider)?.fetch();
});
