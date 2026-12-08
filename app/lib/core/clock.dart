import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 현재 시각. 테스트에서 override 해서 시간을 고정한다.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
