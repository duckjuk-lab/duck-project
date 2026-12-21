import type { PetSpecies } from '@dukbune/core';
import { Emoji, type EmojiName } from './Emoji';

/** face: 얼굴만 (말풍선 옆, 고르기), body: 전신 (펫 방, 보상) */
export type PetArtVariant = 'face' | 'body';

/**
 * 임시 그림. 펫은 3D 그림 18장(docs/product-plan.md, assets/pets)으로 확정돼 있다.
 * 그림이 나오면 이 파일 안만 바꾼다 (단계별 그림이 필요하면 stage 를 더한다).
 */
const placeholder: Record<PetSpecies, Record<PetArtVariant, EmojiName>> = {
  dog: { face: 'dog-face', body: 'dog' },
  cat: { face: 'cat-face', body: 'cat-face' },
  duck: { face: 'duck', body: 'duck' },
};

/** 함께 키우는 펫 그림. label 이 없으면 꾸밈으로 보고 읽지 않는다 */
export function PetArt({ species, variant = 'body', size, label }: { species: PetSpecies; variant?: PetArtVariant; size: number; label?: string }) {
  return <Emoji name={placeholder[species][variant]} size={size} label={label} />;
}
