/**
 * 펫 성장 규칙. Flutter: app/lib/features/pet/application/pet.dart (PetState)
 */
import { expectedDailyFood, petGrowFood, petStages } from './rewards';

/** 성장 5단계 (이름은 임시) */
export const petStageNames = ['아기', '꼬마', '어린이', '청소년', '어른'] as const;

/** 한 단계에 필요한 먹이 (400개) */
export const foodPerStage = Math.floor(petGrowFood / petStages);

export interface PetGrowth {
  /** 다 자랐는지 (먹이 2,000개) */
  grown: boolean;
  /** 1~5 */
  stage: number;
  stageName: string;
  /** 지금 단계 안에서 얼마나 자랐는지 (0~1) */
  stageProgress: number;
  /** 다음 단계까지 남은 먹이 (마지막 단계면 다 자랄 때까지) */
  foodToNextStage: number;
  /** 다 자랄 때까지 남은 먹이 */
  foodToGrow: number;
  /** 매일 최대로 모으면 다 자랄 때까지 남은 날 */
  daysToFullyGrown: number;
}

export function petGrowth(totalFed: number): PetGrowth {
  const fed = Math.max(0, Math.floor(totalFed));
  const grown = fed >= petGrowFood;
  const stage = grown ? petStages : Math.floor(fed / foodPerStage) + 1;
  const foodToGrow = Math.max(0, petGrowFood - fed);
  return {
    grown,
    stage,
    stageName: petStageNames[stage - 1] ?? petStageNames[0],
    stageProgress: grown ? 1 : (fed % foodPerStage) / foodPerStage,
    foodToNextStage: grown ? 0 : Math.min(stage * foodPerStage, petGrowFood) - fed,
    foodToGrow,
    daysToFullyGrown: Math.ceil(foodToGrow / expectedDailyFood),
  };
}
