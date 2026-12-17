import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 날짜와 상관없이 이 기기에 남기는 값 (펫 상태, 서버에 아직 없는 적립).
/// 그날만 의미 있는 값은 DayStore 를 쓴다.
abstract class LocalStore {
  String? read(String key);
  void write(String key, String value);
}

/// 테스트·둘러보기: 메모리에만
class MemoryLocalStore implements LocalStore {
  final _values = <String, String>{};

  @override
  String? read(String key) => _values[key];

  @override
  void write(String key, String value) => _values[key] = value;
}

class PrefsLocalStore implements LocalStore {
  PrefsLocalStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? read(String key) => _prefs.getString('local.$key');

  @override
  void write(String key, String value) => _prefs.setString('local.$key', value);
}

/// 앱 시작 때 기기 저장소로 바꾼다
final localStoreProvider = Provider<LocalStore>((ref) => MemoryLocalStore());
