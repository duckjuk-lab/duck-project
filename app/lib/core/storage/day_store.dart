import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 그날만 의미 있는 기록(오늘 퀴즈 답, 오늘 연 상자)을 이 기기에 남긴다.
/// 날짜가 바뀌면 읽지 않는다. 앱을 다시 켜도 같은 날이면 이어진다.
abstract class DayStore {
  String? read(String key, DateTime now);
  void write(String key, String value, DateTime now);
}

String _dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// 테스트·둘러보기: 메모리에만
class MemoryDayStore implements DayStore {
  final _values = <String, String>{};

  @override
  String? read(String key, DateTime now) {
    final v = _values[key];
    final prefix = '${_dayKey(now)}|';
    return v != null && v.startsWith(prefix)
        ? v.substring(prefix.length)
        : null;
  }

  @override
  void write(String key, String value, DateTime now) =>
      _values[key] = '${_dayKey(now)}|$value';
}

class PrefsDayStore implements DayStore {
  PrefsDayStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? read(String key, DateTime now) {
    final v = _prefs.getString('day.$key');
    final prefix = '${_dayKey(now)}|';
    return v != null && v.startsWith(prefix)
        ? v.substring(prefix.length)
        : null;
  }

  @override
  void write(String key, String value, DateTime now) =>
      _prefs.setString('day.$key', '${_dayKey(now)}|$value');
}

/// 앱 시작 때 기기 저장소로 바꾼다
final dayStoreProvider = Provider<DayStore>((ref) => MemoryDayStore());
