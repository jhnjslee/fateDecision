export const fatigueCap = 100;

const conditions = {
  low: { band: 'low', label: '피로 낮음', power: 1, armor: 1 },
  medium: { band: 'medium', label: '피로 보통', power: .95, armor: .95 },
  high: { band: 'high', label: '피로 높음', power: .88, armor: .90 },
} as const;

export function fatigueCondition(fatigue: number) {
  return fatigue >= 70 ? conditions.high : fatigue >= 30 ? conditions.medium : conditions.low;
}

export function fatigueHpFactor(fatigue: number) {
  const bounded = Math.min(fatigueCap, Math.max(0, fatigue));
  return 1 - bounded / fatigueCap * .2;
}
