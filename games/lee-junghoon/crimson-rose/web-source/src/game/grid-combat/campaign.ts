import { rollCard } from './loot';
import type { CrewId } from '../breakout';
import { combinations, emptyGrid, recipeIds, recipes, SLOT_COUNT, type Boards, type Formation, type Grid, type RecipeId } from './board';
import { canEquip, cards, crewIds, isSkill, positions, rarities, skillIds, stages, type Position, type SkillId } from './catalog';
import type { Fight } from './combat';

export const saveKey = 'crimson-rose-crew.grid-combat.v03';
export const upgradeCost = 10;
export const maxCardLevel = 5;
export const fatigueCap = 100;
export const restCost = 6;
const fatiguePerBattle = 20;
const benchRecovery = 35;
export type Knowledge = 0 | 1 | 2 | 3;
type Counts = Partial<Record<SkillId, number>>;
export interface Campaign {
  version: 1; gold: number; cleared: number; attempts: number;
  unlocked: CrewId[]; formation: Formation; boards: Boards;
  copies: Counts; levels: Counts; journal: Partial<Record<RecipeId, Knowledge>>;
  goal: RecipeId | null; favorite: RecipeId[];
  xp: Partial<Record<CrewId, number>>; mastery: Partial<Record<RecipeId, number>>;
  presets: Partial<Record<CrewId, Grid>>;
  fatigue: Partial<Record<CrewId, number>>;
}

export function newCampaign(): Campaign {
  const boards: Boards = { captain: emptyGrid(), diva: emptyGrid(), wanderer: emptyGrid(), giant: emptyGrid() };
  boards.captain[0] = 'slash';
  boards.captain[3] = 'powder';
  return {
    version: 1, gold: 12, cleared: 0, attempts: 0, unlocked: ['captain'], formation: { captain: 'F2' },
    copies: { slash: 2, anchor: 1, powder: 1, ward: 1, remedy: 1, shot: 1, cannon: 1 },
    boards, levels: {}, journal: { rush: 1 }, goal: null, favorite: [], xp: {}, mastery: {}, presets: {}, fatigue: {},
  };
}

export function newDeveloperCampaign(): Campaign {
  const state = newCampaign();
  state.cleared = stages.length;
  state.unlocked = [...crewIds];
  state.copies = Object.fromEntries(skillIds.map(id => [id, 36]));
  for (const id of recipeIds) state.journal[id] = 3;
  state.gold = 180;
  return state;
}

export function restCrew(state: Campaign, id: CrewId): boolean {
  if (!state.unlocked.includes(id) || !state.fatigue[id] || state.gold < restCost) return false;
  state.gold -= restCost;
  state.fatigue[id] = 0;
  return true;
}

export function equipped(state: Campaign, id: SkillId, except?: CrewId): number {
  return crewIds.reduce((total, crew) => total + (crew === except ? 0 : state.boards[crew].filter(card => card === id).length), 0);
}
export const spare = (state: Campaign, id: SkillId) => (state.copies[id] ?? 0) - equipped(state, id);
export const crewLevel = (state: Campaign, id: CrewId) => 1 + Math.min(4, Math.floor((state.xp[id] ?? 0) / 30));
export const buyPrice = (id: SkillId) => [10, 18, 25, 40][rarities.indexOf(cards[id].rarity)];
export const sellPrice = (id: SkillId) => Math.floor(buyPrice(id) * .4);
export const availableStages = (state: Campaign) => Math.min(state.cleared + 1, stages.length);

export function putCrew(state: Campaign, id: CrewId, position: Position | null): boolean {
  if (!state.unlocked.includes(id)) return false;
  if (position === null) { delete state.formation[id]; return true; }
  if (!positions.includes(position)) return false;
  const occupant = crewIds.find(crew => state.formation[crew] === position);
  const old = state.formation[id];
  if (occupant && occupant !== id) {
    if (old) state.formation[occupant] = old;
    else delete state.formation[occupant];
  }
  state.formation[id] = position;
  return true;
}

