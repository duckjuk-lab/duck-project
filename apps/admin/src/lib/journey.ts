/** 앱 사용자 여정 7단계 = 왼쪽 메뉴. 서비스마다 단계 안의 기능만 다르고 틀은 같다. */
export type StageId = 'acquisition' | 'onboarding' | 'activity' | 'ads' | 'earn' | 'exchange' | 'revisit';

export type Stage = {
  id: StageId;
  no: number;
  name: string;
  desc: string;
  /** 위쪽 지표 (2단계에서 이벤트 기록 뒤 채운다) */
  metrics: string[];
};

export const STAGES: readonly Stage[] = [
  { id: 'acquisition', no: 1, name: '유입', desc: '설치, 가입', metrics: ['설치 → 가입 전환율', '유입 경로·캠페인별 가입', '초대 수'] },
  { id: 'onboarding', no: 2, name: '첫 경험', desc: '펫 고르기, 첫 미션', metrics: ['온보딩 화면별 이탈', '첫 미션 완료율', '첫 미션까지 걸린 시간'] },
  { id: 'activity', no: 3, name: '활동', desc: '밥 주기, 미션, 퀴즈, 룰렛', metrics: ['기능별 참여율', '1인 하루 활동 수'] },
  { id: 'ads', no: 4, name: '광고 시청', desc: '보상형 광고, 오퍼월', metrics: ['노출 → 누름 → 시청 완료 → 보상', '네트워크별 eCPM·수익'] },
  { id: 'earn', no: 5, name: '적립', desc: '포인트', metrics: ['1인 하루 적립', '총 지급액', '지급액 대비 광고 수익', '이상 적립 의심 계정'] },
  { id: 'exchange', no: 6, name: '교환', desc: '기프티콘', metrics: ['가입 → 첫 교환 전환율', '교환 신청 수·승인률', '기프티콘 비용'] },
  { id: 'revisit', no: 7, name: '재방문', desc: '푸시, 스트릭, 밥 시간', metrics: ['D1·D7·D30 리텐션', '스트릭 유지율', '푸시 발송 → 열람 → 복귀율', '휴면 수'] },
];

export function stageById(id: string): Stage | undefined {
  return STAGES.find((s) => s.id === id);
}

export const COMMON_TOOLS = [
  { path: 'members', name: '회원 조회' },
  { path: 'support', name: '고객센터' },
  { path: 'finance', name: '매출·비용' },
  { path: 'admin', name: '관리자·권한' },
] as const;
