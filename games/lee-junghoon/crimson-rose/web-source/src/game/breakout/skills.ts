import { getSynergy } from './board';
import {
  applyHit, CHAIN_DELAY_SECONDS, distance, FINISHER_MULTIPLIER, hasEffect, position, setEffect, shieldCapacity,
  type Battle, type BattleRow, type Enemy, type PendingCast,
} from './combat-state';
import type { CardId, Hit, Point } from './types';

const WINDUP_SECONDS = .15;
const FINISHER_WINDUP_SECONDS = .30;
const FINISHER_RELAY_SECONDS = .25;
const PRIME_INTERVAL_SECONDS = 2.40;
const CARD_POWER: Readonly<Record<CardId, number>> = {
  slash: 29, powder: 24, shot: 36, hook: 18,
  water: 26, lightning: 34, mist: 13,
  poison: 14, remedy: 12, ward: 15,
  anchor: 45, cannon: 43, grapeshot: 28,
};
const START_RANGE: Readonly<Record<CardId, number>> = {
  slash: .47, powder: .58, shot: .64, hook: .57,
  water: .55, lightning: .59, mist: .60,
  poison: .55, remedy: 1, ward: 1,
  anchor: .48, cannon: .63, grapeshot: .59,
};

function isSupport(id: CardId): boolean {
  return id === 'remedy' || id === 'ward';
}

function bossBreaker(id: CardId): boolean {
  return id === 'hook' || id === 'shot' || id === 'anchor';
}

function nearest(origin: Point, enemies: readonly Enemy[]): Enemy | null {
  let closest: Enemy | null = null;
  let best = Infinity;
  for (const enemy of enemies) {
    const gap = distance(origin, enemy);
    if (gap >= best) continue;
    closest = enemy;
    best = gap;
  }
  return closest;
}

function targetFor(battle: Battle, row: BattleRow, card: CardId, anchor: Point | null, targetId: number | null): Enemy | null {
  const active = battle.enemies.filter((enemy) => enemy.hp > 0);
  const threatenedBoss = bossBreaker(card) && active.find((enemy) => enemy.telegraph);
  if (threatenedBoss) return threatenedBoss;
  const retained = active.find((enemy) => enemy.id === targetId);
  if (retained) return retained;
  if (anchor) return nearest(anchor, active);
  return nearest(row.position, active);
}

function aimFor(row: BattleRow, cast: PendingCast, target: Enemy | null): Point {
  if (isSupport(cast.cardId)) return position(row.position);
  return position(target ?? cast.anchor ?? { x: .47, y: row.position.y });
}

function startSkill(battle: Battle, rowIndex: number, column: number, chain: number, anchor: Point | null, from: Point): void {
  const row = battle.rows[rowIndex];
  const cardId = row.layout.slots[column]!;
  const target = targetFor(battle, row, cardId, anchor, null);
  const windup = chain >= 3 ? FINISHER_WINDUP_SECONDS : WINDUP_SECONDS;
  const cast: PendingCast = { stage: 'impact', cardId, column, chain, at: battle.time + windup, from, anchor, target: target?.id ?? null };
  const fromCard = row.layout.slots[column - 1];
  const synergy = chain > 1 && fromCard ? getSynergy(fromCard, cardId) : null;
  row.pending = cast;
  row.column = column;
  row.nextAt = cast.at;
  row.casts++;
  battle.events.push({
    type: 'cast', time: battle.time, endsAt: cast.at, cardId, row: rowIndex, column, chain,
    from, to: aimFor(row, cast, target), targetIds: target && !isSupport(cardId) ? [target.id] : [],
    synergy, resonance: battle.resonance[rowIndex][column],
  });
}

function nearby(enemies: readonly Enemy[], center: Point, radius: number, cap: number): Enemy[] {
  return enemies.filter((enemy) => distance(enemy, center) <= radius)
    .sort((left, right) => distance(left, center) - distance(right, center))
    .slice(0, cap);
}

function lightningPath(enemies: readonly Enemy[], first: Enemy | null, cap: number, jump: number): Enemy[] {
  if (!first) return [];
  const path = [first];
  while (path.length < cap) {
    const current = path[path.length - 1];
    const next = nearest(current, enemies.filter((enemy) => !path.includes(enemy) && distance(enemy, current) <= jump));
    if (!next) break;
    path.push(next);
  }
  return path;
}

interface ImpactEffect {
  hits: Hit[];
  anchor: Point;
  healed: number;
  shield: number;
}