export function previewGrid(state: Campaign, crew: CrewId, grid: Grid) {
  const needs: Counts = {};
  const missing: Counts = {};
  let permitted = state.unlocked.includes(crew) && grid.length === SLOT_COUNT;
  for (const id of grid) {
    if (!id) continue;
    permitted &&= canEquip(id, crew);
    needs[id] = (needs[id] ?? 0) + 1;
  }
  for (const id of skillIds) {
    const short = (needs[id] ?? 0) + equipped(state, id, crew) - (state.copies[id] ?? 0);
    if (short > 0) missing[id] = short;
  }
  return { permitted, missing, needs, allowed: permitted && !Object.keys(missing).length, active: combinations(grid) };
}

export function replaceGrid(state: Campaign, crew: CrewId, grid: Grid): boolean {
  if (!previewGrid(state, crew, grid).allowed) return false;
  state.boards[crew] = grid.slice();
  for (const { recipe } of combinations(grid)) state.journal[recipe] = 3;
  return true;
}

export function place(state: Campaign, crew: CrewId, slot: number, id: SkillId | null) {
  if (!Number.isInteger(slot) || slot < 0 || slot >= SLOT_COUNT) return false;
  const board = state.boards[crew].slice();
  board[slot] = id;
  return replaceGrid(state, crew, board);
}

export function exchange(state: Campaign, crew: CrewId, from: number, to: number) {
  if (![from, to].every(slot => Number.isInteger(slot) && slot >= 0 && slot < SLOT_COUNT)) return false;
  const board = state.boards[crew].slice();
  [board[from], board[to]] = [board[to], board[from]];
  return replaceGrid(state, crew, board);
}

export function quickGrid(state: Campaign, crew: CrewId, recipe: RecipeId, pattern: number): Grid | undefined {
  if (state.journal[recipe] !== 3) return;
  const found = recipes[recipe].patterns[pattern];
  if (!found) return;
  const board = state.boards[crew].slice();
  // Release reusable copies from other cells on this board only when necessary.
  for (const [i, cell] of found.cells.entries()) board[cell] = found.skillIds[i];
  for (const id of skillIds) {
    let short = (previewGrid(state, crew, board).missing[id] ?? 0);
    for (let cell = 8; short > 0 && cell >= 0; cell--) {
      if (!found.cells.some(required => required === cell) && board[cell] === id) { board[cell] = null; short--; }
    }
  }
  return board;
}

export function upgrade(state: Campaign, id: SkillId): boolean {
  const level = state.levels[id] ?? 1;
  if (spare(state, id) < upgradeCost || level >= maxCardLevel) return false;
  state.copies[id] = (state.copies[id] ?? 0) - upgradeCost;
  state.levels[id] = level + 1;
  return true;
}

export function sell(state: Campaign, id: SkillId): boolean {
  if (spare(state, id) < 1) return false;
  state.copies[id] = (state.copies[id] ?? 0) - 1;
  state.gold += sellPrice(id);
  return true;
}

export function buy(state: Campaign, id: SkillId): boolean {
  const cost = buyPrice(id);
  if (state.gold < cost) return false;
  state.gold -= cost;
  state.copies[id] = (state.copies[id] ?? 0) + 1;
  return true;
}

export function lootSeed(state: Campaign, stage: number): number {
  return Math.imul(state.attempts + 1, 93787) ^ Math.imul(stage + 11, 26431);
}

export function rollDrops(state: Campaign, stage: number, fight: Fight, keepDefeatDrops = false): SkillId[] {
  if (fight.outcome !== 'win') return keepDefeatDrops ? fight.drops.slice() : [];
  const count = stages[stage].id === 'jailer' ? 4 : 3;
  const cards = fight.drops.slice();
  while (cards.length < count) cards.push(rollCard(fight.lootSeed ?? lootSeed(state, stage), cards.length));
  return cards;
}

