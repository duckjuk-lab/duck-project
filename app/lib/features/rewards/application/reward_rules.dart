/// 운영 기획의 보상 값 (docs/operations-plan.md). 1P = 1원.
///
/// 실제 지급은 서버가 정한다. 앱은 안내 문구와 서버 연동 전 예시 지급에만 쓴다.
library;

/// 출석: 매일 1P + 먹이 5개, 7일째 상자 5P (광고 보면 2배)
const attendancePoints = 1;
const attendanceFood = 5;
const attendanceCycle = 7;
const attendanceGiftPoints = 5;

/// 퀴즈: 정답 1P + 먹이 5개
const quizPoints = 1;
const quizFood = 5;

/// 오늘의 미션: 보상형 광고 1회 = 미션 1회, 하루 10회.
/// 1회마다 1~10P 랜덤(기대값 2P) + 먹이 10개. 10회 다 하면 룰렛 1회.
const adDailyLimit = 10;
const adFood = 10;

/// 광고 보너스 확률표 (기대값 2P). 실제 확률·지급은 서버가 정한다.
const adBonusOdds = [
  (label: '1P', points: 1, percent: 70),
  (label: '2P', points: 2, percent: 15),
  (label: '5P', points: 5, percent: 10),
  (label: '10P', points: 10, percent: 5),
];

/// 룰렛: 무료 1회(기대값 2P), 가끔 50P. 추가 회전은 광고.
const rouletteJackpot = 50;

/// 펫 키우기: 먹이 2,000개를 주면 1,500원 기프티콘 자동 발송
const petGrowFood = 2000;
const petGiftWon = 1500;

/// 성장 단계 수 (단계마다 먹이 400개)
const petStages = 5;

/// 하루에 모을 수 있는 먹이 (광고 10회 + 퀴즈 + 출석). 다 키울 때까지 남은 날 계산에 쓴다.
const expectedDailyFood = adDailyLimit * adFood + quizFood + attendanceFood;

/// 스트릭 지키기 (기획서 3-2, #14·#15): 연속 3일 이상이 어제 끊겼을 때, 7일에 한 번, 광고 1번.
/// 광고는 하루 광고 횟수에 넣지 않는다.
const streakProtectMinDays = 3;
const streakProtectEvery = Duration(days: 7);
