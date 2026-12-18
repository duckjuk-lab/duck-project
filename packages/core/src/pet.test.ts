import { describe, expect, it } from 'vitest';
import { expectedDailyFood, foodPerStage, petGrowth } from './index';

describe('petGrowth', () => {
  it('막 데려온 펫은 1단계, 진행 0', () => {
    const g = petGrowth(0);
    expect(g).toMatchObject({ grown: false, stage: 1, stageName: '아기', stageProgress: 0, foodToNextStage: 400, foodToGrow: 2000 });
  });

  it('먹이 400개마다 한 단계씩 오른다', () => {
    expect(foodPerStage).toBe(400);
    expect(petGrowth(399).stage).toBe(1);
    expect(petGrowth(400).stage).toBe(2);
    expect(petGrowth(1999).stage).toBe(5);
  });

  it('단계 안 진행률과 남은 먹이', () => {
    const g = petGrowth(500);
    expect(g.stage).toBe(2);
    expect(g.stageProgress).toBeCloseTo(0.25);
    expect(g.foodToNextStage).toBe(300);
  });

  it('2,000개면 다 자란다', () => {
    expect(petGrowth(2000)).toMatchObject({ grown: true, stage: 5, stageName: '어른', stageProgress: 1, foodToNextStage: 0, foodToGrow: 0, daysToFullyGrown: 0 });
    expect(petGrowth(2500).grown).toBe(true);
  });

  it('하루 최대 먹이(110개) 기준으로 남은 날을 올림한다', () => {
    expect(expectedDailyFood).toBe(110);
    expect(petGrowth(0).daysToFullyGrown).toBe(Math.ceil(2000 / 110));
  });
});
