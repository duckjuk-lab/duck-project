import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../redemption/application/catalog.dart';

/// 스토어 리뷰를 묻는 순간 (기획서 3-13). 좋은 일이 막 끝난 때만 묻는다.
enum ReviewMoment {
  /// 성장 단계 업 화면(2단계 이상)을 닫을 때
  stageUp,

  /// 14일 연속 출석 보상을 닫을 때
  streak14,

  /// 기프티콘을 `사용 완료로 표시` 한 뒤
  couponUsed,
}

class ReviewPromptState {
  const ReviewPromptState({
    required this.installedAt,
    this.lastAskedAt,
    this.askCount = 0,
    this.lastTroubleAt,
  });

  /// 앱을 처음 연 날
  final DateTime installedAt;

  /// 마지막으로 리뷰를 물은 때
  final DateTime? lastAskedAt;

  /// 지금까지 물은 횟수
  final int askCount;

  /// 문의를 보냈거나 지급 실패·오류를 본 때
  final DateTime? lastTroubleAt;

  ReviewPromptState copyWith({
    DateTime? lastAskedAt,
    int? askCount,
    DateTime? lastTroubleAt,
  }) => ReviewPromptState(
    installedAt: installedAt,
    lastAskedAt: lastAskedAt ?? this.lastAskedAt,
    askCount: askCount ?? this.askCount,
    lastTroubleAt: lastTroubleAt ?? this.lastTroubleAt,
  );
}

/// 리뷰 요청 규칙 (기획서 3-13). 묻지 않는 때가 하나라도 맞으면 묻지 않는다.
/// 서버 연동 때 기기 저장소에 남긴다 (지금은 앱을 다시 열면 처음부터).
class ReviewPromptController extends Notifier<ReviewPromptState> {
  @override
  ReviewPromptState build() {
    final now = ref.read(clockProvider)();
    // 시안 예시: 펫을 데려온 날과 같이 23일 전에 설치
    return ReviewPromptState(
      installedAt: now.subtract(const Duration(days: 23)),
    );
  }

  /// 지금 물어도 되는지
  bool canAsk(DateTime now) {
    final s = state;
    if (now.difference(s.installedAt) < reviewMinInstallAge) return false;
    if (s.askCount >= reviewMaxAsks) return false;
    final last = s.lastAskedAt;
    if (last != null && now.difference(last) < reviewAskGap) return false;
    final trouble = s.lastTroubleAt;
    if (trouble != null && now.difference(trouble) < reviewTroubleQuiet) {
      return false;
    }
    final coupons = ref.read(couponProvider);
    for (final d in coupons.deliveries) {
      // 교환 신청 뒤 아직 발송 전이면 묻지 않는다
      if (d.status == DeliveryStatus.preparing) return false;
      // 하루 안에 교환이 막혔으면 묻지 않는다
      if (d.status == DeliveryStatus.needsReview &&
          now.difference(d.requestedAt) < reviewTroubleQuiet) {
        return false;
      }
    }
    return true;
  }

  /// 물었다고 남긴다
  void asked(DateTime now) =>
      state = state.copyWith(lastAskedAt: now, askCount: state.askCount + 1);

  /// 문의를 보냈거나 지급 실패·오류를 봤다
  void trouble(DateTime now) => state = state.copyWith(lastTroubleAt: now);
}

final reviewPromptProvider =
    NotifierProvider<ReviewPromptController, ReviewPromptState>(
      ReviewPromptController.new,
    );

/// 설치 뒤 이만큼 지나야 묻는다
const reviewMinInstallAge = Duration(days: 3);

/// 한 번 물은 뒤 다시 묻기까지
const reviewAskGap = Duration(days: 90);

/// 최대 몇 번까지 묻는지
const reviewMaxAsks = 3;

/// 문의·오류·교환 막힘 뒤 묻지 않는 기간
const reviewTroubleQuiet = Duration(days: 1);

/// 리뷰를 묻는 연속 출석 날
const reviewStreakDay = 14;
