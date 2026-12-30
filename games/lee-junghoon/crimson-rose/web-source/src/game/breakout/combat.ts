import { previewBoard } from './board';
import {
  applyHit, distance, ENEMY_SPECS, freshStats, harmTeam, hasEffect, position,
  seededRandom, STEP_SECONDS, TEAM_POSITION, tickAilments, type Battle, type BattleRow, type Enemy,
} from './combat-state';
import { tickSkills } from './skills';
import type { BattleResult, BoardRow, BreakoutEvent, CardId, CrewId, EnemyKind, Encounter, Point, Team } from './types';

interface Pack {
  at: number;
  groups: readonly (readonly [EnemyKind, number])[];
}

const PACKS: readonly (readonly Pack[])[] = [
  [{ at: .4, groups: [['guard', 6], ['prisoner', 5], ['archer', 2]] },
    { at: 6.5, groups: [['guard', 2], ['prisoner', 2]] },
    { at: 11.8, groups: [['prisoner', 3], ['archer', 1]] },
    { at: 15.5, groups: [['guard', 2], ['prisoner', 2]] },
    { at: 19.1, groups: [['guard', 3], ['prisoner', 2], ['shield', 1]] }],
  [{ at: .4, groups: [['guard', 6], ['prisoner', 5], ['shield', 3], ['archer', 2]] },
    { at: 5.6, groups: [['guard', 2], ['shield', 1], ['archer', 2]] },
    { at: 9.8, groups: [['prisoner', 4], ['shield', 1]] },
    { at: 13.9, groups: [['guard', 2], ['shield', 2], ['archer', 1]] },
    { at: 18.0, groups: [['prisoner', 3], ['shield', 2]] },
    { at: 23.8, groups: [['prisoner', 3], ['shield', 2], ['archer', 2]] }],
  [{ at: .4, groups: [['guard', 6], ['prisoner', 3], ['shield', 3], ['archer', 3], ['charger', 3]] },
    { at: 4.9, groups: [['guard', 2], ['archer', 2], ['charger', 2]] },
    { at: 8.9, groups: [['guard', 3], ['shield', 2], ['charger', 1]] },
    { at: 12.6, groups: [['prisoner', 2], ['archer', 2], ['charger', 2]] },
    { at: 17.1, groups: [['shield', 3], ['archer', 2], ['charger', 1]] },
    { at: 23.9, groups: [['guard', 4], ['archer', 3], ['charger', 3]] }],
  [{ at: .4, groups: [['guard', 4], ['prisoner', 2], ['shield', 6], ['archer', 5], ['charger', 4]] },
    { at: 4.5, groups: [['guard', 3], ['archer', 2], ['charger', 2]] },
    { at: 8.0, groups: [['prisoner', 2], ['shield', 3], ['charger', 2]] },
    { at: 11.8, groups: [['guard', 2], ['shield', 2], ['archer', 3]] },
    { at: 15.7, groups: [['prisoner', 3], ['shield', 3], ['charger', 1]] },
    { at: 20.5, groups: [['guard', 4], ['archer', 2], ['charger', 1]] },
    { at: 24.6, groups: [['guard', 4], ['shield', 5], ['archer', 2], ['charger', 3]] }],
  [{ at: .4, groups: [['jailer', 1], ['guard', 5], ['prisoner', 1], ['shield', 5], ['archer', 4], ['charger', 4]] },
    { at: 6.0, groups: [['guard', 3], ['shield', 2], ['charger', 2]] },
    { at: 10.5, groups: [['shield', 3], ['archer', 2], ['charger', 2]] },
    { at: 14.9, groups: [['guard', 2], ['prisoner', 2], ['archer', 2], ['charger', 1]] },
    { at: 20.5, groups: [['guard', 2], ['prisoner', 3], ['shield', 1], ['charger', 1]] },
    { at: 25.1, groups: [['prisoner', 3], ['guard', 4], ['shield', 3], ['archer', 3], ['charger', 3]] }],
];