function applyCard(
  battle: Battle, row: number, cast: PendingCast, target: Enemy | null, center: Point, synergy: string | undefined,
): ImpactEffect {
  const card = cast.cardId;
  const resonance = battle.resonance[row][cast.column];
  const level = battle.levels[card] ?? 1;
  const finish = cast.chain >= 3;
  const power = CARD_POWER[card] * (1 + (level - 1) * .20) * (1 + resonance)
    * (finish ? FINISHER_MULTIPLIER : cast.chain > 1 ? 1.10 : 1);
  const area = finish ? 1.13 : 1;
  const extra = finish ? 2 : 0;
  const active = battle.enemies.filter((enemy) => enemy.hp > 0);
  const spread = (radius: number, cap: number): Enemy[] => nearby(active, center, radius * area, cap + extra);
  const effect: ImpactEffect = { hits: [], anchor: center, healed: 0, shield: 0 };
  const source = { cardId: card, row, column: cast.column };
  const strike = (enemy: Enemy, amount = power, pierce = 0, fracture = 0): void => {
    if (synergy === 'corrosion') setEffect(battle, enemy, 'sunder', 3.1, row);
    const tempered = synergy === 'tempered';
    effect.hits.push(applyHit(
      battle, enemy, row, amount, Math.min(1, pierce + (tempered ? .27 : 0)), fracture * (tempered ? 1.45 : 1), source,
    ));
  };

  switch (card) {
    case 'slash':
      for (const enemy of spread(.205, 7)) strike(enemy, power, .12, 2);
      break;
    case 'powder':
    case 'cannon': {
      const radius = card === 'cannon' ? .205 : .224;
      for (const enemy of spread(radius * (synergy === 'fuse' ? 1.34 : 1), 9)) {
        strike(enemy, power, card === 'cannon' ? .22 : .08, card === 'cannon' ? 5 : 2);
        setEffect(battle, enemy, 'burn', 2.45, row, power * .16);
      }
      break;
    }
    case 'shot': {
      const lane = active.filter((enemy) => enemy.x >= center.x - .24 && Math.abs(enemy.y - center.y) <= .15 * area)
        .sort((left, right) => left.x - right.x);
      const behind = lane.filter((enemy) => enemy !== target).slice(0, 4 + extra);
      const piercing = target ? [...behind, target].sort((left, right) => left.x - right.x) : behind;
      piercing.forEach((enemy, index) => strike(enemy, power * (enemy === target ? 1 : Math.max(.56, .88 - index * .07)), .72, enemy === target ? 18 : 9));
      if (piercing.length) effect.anchor = position(piercing[piercing.length - 1]);
      break;
    }
    case 'hook':
      for (const enemy of spread(.24, 9)) {
        if (enemy !== target && enemy.kind !== 'jailer') {
          enemy.x = Math.max(.24, center.x + (enemy.x - center.x) * .36);
          enemy.y = center.y + (enemy.y - center.y) * .36;
        }
        setEffect(battle, enemy, 'sunder', 3.0, row);
        strike(enemy, enemy === target ? power * 1.18 : power * .70, .25, enemy === target ? 24 : 11);
      }
      break;
    case 'water':
    case 'mist':
      for (const enemy of spread(card === 'water' ? .23 : .30, card === 'water' ? 9 : 14)) {
        strike(enemy, power, .12, 2);
        setEffect(battle, enemy, 'soak', 4.4, row);
        setEffect(battle, enemy, 'slow', card === 'water' ? 1.2 : 3.1, row);
        if (synergy === 'storm') setEffect(battle, enemy, 'stun', .65, row);
        if (card === 'water' && enemy.kind !== 'jailer') enemy.x = Math.min(.99, enemy.x + .074);
      }
      break;
    case 'lightning': {
      const conducting = synergy === 'conduction';
      const path = lightningPath(active, target, 5 + extra + (conducting ? 3 : 0), conducting ? .35 : .26);
      path.forEach((enemy, index) => {
        const wet = hasEffect(enemy, 'soak', battle.time) ? 1.35 : 1;
        strike(enemy, power * Math.max(.56, 1 - index * .09) * wet, .44, index === 0 ? 6 : 3);
      });
      if (path.length) effect.anchor = position(path[path.length - 1]);
      break;
    }
    case 'poison':
      for (const enemy of spread(synergy === 'fumes' ? .36 : .277, 11)) {
        strike(enemy, power, .40, 1);
        setEffect(battle, enemy, 'poison', 3.05, row, power * .40);
      }
      break;
    case 'remedy':
      effect.healed = Math.min(battle.team.maxHp - battle.team.hp, Math.round(power * (synergy === 'storm' ? 1.24 : 1)));
      battle.team.hp += effect.healed;
      battle.stats.healed += effect.healed;
      break;
    case 'ward': {
      const remaining = Math.max(0, shieldCapacity(battle.team.maxHp) - battle.team.shield);
      effect.shield = Math.min(remaining, Math.round(power * (synergy === 'storm' ? 1.24 : 1)));
      battle.team.shield += effect.shield;
      break;
    }
    case 'anchor':
      for (const enemy of spread(.148, 5)) {
        strike(enemy, enemy === target ? power : power * .73, .45, enemy === target ? 21 : 11);
        setEffect(battle, enemy, 'stun', 1.1, row);
      }
      break;
    case 'grapeshot':
      for (const enemy of active.filter((enemy) => enemy.x >= center.x - .17 && enemy.x <= center.x + .25
        && Math.abs(enemy.y - center.y) < .33 * area).sort((left, right) => distance(left, center) - distance(right, center)).slice(0, 11 + extra)) {
        strike(enemy, power * Math.max(.67, 1 - distance(enemy, center)), .28, 3);
      }
      break;
  }

  if (synergy === 'steam') {
    const steamAt = isSupport(card) ? cast.anchor ?? center : center;
    for (const enemy of nearby(active, steamAt, .33 * area, 15 + extra)) setEffect(battle, enemy, 'slow', 2.1, row);
  }
  return effect;
}

