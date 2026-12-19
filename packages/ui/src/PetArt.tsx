import { Text } from 'react-native';
import type { PetSpecies } from '@dukbune/core';

/** face: 얼굴만 (말풍선 옆, 고르기), body: 전신 (홈, 펫 방) */
export type PetArtVariant = 'face' | 'body';

/**
 * 임시 그림: 기기 이모지. 펫은 3D 그림 18장(docs/product-plan.md, assets/pets)으로 확정돼 있어 SVG 로 다시 그리지 않는다.
 * 그림이 나오면 이 파일 안만 바꾼다 (단계별 그림이 필요하면 stage 를 더한다).
 */
const placeholder: Record<PetSpecies, Record<PetArtVariant, string>> = {
  dog: { face: '🐶', body: '🐕' },
  cat: { face: '🐱', body: '🐱' },
  duck: { face: '🦆', body: '🦆' },
};

/** 글자 이모지는 그림보다 조금 작게 보여서 줄 높이를 크기에 맞춘다 */
const glyphScale = 0.82;

/** 함께 키우는 펫 그림. label 이 없으면 꾸밈으로 보고 읽지 않는다 */
export function PetArt({ species, variant = 'body', size, label }: { species: PetSpecies; variant?: PetArtVariant; size: number; label?: string }) {
  return (
    <Text
      accessible={!!label}
      accessibilityRole={label ? 'image' : undefined}
      accessibilityLabel={label}
      importantForAccessibility={label ? 'yes' : 'no-hide-descendants'}
      allowFontScaling={false}
      style={{ fontSize: Math.round(size * glyphScale), lineHeight: size, width: size, height: size, textAlign: 'center' }}
    >
      {placeholder[species][variant]}
    </Text>
  );
}
