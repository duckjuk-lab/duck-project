/**
 * 함께 키우는 펫 3종 (확정안 #3). Flutter: features/pet/application/pet.dart (PetSpecies)
 * 이름은 사용자가 짓지 않는 고정 이름이다. 조사는 josa() 로 붙인다 (콩떡이, 인절미가).
 */
export type PetSpecies = 'dog' | 'cat' | 'duck';

export interface PetSpeciesInfo {
  id: PetSpecies;
  label: string;
  petName: string;
  /** 일상 대사 끝에 붙는 울음소리 */
  cry: string;
  /** ui 의 이모지 이름 */
  face: string;
  body: string;
}

export const petSpecies: readonly PetSpeciesInfo[] = [
  { id: 'dog', label: '강아지', petName: '콩떡', cry: '멍!', face: 'dog-face', body: 'dog' },
  { id: 'cat', label: '고양이', petName: '인절미', cry: '냥', face: 'cat-face', body: 'cat-face' },
  { id: 'duck', label: '오리', petName: '두부', cry: '꽥!', face: 'duck', body: 'duck' },
];

export function speciesInfo(id: PetSpecies): PetSpeciesInfo {
  return petSpecies.find((s) => s.id === id) ?? petSpecies[0]!;
}

/** 배부름 상태. 오래 안 와도 아프거나 떠나지 않는다: 벌 대신 "기다렸어요" (기획서 P0-11) */
export type Hunger = 'full' | 'peckish' | 'hungry' | 'waiting';

export const hungerLabels: Record<Hunger, string> = {
  full: '배불러요',
  peckish: '출출해요',
  hungry: '배고파요…',
  waiting: '기다렸어요',
};

const hour = 60 * 60 * 1000;

/** 마지막으로 먹은 뒤 0~4시간 / 4~8시간 / 8~48시간 / 48시간 넘음. 한 번도 안 먹었으면 배고파요 */
export function hungerAt(lastFedAt: Date | null, now: Date): Hunger {
  if (!lastFedAt) return 'hungry';
  const elapsed = now.getTime() - lastFedAt.getTime();
  if (elapsed < 4 * hour) return 'full';
  if (elapsed < 8 * hour) return 'peckish';
  if (elapsed < 48 * hour) return 'hungry';
  return 'waiting';
}
