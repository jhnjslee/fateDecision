import type {
  Ailment, BattleResult, BoardRow, BreakoutEvent, CardId, CardPosition, CombatStats, EnemyKind,
  EnemySnapshot, Encounter, Hit, Point, RowSnapshot, Team,
} from './types';

export const STEP_SECONDS = .05;
export const CHAIN_DELAY_SECONDS = .35;
export const FINISHER_MULTIPLIER = 1.52;
export const TEAM_POSITION: Point = { x: .20, y: .50 };

export interface EnemySpec {
  hp: number;
  armor: number;
  speed: number;
  damage: number;
  reach: number;
  attackSeconds: number;
}

export const ENEMY_SPECS: Readonly<Record<EnemyKind, EnemySpec>> = {
  guard: { hp: 35, armor: 0, speed: .077, damage: 4, reach: .25, attackSeconds: 1.5 },
  prisoner: { hp: 29, armor: 0, speed: .088, damage: 4, reach: .25, attackSeconds: 1.35 },
  archer: { hp: 32, armor: 0, speed: .078, damage: 6, reach: .62, attackSeconds: 1.90 },
  shield: { hp: 59, armor: .36, speed: .064, damage: 5, reach: .25, attackSeconds: 1.65 },
  charger: { hp: 48, armor: .10, speed: .116, damage: 10, reach: .41, attackSeconds: 1.95 },
  jailer: { hp: 2900, armor: .66, speed: .066, damage: 15, reach: .32, attackSeconds: 2.2 },
};

interface Effect {
  endsAt: number;
  nextAt: number;
  damage: number;
  row: number;
}

export interface Enemy extends Omit<EnemySnapshot, 'statuses' | 'armor'> {
  effects: Partial<Record<Ailment, Effect>>;
  attackAt: number;
  readyAt: number;
  exposedUntil: number;
  bossSkillAt: number;
  breakSource: CardPosition | null;
}

export interface PendingCast {
  stage: 'relay' | 'impact';
  cardId: CardId;
  column: number;
  chain: number;
  at: number;
  from: Point;
  anchor: Point | null;
  target: number | null;
}

export interface BattleRow extends RowSnapshot {
  layout: BoardRow;
  chainColumns: number[];
  firstAt: number;
  basicAt: number;
  pending: PendingCast | null;
}

export interface Battle {
  tick: number;
  time: number;
  carry: number;
  wave: number;
  encounter: Encounter;
  team: Team;
  enemies: Enemy[];
  rows: BattleRow[];
  levels: Partial<Record<CardId, number>>;
  resonance: number[][];
  stats: CombatStats;
  events: BreakoutEvent[];
  result: BattleResult | null;
  spawn: number;
  patrols: number;
  quietSince: number | null;
  seed: number;
}

export function freshStats(): CombatStats {
  return {
    spawned: 0, defeated: 0, damage: 0, damageTaken: 0, absorbed: 0, healed: 0,
    chains: 0, finishers: 0, synergies: 0, breaks: 0,
  };
}

export function shieldCapacity(maxHp: number): number {
  return Math.round(maxHp * .25);
}

export function seededRandom(seed: number): () => number {
  let state = seed >>> 0;
  return () => {
    state = (Math.imul(state, 1664525) + 1013904223) >>> 0;
    return state / 0x100000000;
  };
}

export function position(point: Point): Point {
  return { x: point.x, y: point.y };
}

export function distance(first: Point, second: Point): number {
  return Math.hypot(first.x - second.x, (first.y - second.y) * .72);
}

export function hasEffect(enemy: Enemy, effect: Ailment, time: number): boolean {
  return (enemy.effects[effect]?.endsAt ?? 0) > time;
}

export function armorAt(enemy: Enemy, time: number): number {
  const armor = time < enemy.exposedUntil ? .04 : ENEMY_SPECS[enemy.kind].armor;
  return hasEffect(enemy, 'sunder', time) ? armor * (enemy.kind === 'jailer' ? .69 : .35) : armor;
}

