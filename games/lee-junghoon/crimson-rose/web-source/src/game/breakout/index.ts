import { previewBoard } from './board';
import { COLUMN_COUNT, CREW_HP_BONUS, ENCOUNTERS, STARTING_CARDS, STARTING_HP } from './catalog';
import { availableCards, isCardId, maximumHp, readCheckpoint } from './checkpoint';
import { advanceBattle, createBattle, crewPosition } from './combat';
import { freshStats, position, snapshotEnemy, type Battle } from './combat-state';
import { restHealFor, rewardsFor } from './rewards';
import type {
  BoardRow, BreakoutCheckpoint, BreakoutEvent, BreakoutRun, BreakoutSnapshot, CardId, RowSnapshot,
} from './types';

export { getSynergy, previewBoard } from './board';
export { CARDS, COLUMN_COUNT, CREW, ELEMENT_NAMES, ENCOUNTERS, MAX_CARD_COPIES, STARTING_CARDS } from './catalog';
export { CHAIN_DELAY_SECONDS, FINISHER_MULTIPLIER, STEP_SECONDS } from './combat-state';
export type * from './types';

function freshRow(crewId: BoardRow['crewId']): BoardRow {
  return { crewId, slots: Array<CardId | null>(COLUMN_COUNT).fill(null) };
}

function normalizeSeed(seed: number): number {
  return Number.isFinite(seed) ? seed >>> 0 : 0;
}

function runFrom(state: BreakoutCheckpoint): BreakoutRun {
  let battle: Battle | null = null;
  let previousPlanning: BreakoutCheckpoint | null = null;

  function canEdit(row: number, column: number): boolean {
    return state.phase === 'planning' && !previousPlanning
      && Number.isInteger(row) && row >= 0 && row < state.board.length
      && Number.isInteger(column) && column >= 0 && column < COLUMN_COUNT;
  }

  function snapshot(): BreakoutSnapshot {
    const encounter = ENCOUNTERS[state.wave - 1];
    const active = state.phase === 'planning' && previousPlanning !== null;
    const stats = battle?.stats ?? state.lastBattle?.stats ?? freshStats();
    const rows = state.board.map(({ crewId }, index): RowSnapshot => {
      const row = battle?.rows[index];
      return {
        crewId, position: position(row?.position ?? crewPosition(index, state.board.length)),
        column: row?.column ?? null, nextAt: row?.nextAt ?? 0, cooldown: row?.cooldown ?? 0,
        casts: row?.casts ?? 0, chains: row?.chains ?? 0, finishers: row?.finishers ?? 0, damage: row?.damage ?? 0,
      };
    });
    return {
      phase: active ? 'battle' : state.phase, seed: state.seed, wave: state.wave, encounter: { ...encounter },
      time: active ? battle!.time : state.phase === 'planning' ? 0 : state.lastBattle?.time ?? 0, timeLimit: encounter.timeLimit,
      team: battle ? { ...battle.team } : { hp: state.hp, maxHp: maximumHp(state.board.length), shield: state.shield },
      restHeal: restHealFor(state),
      enemies: battle?.enemies.filter((enemy) => enemy.hp > 0).map((enemy) => snapshotEnemy(enemy, battle!.time)) ?? [],
      board: state.board.map((row) => ({ crewId: row.crewId, slots: row.slots.slice() })),
      rows, crew: state.board.map(({ crewId }) => crewId),
      hand: availableCards(state.inventory, state.board)!, cardLevels: { ...state.cardLevels },
      rewards: rewardsFor(state), canStart: state.phase === 'planning' && !active && previewBoard(state.board).canStart,
      stats: { ...stats }, outcome: state.phase === 'planning' ? null : state.lastBattle?.outcome ?? null,
      lastBattle: state.lastBattle ? structuredClone(state.lastBattle) : null,
    };
  }

  return {
    snapshot,
    placeCard(cardId, row, column): boolean {
      if (!canEdit(row, column) || !isCardId(cardId)) return false;
      const slots = state.board[row].slots;
      if (slots[column] === cardId) return true;
      if (!availableCards(state.inventory, state.board)!.includes(cardId)) return false;
      slots[column] = cardId;
      return true;
    },
    moveCard(fromRow, fromColumn, toRow, toColumn): boolean {
      if (!canEdit(fromRow, fromColumn) || !canEdit(toRow, toColumn)) return false;
      const source = state.board[fromRow].slots;
      const target = state.board[toRow].slots;
      const card = source[fromColumn];
      if (!card) return false;
      source[fromColumn] = target[toColumn];
      target[toColumn] = card;
      return true;
    },
    removeCard(row, column): boolean {
      if (!canEdit(row, column) || !state.board[row].slots[column]) return false;
      state.board[row].slots[column] = null;
      return true;
    },
    startBattle(): boolean {
      if (state.phase !== 'planning' || previousPlanning || !previewBoard(state.board).canStart) return false;
      previousPlanning = structuredClone(state);
      const team = { hp: state.hp, maxHp: maximumHp(state.board.length), shield: state.shield };
      battle = createBattle(state.seed, state.wave, ENCOUNTERS[state.wave - 1], team, state.board, state.cardLevels);
      return true;
    },
    advance(seconds): BreakoutEvent[] {
      if (!battle || !previousPlanning) return [];
      const events = advanceBattle(battle, seconds);
      const result = battle.result;
      if (!result) return events;
      previousPlanning = null;
      state.hp = battle.team.hp;
      state.shield = battle.team.shield = 0;
      state.lastBattle = result;
      state.phase = result.outcome === 'defeat' ? 'defeat' : state.wave === ENCOUNTERS.length ? 'victory' : 'reward';
      return events;
    },
    chooseReward(id): boolean {
      const choice = rewardsFor(state).find((reward) => reward.id === id);
      if (!choice) return false;
      state.hp += restHealFor(state);
      if (choice.kind === 'recruit') {
        state.board.push(freshRow(choice.crewId));
        state.inventory.push(...choice.cards);
        state.hp += CREW_HP_BONUS;
      } else if (choice.kind === 'card') {
        state.inventory.push(choice.cardId);
      } else if (choice.kind === 'upgrade') {
        state.cardLevels[choice.cardId] = (state.cardLevels[choice.cardId] ?? 1) + 1;
      } else if (choice.kind === 'heal') {
        state.hp += choice.healed;
        state.shield = choice.shield;
      }
      state.wave++;
      state.phase = 'planning';
      battle = null;
      return true;
    },
    checkpoint(): BreakoutCheckpoint {
      return structuredClone(previousPlanning ?? state);
    },
  };
}

export function createBreakoutRun(seed: number): BreakoutRun {
  return runFrom({
    version: 1, seed: normalizeSeed(seed), phase: 'planning', wave: 1, hp: STARTING_HP, shield: 0,
    board: [freshRow('captain')], inventory: [...STARTING_CARDS], cardLevels: {}, lastBattle: null,
  });
}

export function restoreBreakoutRun(value: unknown): BreakoutRun | null {
  const checkpoint = readCheckpoint(value);
  return checkpoint ? runFrom(checkpoint) : null;
}
