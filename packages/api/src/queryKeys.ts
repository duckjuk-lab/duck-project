/**
 * TanStack Query 키. 화면은 이 키로 서버 데이터를 읽고, 보상을 받은 뒤 같은 키를 무효화해 다시 읽는다.
 */
export const queryKeys = {
  attendance: ['attendance'] as const,
  wallet: ['wallet'] as const,
  myEarnedPoints: ['wallet', 'earned'] as const,
  pet: ['pet'] as const,
  affection: ['pet', 'affection'] as const,
  quiz: (kind: string) => ['quiz', kind] as const,
  rouletteOdds: ['roulette', 'odds'] as const,
  rouletteWins: ['roulette', 'wins'] as const,
  adPlacements: (channel: string) => ['ads', 'placements', channel] as const,
  adUsed: (channel: string) => ['ads', 'used', channel] as const,
  adAvailable: (channel: string, placement: string) => ['ads', 'available', channel, placement] as const,
  flags: (channel: string) => ['flags', channel] as const,
  redemptions: ['redemptions'] as const,
  inbox: ['inbox'] as const,
  notices: ['notices'] as const,
  earnedPoints: ['wallet', 'earned'] as const,
  waitlist: (feature: string) => ['waitlist', feature] as const,
  consents: ['consents'] as const,
};
