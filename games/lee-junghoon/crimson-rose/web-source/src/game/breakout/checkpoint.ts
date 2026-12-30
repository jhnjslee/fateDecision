import { CARDS, COLUMN_COUNT, CREW, CREW_HP_BONUS, ENCOUNTERS, MAX_CARD_COPIES, MAX_CARD_LEVEL, STARTING_HP } from './catalog';
import { freshStats, shieldCapacity } from './combat-state';
import type { BattleResult, BoardRow, BreakoutCheckpoint, CardId, CrewId } from './types';

const ROWS_BY_WAVE = [1, 2, 2, 3, 3];

export function maximumHp(rows: number): number {
  return STARTING_HP + (rows - 1) * CREW_HP_BONUS;
}

export function isCardId(value: unknown): value is CardId {
  return typeof value === 'string' && Object.hasOwn(CARDS, value);
}

function isObject(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function isCrewId(value: unknown): value is CrewId {
  return typeof value === 'string' && Object.hasOwn(CREW, value);
}

function validResult(value: unknown, wave: number): value is BattleResult {
  if (!isObject(value)) return false;
  if (value.outcome !== 'victory' && value.outcome !== 'defeat') return false;
  if (value.reason !== 'cleared' && value.reason !== 'health' && value.reason !== 'timeout') return false;
  if ((value.reason === 'cleared') !== (value.outcome === 'victory')) return false;
  const time = value.time;
  if (typeof time !== 'number' || !Number.isFinite(time) || time < 0 || time > ENCOUNTERS[wave - 1].timeLimit + 1e-8) return false;
  const stats = value.stats;
  return isObject(stats) && Object.keys(freshStats()).every((key) => (
    typeof stats[key] === 'number' && Number.isSafeInteger(stats[key]) && stats[key] >= 0
  ));
}

function readBoard(value: unknown, wave: number): BoardRow[] | null {
  if (!Array.isArray(value) || value.length !== ROWS_BY_WAVE[wave - 1]) return null;
  const board: BoardRow[] = [];
  for (const [index, row] of value.entries()) {
    if (!isObject(row)) return null;
    const { crewId, slots } = row;
    if (!isCrewId(crewId) || (crewId === 'captain') !== (index === 0) || board.some((other) => other.crewId === crewId)) return null;
    if (!Array.isArray(slots) || slots.length !== COLUMN_COUNT || !Array.from(slots).every((id) => id === null || isCardId(id))) return null;
    board.push({ crewId, slots: slots.slice() });
  }
  return board;
}

export function availableCards(inventory: readonly CardId[], board: readonly BoardRow[]): CardId[] | null {
  const remainder = inventory.slice();
  for (const { slots } of board) {
    for (const card of slots) {
      if (!card) continue;
      const index = remainder.indexOf(card);
      if (index < 0) return null;
      remainder.splice(index, 1);
    }
  }
  return remainder;
}

export function readCheckpoint(input: unknown): BreakoutCheckpoint | null {
  if (!isObject(input) || input.version !== 1) return null;
  const { wave, seed, phase, hp, inventory, cardLevels, lastBattle } = input;
  if (typeof wave !== 'number' || !Number.isInteger(wave) || wave < 1 || wave > ENCOUNTERS.length) return null;
  if (typeof seed !== 'number' || !Number.isInteger(seed) || seed < 0 || seed > 0xffffffff) return null;
  if (phase !== 'planning' && phase !== 'reward' && phase !== 'victory' && phase !== 'defeat') return null;
  if ((phase === 'victory' && wave !== ENCOUNTERS.length) || (phase === 'reward' && wave === ENCOUNTERS.length)) return null;

  const board = readBoard(input.board, wave);
  if (!board || typeof hp !== 'number' || !Number.isSafeInteger(hp) || hp < 0 || hp > maximumHp(board.length)) return null;
  if (hp === 0 && phase !== 'defeat') return null;
  const shield = Object.hasOwn(input, 'shield') ? input.shield : 0;
  if (typeof shield !== 'number' || !Number.isSafeInteger(shield) || shield < 0 || shield > shieldCapacity(maximumHp(board.length))) return null;
  if (shield > 0 && (phase !== 'planning' || (wave !== 3 && wave !== 5))) return null;
  const ownedCards = board.flatMap(({ crewId }) => CREW[crewId].cards);
  if (!Array.isArray(inventory) || inventory.length > ownedCards.length * MAX_CARD_COPIES
    || !Array.from(inventory).every(isCardId) || !availableCards(inventory, board)) return null;
  const uniqueCards = new Set(inventory);
  if (uniqueCards.size !== ownedCards.length || ownedCards.some((card) => !uniqueCards.has(card))) return null;
  if (ownedCards.some((card) => inventory.filter((value) => value === card).length > MAX_CARD_COPIES)) return null;
  if (!isObject(cardLevels)) return null;
  const retainedLevels: Partial<Record<CardId, number>> = {};
  for (const [card, level] of Object.entries(cardLevels)) {
    if (!isCardId(card) || !inventory.includes(card) || typeof level !== 'number' || !Number.isInteger(level) || level < 1 || level > MAX_CARD_LEVEL) return null;
    retainedLevels[card] = level;
  }

  let retainedResult: BattleResult | null = null;
  const resultWave = phase === 'planning' ? wave - 1 : wave;
  if (resultWave === 0) {
    if (lastBattle !== null) return null;
  } else {
    if (!validResult(lastBattle, resultWave) || (lastBattle.outcome === 'defeat') !== (phase === 'defeat')) return null;
    if ((hp === 0) !== (lastBattle.reason === 'health')) return null;
    const stats = freshStats();
    for (const key of Object.keys(stats) as (keyof typeof stats)[]) stats[key] = lastBattle.stats[key];
    retainedResult = { outcome: lastBattle.outcome, reason: lastBattle.reason, time: lastBattle.time, stats };
  }
  return { version: 1, phase, wave, seed, hp, shield, board, inventory: [...inventory], cardLevels: retainedLevels, lastBattle: retainedResult };
}