export function snapshotEnemy(enemy: Enemy, time: number): EnemySnapshot {
  const statuses: EnemySnapshot['statuses'] = {};
  for (const [id, effect] of Object.entries(enemy.effects)) {
    if (effect.endsAt > time) statuses[id as Ailment] = effect.endsAt - time;
  }
  return {
    id: enemy.id, kind: enemy.kind, x: enemy.x, y: enemy.y, hp: enemy.hp,
    maxHp: enemy.maxHp, armor: armorAt(enemy, time), action: enemy.action,
    actionUntil: enemy.actionUntil, bossSkillAt: !enemy.telegraph && enemy.bossSkillAt > time ? enemy.bossSkillAt : null,
    statuses, telegraph: enemy.telegraph ? { ...enemy.telegraph } : null,
  };
}

export function setEffect(
  battle: Battle, enemy: Enemy, id: Ailment, seconds: number, row: number, damage = 0,
): void {
  if (enemy.hp <= 0) return;
  const current = enemy.effects[id];
  if (current && current.endsAt >= battle.time) {
    current.endsAt = Math.max(current.endsAt, battle.time + seconds);
    if (damage >= current.damage) {
      current.damage = damage;
      current.row = row;
    }
    return;
  }
  enemy.effects[id] = { endsAt: battle.time + seconds, nextAt: battle.time + .60, damage, row };
}

function damageTelegraph(battle: Battle, enemy: Enemy, power: number, source?: CardPosition): void {
  if (!enemy.telegraph || enemy.hp <= 0) return;
  if (source) enemy.breakSource = source;
  enemy.telegraph.remaining = Math.max(0, enemy.telegraph.remaining - power);
  if (enemy.telegraph.remaining > 0) return;
  enemy.telegraph = null;
  enemy.exposedUntil = battle.time + 4.2;
  enemy.bossSkillAt = battle.time + 8.0;
  enemy.attackAt = battle.time + 4.4;
  enemy.action = 'stagger';
  enemy.actionUntil = enemy.exposedUntil;
  battle.stats.breaks++;
  battle.events.push({
    type: 'break', time: battle.time, enemyId: enemy.id, position: position(enemy), endsAt: enemy.exposedUntil,
    ...enemy.breakSource,
  });
}

export function applyHit(
  battle: Battle, enemy: Enemy, row: number, power: number, pierce = 0, fracture = 0, source?: CardPosition,
): Hit {
  const armor = armorAt(enemy, battle.time) * (1 - pierce);
  const weakness = battle.time < enemy.exposedUntil ? 1.26 : 1;
  const damage = Math.min(enemy.hp, Math.max(1, Math.round(power * (1 - armor) * weakness)));
  enemy.hp -= damage;
  battle.stats.damage += damage;
  battle.rows[row].damage += damage;
  if (enemy.hp <= 0) {
    enemy.telegraph = null;
    battle.stats.defeated++;
  } else if (fracture > 0) {
    damageTelegraph(battle, enemy, fracture, source);
  }
  return { enemyId: enemy.id, x: enemy.x, y: enemy.y, damage, defeated: enemy.hp <= 0 };
}

export function tickAilments(battle: Battle): void {
  for (const status of ['burn', 'poison'] as const) {
    const hits: Hit[] = [];
    for (const enemy of battle.enemies) {
      const effect = enemy.effects[status];
      if (enemy.hp <= 0 || !effect || battle.time > effect.endsAt || battle.time + 1e-8 < effect.nextAt) continue;
      hits.push(applyHit(battle, enemy, effect.row, effect.damage, .72));
      effect.nextAt += .60;
    }
    if (hits.length > 0) battle.events.push({ type: 'ailment', time: battle.time, status, hits });
  }
}

export function harmTeam(battle: Battle, enemy: Enemy, target: Point, damage: number): void {
  const absorbed = Math.min(battle.team.shield, damage);
  battle.team.shield -= absorbed;
  const hpLost = Math.min(battle.team.hp, damage - absorbed);
  battle.team.hp -= hpLost;
  battle.stats.damageTaken += hpLost;
  battle.stats.absorbed += absorbed;
  battle.events.push({
    type: 'harm', time: battle.time, enemyId: enemy.id, kind: enemy.kind,
    from: position(enemy), to: position(target), damage, hpLost, absorbed,
  });
}
