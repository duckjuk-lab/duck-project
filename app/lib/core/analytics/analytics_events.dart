/// Firebase Analytics 이벤트 이름. 이벤트 파라미터에 개인정보를 넣지 않는다.
abstract final class AnalyticsEvents {
  static const signUp = 'sign_up';
  static const duckFeed = 'duck_feed';
  static const missionComplete = 'mission_complete';
  static const rewardClaim = 'reward_claim';
  static const redemptionSuccess = 'redemption_success';
  static const petProfileCreated = 'pet_profile_created';
  static const petBenefitView = 'pet_benefit_view';
}