function resolveSkill(battle: Battle, rowIndex: number, cast: PendingCast): void {
  const row = battle.rows[rowIndex];
  const target = targetFor(battle, row, cast.cardId, cast.anchor, cast.target);
  const to = aimFor(row, cast, target);
  const previousCard = row.layout.slots[cast.column - 1];
  const synergy = cast.chain > 1 && previousCard ? getSynergy(previousCard, cast.cardId) : null;
  const effect = applyCard(battle, rowIndex, cast, target, to, synergy?.id);
  if (isSupport(cast.cardId) && cast.anchor) effect.anchor = cast.anchor;
  if (cast.chain === 2) {
    row.chains++;
    battle.stats.chains++;
  }
  if (cast.chain >= 3) {
    row.finishers++;
    battle.stats.finishers++;
  }
  if (synergy) battle.stats.synergies++;
  battle.events.push({
    type: 'impact', time: battle.time, cardId: cast.cardId, row: rowIndex, column: cast.column,
    chain: cast.chain, from: cast.from, to, handoff: position(effect.anchor),
    synergy, resonance: battle.resonance[rowIndex][cast.column],
    hits: effect.hits, targetIds: effect.hits.map((hit) => hit.enemyId),
    damage: effect.hits.reduce((total, hit) => total + hit.damage, 0),
    healed: effect.healed, shield: effect.shield,
  });
  row.pending = null;
  const nextColumn = row.chainColumns[cast.chain];
  if (nextColumn !== undefined) {
    row.pending = {
      stage: 'relay', cardId: row.layout.slots[nextColumn]!, column: nextColumn, chain: cast.chain + 1,
      at: battle.time + (cast.chain === 2 ? FINISHER_RELAY_SECONDS : CHAIN_DELAY_SECONDS - WINDUP_SECONDS),
      from: position(effect.anchor), anchor: position(effect.anchor), target: null,
    };
  }
  row.column = row.pending?.column ?? null;
  row.nextAt = row.pending?.at ?? row.firstAt;
}

export function tickSkills(battle: Battle, rowIndex: number): void {
  const row = battle.rows[rowIndex];
  const pending = row.pending;
  if (pending) {
    if (battle.time + 1e-8 < pending.at) return;
    if (pending.stage === 'impact') {
      resolveSkill(battle, rowIndex, pending);
      return;
    }
    startSkill(battle, rowIndex, pending.column, pending.chain, pending.anchor, pending.from);
    return;
  }
  if (!row.chainColumns.length || battle.time + 1e-8 < row.firstAt) return;
  const firstCard = row.layout.slots[row.chainColumns[0]]!;
  const inReach = battle.enemies.some((enemy) => enemy.hp > 0
    && (distance(row.position, enemy) <= START_RANGE[firstCard] || (enemy.telegraph && bossBreaker(firstCard))));
  if (!inReach) return;
  row.firstAt = battle.time + PRIME_INTERVAL_SECONDS;
  row.cooldown = PRIME_INTERVAL_SECONDS;
  startSkill(battle, rowIndex, row.chainColumns[0], 1, null, position(row.position));
}