export function collect(state: Campaign, stage: number, fight: Fight, choice: SkillId | null, keepDefeatDrops = false): boolean {
  if (!fight.outcome || fight.settled || stage < 0 || stage >= availableStages(state)) return false;
  const contract = stages[stage];
  if (fight.stage.id !== contract.id) return false;
  if (fight.outcome === 'win' && (choice === null || !contract.rewards.includes(choice))) return false;
  if (fight.outcome === 'loss' && choice !== null) return false;
  const items = rollDrops(state, stage, fight, keepDefeatDrops);
  if (choice) items.push(choice);
  for (const id of items) state.copies[id] = (state.copies[id] ?? 0) + 1;
  state.attempts++;
  fight.settled = true;
  const deployed = new Set(fight.units.map(unit => unit.id));
  for (const id of state.unlocked) {
    const change = deployed.has(id) ? fatiguePerBattle : -benchRecovery;
    state.fatigue[id] = Math.min(fatigueCap, Math.max(0, (state.fatigue[id] ?? 0) + change));
  }
  if (fight.outcome !== 'win') return true;
  state.gold += 18 + stage * 6;
  state.cleared = Math.max(state.cleared, stage + 1);
  if (contract.recruit && !state.unlocked.includes(contract.recruit)) {
    const id = contract.recruit;
    state.unlocked.push(id);
    for (const card of ({ captain: [], diva: ['ward', 'remedy'], wanderer: ['water', 'lightning'], giant: ['anchor', 'cannon'] } satisfies Record<CrewId, SkillId[]>)[id]) {
      state.copies[card] = (state.copies[card] ?? 0) + 1;
    }
    const position = positions.find(pos => pos.startsWith('B') && !Object.values(state.formation).includes(pos))
      ?? positions.find(pos => !Object.values(state.formation).includes(pos));
    if (position) putCrew(state, id, position);
  }
  for (const unit of fight.units) {
    state.xp[unit.id] = (state.xp[unit.id] ?? 0) + 14;
    for (const id of recipeIds) state.mastery[id] = (state.mastery[id] ?? 0) + (unit.skills[id]?.uses ?? 0);
  }
  if (stage === 0 && !state.journal.diagonal) state.journal.diagonal = 1;
  if (stage >= 1) state.journal.bloom = Math.max(state.journal.bloom ?? 0, stages[stage].id === 'jailer' ? 2 : 1) as Knowledge;
  return true;
}

function record(value: unknown): Record<string, unknown> {
  return value && typeof value === 'object' && !Array.isArray(value) ? value as Record<string, unknown> : {};
}
const bounded = (value: unknown, max: number, fallback = 0) =>
  typeof value === 'number' && Number.isInteger(value) && value >= 0 ? Math.min(max, value) : fallback;
const gridFrom = (value: unknown) => Array.from({ length: 9 }, (_, slot) =>
  Array.isArray(value) && isSkill(value[slot]) ? value[slot] as SkillId : null);

export function readCampaign(raw: string | null): Campaign {
  try {
    const saved = record(JSON.parse(raw ?? 'null'));
    const state = newCampaign();
    if (saved.version !== 1) return state;
    state.gold = bounded(saved.gold, 999999, state.gold);
    state.cleared = bounded(saved.cleared, stages.length);
    state.attempts = bounded(saved.attempts, 999999);
    const unlocked = saved.unlocked;
    state.unlocked = crewIds.filter(id => id === 'captain' || Array.isArray(unlocked) && unlocked.includes(id));
    for (const id of skillIds) {
      state.copies[id] = bounded(record(saved.copies)[id], 99999);
      state.levels[id] = bounded(record(saved.levels)[id], maxCardLevel, 1) || 1;
    }
    for (const id of recipeIds) {
      state.journal[id] = bounded(record(saved.journal)[id], 3) as Knowledge;
      state.mastery[id] = bounded(record(saved.mastery)[id], 99999);
    }
    state.formation = {};
    state.boards.captain = emptyGrid();
    for (const id of state.unlocked) {
      const pos = record(saved.formation)[id];
      if (positions.includes(pos as Position) && !Object.values(state.formation).includes(pos as Position)) putCrew(state, id, pos as Position);
      state.xp[id] = bounded(record(saved.xp)[id], 99999);
      state.fatigue[id] = bounded(record(saved.fatigue)[id], fatigueCap);
      replaceGrid(state, id, gridFrom(record(saved.boards)[id]));
      if (Array.isArray(record(saved.presets)[id])) state.presets[id] = gridFrom(record(saved.presets)[id]);
    }
    if (recipeIds.includes(saved.goal as RecipeId)) state.goal = saved.goal as RecipeId;
    const favorite = saved.favorite;
    if (Array.isArray(favorite)) state.favorite = recipeIds.filter(id => favorite.includes(id));
    return state;
  } catch { return newCampaign(); }
}