export function reinforcements(wave: number) {
  return PACKS[wave - 1].map(pack => ({ at: pack.at, groups: pack.groups.map(([kind, count]) => ({ kind, count })) }));
}

interface BasicAttack {
  style: 'strike' | 'projectile';
  power: number;
  reach: number;
  period: number;
}

const BASIC: Readonly<Record<CrewId, BasicAttack>> = {
  captain: { style: 'strike', power: 11, reach: .25, period: 1.05 },
  wanderer: { style: 'projectile', power: 9, reach: .56, period: 1.38 },
  diva: { style: 'projectile', power: 8, reach: .66, period: 1.46 },
  giant: { style: 'strike', power: 15, reach: .28, period: 1.28 },
};

export function crewPosition(row: number, count: number): Point {
  return { x: TEAM_POSITION.x + (row % 2) * .025, y: TEAM_POSITION.y + (row - (count - 1) / 2) * .21 };
}

export function createBattle(
  seed: number, wave: number, encounter: Encounter, team: Team,
  board: BoardRow[], levels: Partial<Record<CardId, number>>,
): Battle {
  const preview = previewBoard(board);
  const resonance = board.map(({ slots }) => slots.map(() => 0));
  for (const match of preview.resonances) {
    for (const row of match.rows) resonance[row][match.column] = match.bonus;
  }
  const rows = board.map((layout, row): BattleRow => ({
    layout, crewId: layout.crewId, position: crewPosition(row, board.length), column: null,
    cooldown: 0, firstAt: .70 + row * .20, nextAt: .70 + row * .20, basicAt: .45 + row * .22,
    casts: 0, chains: 0, finishers: 0, damage: 0, chainColumns: preview.rows[row].chain, pending: null,
  }));
  return {
    tick: 0, time: 0, carry: 0, wave, encounter, team: { ...team }, enemies: [], rows,
    levels, resonance, stats: freshStats(), events: [], result: null, spawn: 0, patrols: 0, quietSince: null,
    seed: seed ^ Math.imul(wave, 0x9e3779b1),
  };
}

function addPack(battle: Battle, pack: Pack, arrival: 'opening' | 'patrol' | 'reinforcement', roll: () => number): void {
  const kinds = pack.groups.flatMap(([kind, count]) => Array<EnemyKind>(count).fill(kind));
  for (let index = kinds.length - 1; index > 0; index--) {
    const swap = Math.floor(roll() * (index + 1));
    [kinds[index], kinds[swap]] = [kinds[swap], kinds[index]];
  }
  const ids: number[] = [];
  for (const [index, kind] of kinds.entries()) {
    const spec = ENEMY_SPECS[kind];
    const maxHp = kind === 'jailer' ? spec.hp : Math.round(spec.hp * (1 + (battle.wave - 1) * .34) * (.92 + roll() * .16));
    const lanes = 5;
    const archerOffset = kind === 'archer' ? .042 : 0;
    const origin = battle.spawn === 0 ? .70 : .61;
    const x = kind === 'jailer' ? .88 : Math.min(.98, origin + Math.floor(index / lanes) * .062 + roll() * .09 + archerOffset);
    const y = kind === 'jailer' ? .50 : .15 + (index % lanes) * .175 + roll() * .065;
    const id = ++battle.stats.spawned;
    battle.enemies.push({
      id, kind, maxHp, hp: maxHp, x, y, action: 'advance', actionUntil: 0,
      effects: {}, attackAt: 0, readyAt: 0, exposedUntil: 0, bossSkillAt: kind === 'jailer' ? 5.1 : 0,
      telegraph: null, breakSource: null,
    });
    ids.push(id);
  }
  battle.events.push({ type: 'reinforcements', time: battle.time, enemyIds: ids, wave: battle.wave, arrival });
}

