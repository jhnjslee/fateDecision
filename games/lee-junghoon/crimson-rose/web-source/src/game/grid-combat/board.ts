import type { CrewId } from '../breakout';
import { cards, type Rarity, type SkillId } from './catalog';

export const SLOT_COUNT = 9;
export type Grid = (SkillId | null)[];
export type Boards = Record<CrewId, Grid>;
export const emptyGrid = (): Grid => Array<null>(SLOT_COUNT).fill(null);
export type Formation = Partial<Record<CrewId, import('./catalog').Position>>;
export type TimingOptions = {
  cycle: 9 | 18 | 27;
  start: 0 | 2;
  stagger: boolean;
  diagonal: 'earliest' | 'main';
  comboMode: 'extra' | 'replace';
  bloomStart: 'cooldown' | 'ready';
};
export const timingDefaults: TimingOptions = {
  cycle: 18, start: 0, stagger: false, diagonal: 'earliest', comboMode: 'extra', bloomStart: 'cooldown',
};
export const slotTime = (timing: TimingOptions, crewIndex: number, slot: number) =>
  timing.start + (timing.stagger ? crewIndex * .5 : 0) + slot * timing.cycle / SLOT_COUNT;

interface Pattern { cells: readonly number[]; skillIds: readonly SkillId[] }
interface Recipe {
  name: string; rarity: Rarity; description: string; coefficient: number;
  mode: 'slot' | 'independent'; cooldown: number; max: number; priority: number; art: SkillId;
  patterns: readonly Pattern[];
}
const slashes = (cells: number[]): Pattern => ({ cells, skillIds: cells.map(() => 'slash') });
export const recipes = {
  rush: {
    name: '돌진베기', rarity: 'common', description: '전열 무리를 가르며 전진합니다.',
    coefficient: 1.5, mode: 'slot', cooldown: 0, max: 3, priority: 10, art: 'slash',
    patterns: [[0, 1, 2], [3, 4, 5], [6, 7, 8]].map(slashes),
  },
  diagonal: {
    name: '사선 베기', rarity: 'rare', description: '전열과 후열을 가르고 방어력을 무시합니다.',
    coefficient: 3.5, mode: 'slot', cooldown: 0, max: 1, priority: 30, art: 'shot',
    patterns: [[2, 4, 6], [0, 4, 8]].map(slashes),
  },
  bloom: {
    name: '피의꽃', rarity: 'legendary', description: '독립 쿨타임으로 전장 전체에 검격을 날립니다.',
    coefficient: 8, mode: 'independent', cooldown: 30, max: 1, priority: 40, art: 'cannon',
    patterns: [{ cells: [0, 1, 2, 3, 4, 5, 6, 7, 8], skillIds: ['slash', 'slash', 'slash', 'slash', 'anchor', 'slash', 'slash', 'slash', 'slash'] }],
  },
} as const satisfies Record<string, Recipe>;
export type RecipeId = keyof typeof recipes;
export const recipeIds = Object.keys(recipes) as RecipeId[];
export type Match = { recipe: RecipeId; cells: readonly number[]; slot: number; key: string };

export function combinations(board: readonly (SkillId | null)[], diagonal: TimingOptions['diagonal'] = 'earliest'): Match[] {
  return recipeIds.flatMap(recipe => {
    const data = recipes[recipe];
    let matches = data.patterns.filter(pattern => pattern.cells.every((cell, index) => board[cell] === pattern.skillIds[index]));
    if (recipe === 'diagonal' && diagonal === 'main') matches = matches.slice().reverse();
    return matches.slice(0, data.max).map(({ cells }) => ({ recipe, cells, slot: Math.max(...cells), key: recipe + '-' + cells[0] }));
  });
}

export const skillName = (id: SkillId, level = 1) => cards[id].name + (level > 1 ? ' Lv.' + level : '');
export const bloomPeriod = (mastery: number) => recipes.bloom.cooldown * (1 - Math.min(.2, Math.floor(mastery / 5) * .05));
