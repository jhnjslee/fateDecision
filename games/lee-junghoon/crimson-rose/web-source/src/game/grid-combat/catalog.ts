import type { Area, CardId, CrewId, EnemyKind } from '../breakout';

export const crewIds = ['captain', 'diva', 'wanderer', 'giant'] as const satisfies readonly CrewId[];
export const crewStats: Record<CrewId, { hp: number; armor: number; power: number; ranged: boolean }> = {
  captain: { hp: 150, armor: 6, power: 27, ranged: false },
  diva: { hp: 116, armor: 3, power: 21, ranged: true },
  wanderer: { hp: 123, armor: 4, power: 24, ranged: true },
  giant: { hp: 175, armor: 10, power: 26, ranged: false },
};

export const positionStats = {
  front: { hp: 1.2, armor: 1.35, damage: .9, heal: .9 },
  back: { hp: .86, armor: .7, damage: 1.14, heal: 1.18 },
} as const;
export const positions = ['B1', 'F1', 'B2', 'F2', 'B3', 'F3'] as const;
export type Position = typeof positions[number];
export const rank = (position: Position) => position.startsWith('F') ? 'front' : 'back';

export const rarities = ['common', 'rare', 'epic', 'legendary'] as const;
export type Rarity = typeof rarities[number];
export const rarityNames: Record<Rarity, string> = { common: '일반', rare: '희귀', epic: '영웅', legendary: '전설' };
export const rarityWeights = [65, 25, 8, 2] as const;
type Card = { name: string; description: string; rarity: Rarity; coefficient: number; owner?: CrewId };

export const cards = {
  slash: { name: '베기', description: '전열을 베어 출혈을 남깁니다. 충격 상태를 소비해 추가 피해.', rarity: 'common', coefficient: 1 },
  anchor: { name: '내려찍기', description: '충격을 부여하고 적의 준비 중인 공격을 끊습니다.', rarity: 'common', coefficient: .82 },
  shot: { name: '관통탄', description: '후열을 우선 공격하고 방어력의 대부분을 무시합니다.', rarity: 'rare', coefficient: 1.38 },
  ward: { name: '보호막', description: '공격 예고의 대상에게 우선 보호막을 씌웁니다.', rarity: 'common', coefficient: 1.7 },
  remedy: { name: '회복', description: '체력 비율이 가장 낮은 아군 하나를 회복합니다.', rarity: 'common', coefficient: 1.6 },
  powder: { name: '화약통', description: '주변 적에게 화염을 남깁니다.', rarity: 'common', coefficient: .83 },
  cannon: { name: '함포 사격', description: '화염 상태를 폭발시켜 주위에 추가 피해를 줍니다.', rarity: 'epic', coefficient: 1.28 },
  water: { name: '밀물', description: '주변 적을 밀어내 공격이 닿는 시점을 늦춥니다.', rarity: 'rare', coefficient: .96 },
  lightning: { name: '벼락', description: '갑옷을 뚫고 서로 떨어진 적을 공격합니다. 방랑자만 장착 가능.', rarity: 'legendary', coefficient: 1.7, owner: 'wanderer' },
} as const satisfies Partial<Record<CardId, Card>>;
export type SkillId = keyof typeof cards;
export const skillIds = Object.keys(cards) as SkillId[];
export const isSkill = (value: unknown): value is SkillId => typeof value === 'string' && Object.hasOwn(cards, value);
export function canEquip(id: SkillId, crew: CrewId) {
  const owner = (cards[id] as Card).owner;
  return !owner || owner === crew;
}

interface EnemyStats { hp: number; damage: number; armor: number }
export const enemies: Record<EnemyKind, EnemyStats & { name: string; interval: number }> = {
  guard: { name: '일반 선원', hp: 49, damage: 8, armor: 2, interval: 3.1 },
  prisoner: { name: '정예 선원', hp: 165, damage: 17, armor: 5, interval: 3.8 },
  shield: { name: '방패병', hp: 71, damage: 11, armor: 15, interval: 3.4 },
  archer: { name: '저격수', hp: 52, damage: 18, armor: 3, interval: 5.2 },
  charger: { name: '갑판 돌격병', hp: 98, damage: 34, armor: 6, interval: 6 },
  jailer: { name: '쇠사슬 간수장', hp: 1000, damage: 45, armor: 12, interval: 6.7 },
};