function tickPacks(battle: Battle): void {
  const packs = PACKS[battle.wave - 1];
  const pack = packs[battle.spawn];
  if (!pack) return;
  const isLastPack = battle.spawn === packs.length - 1;
  const boss = battle.enemies.find((enemy) => enemy.kind === 'jailer');
  const earlyReinforcement = isLastPack && battle.wave === 5 && battle.time >= 23.2 && boss && boss.hp / boss.maxHp < .46;
  if (battle.time + 1e-8 >= pack.at || earlyReinforcement) {
    const arrival = battle.spawn === 0 ? 'opening' : isLastPack ? 'reinforcement' : 'patrol';
    addPack(battle, pack, arrival, seededRandom(battle.seed ^ Math.imul(battle.spawn, 0x85ebca77)));
    battle.quietSince = null;
    battle.spawn++;
    return;
  }

  if (battle.spawn === 0 || battle.enemies.some((enemy) => enemy.hp > 0)) {
    battle.quietSince = null;
  } else if (battle.quietSince === null) {
    battle.quietSince = battle.time;
  } else if (battle.time - battle.quietSince >= .85 && pack.at - battle.time > .25) {
    const groups = battle.wave >= 3 ? [['shield', 1], ['guard', 2]] as const : [['guard', 2], ['prisoner', 1]] as const;
    addPack(battle, { at: battle.time, groups }, 'patrol', seededRandom(battle.seed ^ Math.imul(++battle.patrols, 0xc2b2ae3d)));
    battle.quietSince = null;
  }
}

function nearestAlly(battle: Battle, enemy: Enemy): BattleRow {
  return battle.rows.reduce((closest, row) => distance(enemy, row.position) < distance(enemy, closest.position) ? row : closest);
}

function tickBoss(battle: Battle, enemy: Enemy, target: Point): boolean {
  const time = battle.time;
  if (time < enemy.exposedUntil) return true;
  if (enemy.telegraph) {
    if (time + 1e-8 < enemy.telegraph.endsAt) return true;
    enemy.telegraph = null;
    enemy.action = 'attack';
    enemy.actionUntil = time + .50;
    enemy.attackAt = time + 1.0;
    enemy.bossSkillAt = time + (enemy.hp / enemy.maxHp <= .5 ? 5.0 : 5.9);
    harmTeam(battle, enemy, target, enemy.hp / enemy.maxHp <= .5 ? 39 : 32);
    return true;
  }
  if (time < enemy.bossSkillAt) return false;
  const endsAt = time + (enemy.hp / enemy.maxHp <= .5 ? 2.15 : 2.65);
  const maximum = enemy.hp / enemy.maxHp <= .5 ? 52 : 45;
  enemy.breakSource = null;
  enemy.telegraph = { endsAt, maximum, remaining: maximum };
  enemy.action = 'telegraph';
  enemy.actionUntil = endsAt;
  battle.events.push({
    type: 'telegraph', time, enemyId: enemy.id, from: position(enemy), to: position(target), endsAt, maximum,
  });
  return true;
}

