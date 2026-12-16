import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 보상형 광고 한 편의 결과
enum AdOutcome {
  /// 끝까지 봤다 → 보상을 준다. 그 뒤 화면이 닫히거나 서버가 늦어도 이미 본 광고는 보상을 준다
  rewarded,

  /// 광고를 불러오지 못했다 → 보상 없이 다시 해 보라고 안내
  notLoaded,

  /// 사용자가 끝까지 보지 않고 닫았다 → 보상 없음
  closedEarly,
}

/// 버튼에 적는 광고 길이 (확정안 2-1: 보상과 길이를 먼저 보여 준다).
/// 실제 길이는 광고 네트워크마다 달라 네트워크가 정해지면 맞춘다.
const adLengthSeconds = 15;

/// 광고 버튼 문구: `광고 보고 먹이 10개 받기 · 15초`
String adLabel(String reward) => '광고 보고 $reward · $adLengthSeconds초';

/// 보상 대신 짧게 쓸 때: `광고 보기 · 15초`
const adShortLabel = '광고 보기 · $adLengthSeconds초';

/// 광고를 불러오지 못했을 때 (확정안 2-1)
const adNotLoadedMessage = '광고를 불러오지 못했어요. 잠시 뒤 다시 해 볼까요?';

/// 끝까지 보지 않고 닫았을 때
const adClosedEarlyMessage = '광고를 끝까지 보면 받을 수 있어요';

/// 보상형 광고를 한 편 보여 주고 결과를 돌려준다.
/// 광고 SDK 연동 전에는 늘 끝까지 본 것으로 처리한다. 테스트·화면 모음에서 바꿔 끼운다.
final rewardedAdProvider = Provider<Future<AdOutcome> Function()>(
  (ref) =>
      () async => AdOutcome.rewarded,
);