export type Group = readonly [kind: EnemyKind, count: number];
interface Wave { at: number; groups: readonly Group[]; rear?: EnemyKind }
export interface Stage {
  id: string; name: string; area: Area; duration: number;
  waves: readonly Wave[]; rewards: readonly [SkillId, SkillId, SkillId]; recruit?: CrewId;
  enemyStats?: Partial<Record<EnemyKind, EnemyStats>>;
  rankSpacing?: number;
}
export const entranceBeforeSwarm: Stage = {
  id: 'entrance', name: '감옥 입구', area: 'prison', duration: 65, rewards: ['slash', 'shot', 'remedy'], recruit: 'diva', waves: [
    { at: 0, groups: [['guard', 3]] }, { at: 9, groups: [['charger', 1]] },
    { at: 24, groups: [['guard', 2], ['archer', 1]] }, { at: 47, groups: [['prisoner', 1], ['guard', 2]] },
  ],
};
export const stages: readonly Stage[] = [
  {
    ...entranceBeforeSwarm, duration: 74, rankSpacing: .058,
    enemyStats: {
      guard: { hp: 12, damage: 4, armor: 1 },
      charger: { hp: 32, damage: 19, armor: 3 },
      archer: { hp: 17, damage: 9, armor: 1 },
      prisoner: { hp: 37, damage: 10, armor: 2 },
    },
    waves: [
      { at: 0, groups: [['guard', 8]] },
      { at: 10, groups: [['guard', 9], ['charger', 1]] },
      { at: 23, groups: [['guard', 10], ['archer', 1]] },
      { at: 37, groups: [['guard', 12], ['prisoner', 1]] },
    ],
  },
  { id: 'corridor', name: '수감자 통로', area: 'prison', duration: 70, rewards: ['slash', 'water', 'cannon'], waves: [
    { at: 0, groups: [['guard', 3], ['shield', 1]] }, { at: 14, groups: [['charger', 2]] },
    { at: 32, groups: [['archer', 2], ['shield', 1]] }, { at: 52, groups: [['prisoner', 1], ['guard', 3]] },
  ] },
  { id: 'courtyard', name: '안뜰', area: 'courtyard', duration: 74, rewards: ['slash', 'water', 'cannon'], recruit: 'wanderer', waves: [
    { at: 0, groups: [['shield', 1], ['guard', 4]] }, { at: 13, groups: [['charger', 2], ['archer', 1]] },
    { at: 31, groups: [['prisoner', 1], ['archer', 2]] }, { at: 51, groups: [['shield', 3], ['guard', 2]], rear: 'guard' },
  ] },
  { id: 'gate', name: '성문 경비대', area: 'gate', duration: 79, rewards: ['slash', 'anchor', 'cannon'], recruit: 'giant', waves: [
    { at: 0, groups: [['shield', 2], ['guard', 3]] }, { at: 18, groups: [['charger', 2], ['archer', 1]] },
    { at: 33, groups: [['archer', 3], ['guard', 2]] }, { at: 56, groups: [['prisoner', 1], ['shield', 2]] },
  ] },
  { id: 'jailer', name: '쇠사슬 간수장', area: 'gate', duration: 86, rewards: ['slash', 'anchor', 'lightning'], waves: [
    { at: 0, groups: [['shield', 2], ['guard', 3]] }, { at: 17, groups: [['charger', 1], ['archer', 2]] },
    { at: 36, groups: [['jailer', 1], ['guard', 2]] }, { at: 55, groups: [['shield', 1], ['archer', 1]] },
  ] },
];