function advanceEnemy(battle: Battle, enemy: Enemy): void {
  if (enemy.hp <= 0) return;
  const time = battle.time;
  const target = nearestAlly(battle, enemy).position;
  if (enemy.kind === 'jailer' && tickBoss(battle, enemy, target)) return;
  if (enemy.kind !== 'jailer' && hasEffect(enemy, 'stun', time)) {
    enemy.action = 'stagger';
    enemy.actionUntil = enemy.effects.stun!.endsAt;
    enemy.readyAt = 0;
    return;
  }
  if (enemy.action === 'attack' && time < enemy.actionUntil) return;
  const spec = ENEMY_SPECS[enemy.kind];
  const slow = hasEffect(enemy, 'slow', time) ? .47 : 1;
  const gateDefense = battle.wave >= 4 && (enemy.kind === 'archer' || enemy.kind === 'charger');
  const reach = spec.reach + (gateDefense ? .045 : 0);
  if (enemy.action === 'charge' && enemy.readyAt) {
    enemy.x = Math.max(target.x + .02, enemy.x - .34 * STEP_SECONDS);
  } else if (enemy.x > reach) {
    enemy.readyAt = 0;
    enemy.action = 'advance';
    enemy.actionUntil = 0;
    const speed = spec.speed * slow;
    enemy.x = Math.max(reach, enemy.x - speed * STEP_SECONDS);
    const shift = Math.min(Math.abs(target.y - enemy.y), speed * .25 * STEP_SECONDS);
    enemy.y += Math.sign(target.y - enemy.y) * shift;
    return;
  }
  if (enemy.readyAt) {
    if (time + 1e-8 < enemy.readyAt) return;
    enemy.readyAt = 0;
    enemy.attackAt = time + spec.attackSeconds * (gateDefense ? .88 : 1);
    enemy.action = 'attack';
    enemy.actionUntil = time + .26;
    const power = Math.round(spec.damage * (1 + (battle.wave - 1) * .09 + (gateDefense ? .24 : 0)));
    harmTeam(battle, enemy, target, power);
    return;
  }
  if (time < enemy.actionUntil) return;
  if (time + 1e-8 < enemy.attackAt) {
    enemy.action = 'ready';
    enemy.actionUntil = 0;
    return;
  }
  enemy.action = enemy.kind === 'charger' ? 'charge' : 'ready';
  enemy.readyAt = time + (enemy.kind === 'charger' ? .59 : enemy.kind === 'archer' ? .37 : .36);
  enemy.actionUntil = enemy.readyAt;
}

function basicAttack(battle: Battle, rowIndex: number): void {
  const row = battle.rows[rowIndex];
  if (battle.time + 1e-8 < row.basicAt) return;
  const { style, power, reach, period } = BASIC[row.crewId];
  const targets = battle.enemies.filter((enemy) => enemy.hp > 0 && distance(enemy, row.position) <= reach);
  targets.sort((left, right) => distance(left, row.position) - distance(right, row.position));
  const target = targets[0];
  if (!target) return;
  row.basicAt = battle.time + period;
  const to = position(target);
  const hits = [applyHit(battle, target, rowIndex, power, style === 'projectile' ? .23 : .15, 1)];
  battle.events.push({ type: 'basic', time: battle.time, style, crewId: row.crewId, row: rowIndex, from: position(row.position), to, hits });
}

function finishBattle(battle: Battle, reason: BattleResult['reason']): void {
  battle.result = {
    time: battle.time,
    outcome: reason === 'cleared' ? 'victory' : 'defeat',
    reason,
    stats: { ...battle.stats },
  };
  battle.events.push({ type: 'outcome', time: battle.time, result: battle.result });
}

function stepBattle(battle: Battle): void {
  battle.time = ++battle.tick * STEP_SECONDS;
  tickPacks(battle);
  tickAilments(battle);
  for (const [index] of battle.rows.entries()) {
    tickSkills(battle, index);
    basicAttack(battle, index);
  }
  for (const enemy of battle.enemies) {
    advanceEnemy(battle, enemy);
    if (battle.team.hp <= 0) {
      finishBattle(battle, 'health');
      return;
    }
  }
  const cleared = battle.spawn === PACKS[battle.wave - 1].length && !battle.enemies.some((enemy) => enemy.hp > 0);
  if (cleared && (!battle.rows.some((row) => row.pending) || battle.time >= battle.encounter.timeLimit)) {
    finishBattle(battle, 'cleared');
  } else if (battle.time >= battle.encounter.timeLimit) {
    finishBattle(battle, 'timeout');
  }
}

export function advanceBattle(battle: Battle, seconds: number): BreakoutEvent[] {
  if (!Number.isFinite(seconds) || seconds <= 0 || battle.result) return [];
  battle.carry += seconds;
  while (!battle.result && battle.carry + 1e-9 >= STEP_SECONDS) {
    battle.carry -= STEP_SECONDS;
    stepBattle(battle);
  }
  return structuredClone(battle.events.splice(0));
}
