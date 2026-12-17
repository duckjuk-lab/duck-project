import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 함께 사는 반려동물의 사진·생일 (기획서 3-2 우리 아이 액자, 3-10 우리 아이들 카드).
///
/// 개발 제안 (논의 필요):
/// - 사진은 서버에 올리지 않고 이 기기에만 둔다 (저장 비용 없음, 기기를 바꾸면 다시 골라야 한다).
/// - 생일(월·일)도 이 기기에만 둔다. "다음 기념일"은 생일만 센다 (데려온 날은 받지 않는다).
class OurPetExtra {
  const OurPetExtra({this.photoPath, this.birthMonth, this.birthDay});

  final String? photoPath;
  final int? birthMonth;
  final int? birthDay;

  bool get hasBirthday => birthMonth != null && birthDay != null;

  /// 다음 생일까지 남은 날 (오늘이면 0). 생일을 모르면 null.
  int? daysToBirthday(DateTime now) {
    final m = birthMonth;
    final d = birthDay;
    if (m == null || d == null) return null;
    final today = DateTime(now.year, now.month, now.day);
    var next = DateTime(now.year, m, d);
    if (next.isBefore(today)) next = DateTime(now.year + 1, m, d);
    return next.difference(today).inDays;
  }
}

/// 사진·생일을 남기는 곳
abstract class OurPetStore {
  OurPetExtra load();
  Future<void> save(OurPetExtra extra);
}

class MemoryOurPetStore implements OurPetStore {
  MemoryOurPetStore([this._extra = const OurPetExtra()]);

  OurPetExtra _extra;

  @override
  OurPetExtra load() => _extra;

  @override
  Future<void> save(OurPetExtra extra) async => _extra = extra;
}

class PrefsOurPetStore implements OurPetStore {
  PrefsOurPetStore(this._prefs);

  final SharedPreferences _prefs;

  static const _photo = 'our_pet.photo';
  static const _month = 'our_pet.birth_month';
  static const _day = 'our_pet.birth_day';

  @override
  OurPetExtra load() => OurPetExtra(
    photoPath: _prefs.getString(_photo),
    birthMonth: _prefs.getInt(_month),
    birthDay: _prefs.getInt(_day),
  );

  @override
  Future<void> save(OurPetExtra extra) async {
    Future<void> put(String k, Object? v) async => switch (v) {
      null => _prefs.remove(k),
      final String s => _prefs.setString(k, s),
      final int i => _prefs.setInt(k, i),
      _ => Future.value(),
    };
    await put(_photo, extra.photoPath);
    await put(_month, extra.birthMonth);
    await put(_day, extra.birthDay);
  }
}

/// 앱 시작 때 기기 저장소로 바꾼다. 테스트·둘러보기는 메모리.
final ourPetStoreProvider = Provider<OurPetStore>((ref) => MemoryOurPetStore());

class OurPetController extends Notifier<OurPetExtra> {
  @override
  OurPetExtra build() => ref.watch(ourPetStoreProvider).load();

  Future<void> update(OurPetExtra extra) async {
    state = extra;
    await ref.read(ourPetStoreProvider).save(extra);
  }

  /// 갤러리에서 사진을 골라 앱 폴더에 복사해 둔다. 고르지 않으면 false.
  Future<bool> pickPhoto() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (file == null) return false;
    final dir = await getApplicationDocumentsDirectory();
    final path =
        '${dir.path}/our_pet_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await file.saveTo(path);
    final old = state.photoPath;
    if (old != null) {
      try {
        await File(old).delete();
      } on Object {
        // 지난 사진을 못 지워도 괜찮다
      }
    }
    await update(
      OurPetExtra(
        photoPath: path,
        birthMonth: state.birthMonth,
        birthDay: state.birthDay,
      ),
    );
    return true;
  }
}

final ourPetProvider = NotifierProvider<OurPetController, OurPetExtra>(
  OurPetController.new,
);
