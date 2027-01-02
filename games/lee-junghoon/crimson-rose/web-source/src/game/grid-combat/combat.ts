import type { CrewId, EnemyKind, Point } from '../breakout';
import { CREW } from '../breakout';
import { rollCard } from './loot';
import { fatigueCondition, fatigueHpFactor } from './condition';
import { approachEnemy, facePoint, inBasicReach, marchParty, waveOrigin } from './march';
import { bloomPeriod, combinations, recipes, skillName, slotTime, type Boards, type Formation, type Match, type RecipeId, type TimingOptions } from './board';
import { cards, crewIds, crewStats, enemies, positionStats, rank, type Position, type SkillId, type Stage } from './catalog';

type Status = 'bleed' | 'burn' | 'shock';
type AttackPattern = 'charge' | 'aim' | 'slam' | 'sweep';
export const attackNames: Record<AttackPattern, string> = {
  charge: '돌진 예고', aim: '저격 조준', slam: '철구 강타', sweep: '쇠사슬 휩쓸기',
};
export interface SkillStats { uses: number; damage: number; healing: number; shield: number }
export interface Unit extends Point {
  lane: number; previous: Point; walking: boolean; chasing?: number; facing: -1 | 1;
  id: CrewId; index: number; position: Position; hp: number; maxHp: number; armor: number;
  power: number; damage: number; bossDamage: number; healing: number; received: number; blocked: number;
  shield: number; shieldUntil: number; downAt: number | null;
  slot: number | null; nextSlot: number; nextAt: number; basicAt: number; active: Match[];
  bloomAt: number | null; last: string; skills: Record<string, SkillStats>;
}
export interface Enemy extends Point {
  id: number; kind: EnemyKind; hp: number; maxHp: number;
  armor: number; nextAt: number; swinging: number; stunned: number;
  status: Partial<Record<Status, { until: number; next: number; source: CrewId; power: number }>>;
  warning: { until: number; target: CrewId; pattern: AttackPattern } | null;
  attacksPrepared: number; facing: -1 | 1; lane: number; walking: boolean; target?: CrewId;
}
export interface Hit extends Point { enemyId: number; damage: number; defeated: boolean }
interface EventBase { time: number; text: string }
export type CombatEvent = EventBase & (
  | { type: 'wave' | 'status' | 'down' | 'finish'; enemy?: number }
  | { type: 'drop'; card: SkillId; enemy: number }
  | { type: 'slot'; crew: CrewId; slot: number }
  | { type: 'skill'; crew: CrewId; id: SkillId | 'basic'; recipe?: RecipeId; slot?: number; effect: SkillId; to: Point; hits: Hit[]; healed: number; shield: number; ally?: CrewId }
  | { type: 'warning'; enemy: number; kind: EnemyKind; target: CrewId; from: Point; until: number }
  | { type: 'interrupt'; enemy: number; kind: EnemyKind; to: Point }
  | { type: 'harm'; enemy: number; kind: EnemyKind; target: CrewId; from: Point; damage: number; absorbed: number }
  | { type: 'tick'; status: 'bleed' | 'burn'; hits: Hit[] }
);
export interface FightInput {
  stage: Stage; lootSeed?: number; marching?: boolean; continuous?: boolean; steadyEngagement?: boolean; boards: Boards; formation: Formation; timing: TimingOptions;
  levels: Partial<Record<SkillId, number>>; ranks: Partial<Record<CrewId, number>>;
  mastery: Partial<Record<RecipeId, number>>;
  fatigue?: Partial<Record<CrewId, number>>;
  conditionStats?: boolean;
}
export interface Fight extends FightInput {
  settled: boolean;
  drops: SkillId[];
  time: number; step: number; carry: number; wave: number; kills: number; serial: number;
  units: Unit[]; foes: Enemy[]; log: CombatEvent[]; outcome: 'win' | 'loss' | null;
  reason: 'clear' | 'down' | 'timeout' | null;
}
export const STEP = .05;
const GROWTH = { cardPower: .12, crewPower: .045, crewHp: .04, mastery: .035 };
const STATUS_TIME = { bleed: 4, burn: 4, shock: 2.8 };
const byLine = (position: Position) => Number(position[1]) - 1;
export const unitPoint = (position: Position): Point => ({ x: position.startsWith('F') ? .318 : .167, y: .26 + byLine(position) * .235 });
const label = (unit: Unit) => CREW[unit.id].name;
const castable = (current: number, at: number) => current + 1e-6 >= at;
const whole = (amount: number) => Math.max(0, Math.round(amount));

function emit<T extends Omit<Extract<CombatEvent, { type: K }>, 'time'>, K extends CombatEvent['type']>(fight: Fight, event: T) {
  fight.log.push({ ...event, time: fight.time } as CombatEvent);
}

export function createFight(input: FightInput): Fight {
  const setup = structuredClone(input);
  const units = crewIds.filter(id => setup.formation[id]).map((id, index): Unit => {
    const position = setup.formation[id]!;
    const stats = crewStats[id], bonus = positionStats[rank(position)];
    const level = setup.ranks[id] ?? 1;
    const maxHp = whole(stats.hp * (1 + (level - 1) * GROWTH.crewHp) * bonus.hp);
    const fatigue = setup.fatigue?.[id] ?? 0;
    const condition = fatigueCondition(setup.conditionStats === false ? 0 : fatigue);
    const startingHp = whole(maxHp * fatigueHpFactor(fatigue));
    const active = combinations(setup.boards[id], setup.timing.diagonal);
    const point = unitPoint(position);
    return {
      ...point, lane: point.y, previous: point, walking: false, facing: 1,
      id, index, position, hp: startingHp, maxHp, armor: stats.armor * bonus.armor * condition.armor,
      power: stats.power * (1 + (level - 1) * GROWTH.crewPower) * condition.power,
      damage: 0, bossDamage: 0, healing: 0, received: 0, blocked: 0,
      shield: 0, shieldUntil: 0, downAt: null, slot: null, nextSlot: 0,
      nextAt: slotTime(setup.timing, index, 0), basicAt: 1.05 + index * .12, active,
      bloomAt: !active.some(c => c.recipe === 'bloom') ? null
        : setup.timing.bloomStart === 'ready' ? slotTime(setup.timing, index, 0) : bloomPeriod(setup.mastery.bloom ?? 0),
      last: '', skills: {},
    };
  });
  if (!units.length || new Set(units.map(unit => unit.position)).size !== units.length)
    throw new Error('유효한 출전 위치가 필요합니다.');
  return { ...setup, settled: false, drops: [], time: 0, step: 0, carry: 0, wave: 0, kills: 0, serial: 0, units, foes: [], log: [], outcome: null, reason: null };
}

function spawn(fight: Fight, advanceWave = false) {
  const pack = fight.stage.waves[fight.wave];
  if (!pack || (!advanceWave && !castable(fight.time, pack.at))) return;
  const origin = fight.continuous ? waveOrigin(fight.wave) : 0;
  let rear = fight.continuous ? pack.rear : undefined;
  const living = fight.units.filter(unit => unit.hp > 0).map(unit => unit.x);
  const tail = Math.min(...living);
  const entryEdge = fight.continuous && fight.wave > 0 ? Math.max(...living) + .57 : Infinity;
  let order = 0;
  for (const [kind, count] of pack.groups) {
    const stats = fight.stage.enemyStats?.[kind] ?? enemies[kind];
    for (let i = 0; i < count; i++, order++) {
      const ranged = kind === 'archer', flank = kind === rear;
      if (flank) rear = undefined;
      const entry = origin + (ranged ? .93 : .89 + .026 * (order % 3));
      const rankOffset = Math.floor(order / 3) * (fight.stage.rankSpacing ?? 0);
      const x = flank ? Math.max(.06, tail - .14) : Math.min(entry, entryEdge + .014 * (order % 3)) + rankOffset;
      const lane = .22 + .275 * ((order + fight.wave) % 3);
      const depth = fight.steadyEngagement ? [.014, -.015, .022, -.024][Math.floor(order / 3) % 4] : 0;
      fight.foes.push({
        lane: lane + depth, walking: false,
        id: ++fight.serial, kind, x, facing: flank ? 1 : -1,
        y: lane + depth, hp: stats.hp, maxHp: stats.hp, armor: stats.armor,
        nextAt: fight.time + (kind === 'charger' ? 2.5 : ranged ? 3.5 + i * .5 : kind === 'jailer' ? 6 : 2.2 + i * .25),
        swinging: 0, stunned: 0, status: {}, warning: null, attacksPrepared: 0,
      });
    }
  }
  fight.wave++;
  emit(fight, { type: 'wave', text: `${fight.wave}번째 웨이브` });
}

function targetUnit(fight: Fight, foe: Enemy, back = foe.kind === 'archer'): Unit | undefined {
  const side = back ? 'back' : 'front';
  return fight.units.filter(unit => unit.hp > 0).sort((a, b) =>
    Number(rank(b.position) === side) - Number(rank(a.position) === side)
      || Math.abs(a.y - foe.y) - Math.abs(b.y - foe.y)
      || a.hp - b.hp || a.index - b.index)[0];
}

function attackEnemy(fight: Fight, foe: Enemy, target: Unit, multiplier = 1) {
  const power = (fight.stage.enemyStats?.[foe.kind] ?? enemies[foe.kind]).damage;
  const raw = Math.max(1, whole(power * multiplier - target.armor * .63));
  const absorbed = Math.min(raw, target.shield);
  target.shield -= absorbed;
  target.blocked += absorbed;
  const damage = Math.min(target.hp, raw - absorbed);
  target.hp -= damage;
  target.received += damage;
  foe.swinging = fight.time + .2;
  if (fight.continuous) {
    foe.facing = facePoint(foe.facing, foe, target);
    target.facing = facePoint(target.facing, target, foe);
  }
  emit(fight, { type: 'harm', text: `${enemies[foe.kind].name} → ${label(target)} ${damage}${absorbed ? ` (보호 ${absorbed})` : ''}`,
    enemy: foe.id, kind: foe.kind, target: target.id, from: { x: foe.x, y: foe.y }, damage, absorbed });
  if (!target.hp) {
    target.downAt = fight.time;
    emit(fight, { type: 'down', text: `${label(target)} 전투 불능` });
  }
}

function enemyTurn(fight: Fight, foe: Enemy) {
  foe.walking = false;
  const held = fight.steadyEngagement ? fight.units.find(unit => unit.id === (foe.warning?.target ?? foe.target) && unit.hp > 0) : undefined;
  const target = held ?? targetUnit(fight, foe);
  if (!target || !castable(fight.time, foe.stunned)) return;
  if (fight.steadyEngagement) foe.target = target.id;
  const ranged = foe.kind === 'archer', heavy = foe.kind === 'charger' || foe.kind === 'jailer';
  const p = target;
  const marching = fight.marching !== false;
  if (fight.steadyEngagement) {
    if (castable(fight.time, foe.swinging)) {
      foe.facing = facePoint(foe.facing, foe, target);
      foe.walking = approachEnemy(foe, target, fight.foes, fight.step === 0 ? 0 : STEP);
    }
  } else if (fight.continuous) {
    const aim = fight.units.find(unit => unit.id === foe.warning?.target && unit.hp > 0) ?? p;
    foe.facing = facePoint(foe.facing, foe, aim);
    const dx = p.x - foe.x, spacing = heavy ? .105 : .082;
    if (!ranged || dx > .18) {
      const move = Math.min(Math.max(0, Math.abs(dx) - spacing), STEP * (heavy ? .086 : .16));
      foe.x += Math.sign(dx) * move;
      foe.y += Math.sign(p.y - foe.y) * Math.min(Math.abs(p.y - foe.y), STEP * .13);
    }
  } else if (!ranged) {
    const limit = marching ? p.x + (heavy ? .105 : .082) : heavy ? .57 : .45;
    if (foe.x > limit) foe.x = Math.max(limit, foe.x - STEP * (heavy ? .086 : .16));
    foe.y += Math.sign(p.y - foe.y) * Math.min(Math.abs(p.y - foe.y), STEP * .13);
  }
  if (foe.warning) {
    if (!castable(fight.time, foe.warning.until)) return;
    const { pattern, target: original } = foe.warning;
    const locked = fight.units.find(unit => unit.id === original && unit.hp > 0);
    const victim = locked ?? (pattern === 'sweep' ? targetUnit(fight, foe, true) ?? target : target);
    attackEnemy(fight, foe, victim);
    if (pattern === 'sweep') {
      for (const unit of fight.units) {
        if (unit !== victim && unit.hp > 0 && byLine(unit.position) === byLine(victim.position)) attackEnemy(fight, foe, unit, .66);
      }
    }
    foe.warning = null;
    foe.nextAt = fight.time + enemies[foe.kind].interval;
    return;
  }
  if (ranged || heavy) {
    const prepare = foe.kind === 'jailer' ? 2.15 : foe.kind === 'charger' ? 1.95 : 1.2;
    if (!castable(fight.time + prepare, foe.nextAt)) return;
    const pattern: AttackPattern = foe.kind === 'jailer' ? foe.attacksPrepared % 2 ? 'sweep' : 'slam' : ranged ? 'aim' : 'charge';
    const victim = pattern === 'sweep' ? targetUnit(fight, foe, true) ?? target : target;
    foe.attacksPrepared++;
    foe.warning = { target: victim.id, until: foe.nextAt, pattern };
    if (fight.continuous) foe.facing = facePoint(foe.facing, foe, victim);
    emit(fight, { type: 'warning', text: `${attackNames[pattern]} → ${label(victim)} 공격 예고`, enemy: foe.id,
      kind: foe.kind, target: victim.id, from: { x: foe.x, y: foe.y }, until: foe.nextAt });
  } else if ((marching ? Math.abs(foe.x - p.x) <= .109 && Math.abs(foe.y - p.y) < .16 : foe.x < .46)
    && castable(fight.time, foe.nextAt)) {
    attackEnemy(fight, foe, target);
    foe.nextAt = fight.time + enemies[foe.kind].interval;
  }
}

function hit(fight: Fight, unit: Unit, foe: Enemy, amount: number, pierce: number, stat: SkillStats): Hit {
  const damage = Math.min(foe.hp, Math.max(1, whole(amount - foe.armor * (1 - pierce))));
  foe.hp -= damage;
  unit.damage += damage;
  if (foe.kind === 'jailer') unit.bossDamage += damage;
  stat.damage += damage;
  if (!foe.hp) {
    fight.kills++;
    const maxDrops = fight.stage.id === 'jailer' ? 4 : 3;
    if (fight.kills % 5 === 0 && fight.drops.length < maxDrops) {
      const card = rollCard(fight.lootSeed ?? 1, fight.drops.length);
      fight.drops.push(card);
      emit(fight, { type: 'drop', card, text: `카드 자동 수집 · ${cards[card].name}`, enemy: foe.id });
    }
  }
  return { x: foe.x, y: foe.y, enemyId: foe.id, damage, defeated: !foe.hp };
}

function statistic(unit: Unit, id: string): SkillStats {
  return unit.skills[id] ??= { uses: 0, damage: 0, healing: 0, shield: 0 };
}

function damageOverTime(fight: Fight, foe: Enemy) {
  for (const name of ['bleed', 'burn'] as const) {
    const status = foe.status[name];
    if (!status || !foe.hp || castable(fight.time, status.until) || !castable(fight.time, status.next)) continue;
    status.next += 1;
    const unit = fight.units.find(entry => entry.id === status.source)!;
    const id = name === 'bleed' ? 'slash' : 'powder';
    emit(fight, { type: 'tick', status: name, hits: [hit(fight, unit, foe, status.power, 1, statistic(unit, id))], text: '' });
  }
}

function useSkill(fight: Fight, unit: Unit, id: SkillId | 'basic', slot?: number, recipe?: RecipeId) {
  const data = id === 'basic' ? null : cards[id];
  const combo = recipe && recipes[recipe];
  const stat = statistic(unit, recipe ?? id);
  stat.uses++;
  const name = combo ? combo.name : id === 'basic' ? '기본 공격' : skillName(id, fight.levels[id]);
  const stats = positionStats[rank(unit.position)];
  const level = id === 'basic' ? 1 : fight.levels[id] ?? 1;
  const bonus = recipe ? 1 + Math.min(5, Math.floor((fight.mastery[recipe] ?? 0) / 5)) * GROWTH.mastery : 1 + (level - 1) * GROWTH.cardPower;
  const amount = unit.power * (combo ? combo.coefficient : data?.coefficient ?? .56) * bonus;
  const hits: Hit[] = [];
  let healed = 0, shield = 0, ally: CrewId | undefined, to = { x: unit.x, y: unit.y };
  if (id === 'ward' || id === 'remedy') {
    const targets = fight.units.filter(member => member.hp > 0).sort((a, b) => a.hp / a.maxHp - b.hp / b.maxHp);
    const warning = fight.foes.find(foe => foe.hp > 0 && foe.warning)?.warning;
    const target = (id === 'ward' && targets.find(member => member.id === warning?.target)) || targets[0];
    to = { x: target.x, y: target.y };
    ally = target.id;
    if (id === 'ward') {
      const amountShield = whole(amount * stats.heal);
      shield = Math.max(0, amountShield - target.shield);
      target.shield = Math.max(target.shield, amountShield);
      target.shieldUntil = fight.time + 4;
      stat.shield += shield;
    } else {
      healed = Math.min(target.maxHp - target.hp, whole(amount * stats.heal));
      target.hp += healed; unit.healing += healed; stat.healing += healed;
    }
  } else {
    const alive = fight.foes.filter(foe => foe.hp > 0 && (id !== 'basic' || fight.marching === false || inBasicReach(unit, foe)))
      .sort((a, b) => (fight.continuous ? Math.abs(a.x - unit.x) - Math.abs(b.x - unit.x) : a.x - b.x)
      || Math.abs(a.y - to.y) - Math.abs(b.y - to.y) || a.id - b.id);
    if (id === 'anchor') alive.sort((a, b) => Number(!!b.warning) - Number(!!a.warning));
    if (id === 'shot') alive.sort((a, b) => Number(b.kind === 'archer') - Number(a.kind === 'archer') || b.x - a.x);
    const primary = alive[0];
    if (primary) {
      to = { x: primary.x, y: primary.y };
      if (fight.continuous) unit.facing = facePoint(unit.facing, unit, primary);
      const isArea = id === 'powder' || id === 'cannon' || id === 'water' || recipe === 'rush';
      const near = alive.filter(foe => Math.abs(foe.x - primary.x) < .27 && Math.abs(foe.y - primary.y) < .36);
      const targets = recipe === 'bloom' ? alive : recipe === 'diagonal' ? [...new Set([primary, alive.at(-1)!])]
        : id === 'lightning' ? alive.slice(0, 3) : isArea ? near.slice(0, 5) : [primary];
      for (const foe of targets) {
        const shock = foe.status.shock && !castable(fight.time, foe.status.shock.until);
        const burn = foe.status.burn && !castable(fight.time, foe.status.burn.until);
        const ignite = id === 'cannon' && !recipe && burn;
        if (ignite) {
          delete foe.status.burn;
          emit(fight, { type: 'status', text: `${label(unit)} · 화염 폭발`, enemy: foe.id });
        }
        const consumeShock = id === 'slash' && shock;
        if (consumeShock) {
          delete foe.status.shock;
          emit(fight, { type: 'status', text: `${label(unit)} · 충격 추가 피해`, enemy: foe.id });
        }
        const pierce = recipe === 'diagonal' || id === 'lightning' ? 1 : id === 'shot' ? .8 : id === 'basic' ? .44 : .25;
        hits.push(hit(fight, unit, foe, amount * stats.damage * (ignite ? 1.65 : consumeShock ? 1.45 : 1), pierce, stat));
        if (!foe.hp) continue;
        const status = id === 'anchor' ? 'shock' : id === 'slash' ? 'bleed' : id === 'powder' ? 'burn' : undefined;
        if (status) {
          foe.status[status] = { until: fight.time + STATUS_TIME[status], next: fight.time + 1, source: unit.id, power: amount * .16 };
        }
        if (id === 'water') {
          if (fight.continuous) {
            const direction = facePoint(unit.facing, unit, foe);
            foe.x = direction < 0 ? Math.max(.04, foe.x - .1) : Math.min(waveOrigin(fight.wave - 1) + .98, foe.x + .1);
          } else foe.x = Math.min(.98, foe.x + .1);
        }
        if (id === 'anchor') {
          if (foe.warning) {
            foe.warning = null;
            foe.nextAt = fight.time + enemies[foe.kind].interval;
            emit(fight, { type: 'interrupt', text: `${label(unit)} · ${enemies[foe.kind].name} 공격 차단`, enemy: foe.id, kind: foe.kind, to });
          }
          foe.stunned = fight.time + 1.15;
        }
      }
    }
  }
  if (id !== 'basic') unit.last = name;
  emit(fight, { type: 'skill', text: id === 'basic' ? '' : `${label(unit)} · ${name}`,
    crew: unit.id, id, recipe, slot, effect: combo ? combo.art : id === 'basic' ? crewStats[unit.id].ranged ? 'shot' : 'slash' : id,
    to, hits, healed, shield, ally });
}

function crewTurn(fight: Fight, unit: Unit) {
  if (!unit.hp) return;
  if (castable(fight.time, unit.shieldUntil)) unit.shield = 0;
  if (castable(fight.time, unit.nextAt)) {
    const slot = unit.nextSlot % 9;
    unit.slot = slot;
    unit.nextSlot++;
    unit.nextAt = slotTime(fight.timing, unit.index, unit.nextSlot);
    const card = fight.boards[unit.id][slot];
    const active = unit.active.filter(combo => combo.slot === slot && recipes[combo.recipe].mode === 'slot')
      .sort((a, b) => recipes[a.recipe].priority - recipes[b.recipe].priority);
    emit(fight, { type: 'slot', crew: unit.id, slot, text: '' });
    if (card && (!active.length || fight.timing.comboMode === 'extra')) useSkill(fight, unit, card, slot);
    for (const { recipe } of active) useSkill(fight, unit, recipes[recipe].art, slot, recipe);
  }
  if (unit.bloomAt !== null && castable(fight.time, unit.bloomAt)) {
    useSkill(fight, unit, 'cannon', undefined, 'bloom');
    unit.bloomAt += bloomPeriod(fight.mastery.bloom ?? 0);
  }
  if (castable(fight.time, unit.basicAt)
    && fight.foes.some(foe => foe.hp > 0 && (fight.marching === false || inBasicReach(unit, foe)))) {
    useSkill(fight, unit, 'basic');
    unit.basicAt = fight.time + (crewStats[unit.id].ranged ? 1.8 : 1.46);
  }
}

function step(fight: Fight) {
  fight.time = fight.step * STEP;
  spawn(fight);
  if (fight.marching !== false) marchParty(fight.units, fight.foes, fight.wave, fight.step === 0 ? 0 : STEP, fight.continuous, fight.steadyEngagement);
  for (const foe of fight.foes) damageOverTime(fight, foe);
  for (const unit of fight.units) crewTurn(fight, unit);
  for (const foe of fight.foes) if (foe.hp > 0) enemyTurn(fight, foe);
  fight.foes = fight.foes.filter(foe => foe.hp > 0);
  if (fight.continuous && !fight.foes.length && fight.units.some(unit => unit.hp > 0)
      && !castable(fight.time, fight.stage.duration)) spawn(fight, true);
  fight.reason = fight.units.every(unit => !unit.hp) ? 'down'
    : fight.wave === fight.stage.waves.length && !fight.foes.length ? 'clear'
    : castable(fight.time, fight.stage.duration) ? 'timeout' : null;
  if (fight.reason) {
    fight.outcome = fight.reason === 'clear' ? 'win' : 'loss';
    emit(fight, { type: 'finish', text: fight.outcome === 'win' ? '승리' : '패배' });
  }
  fight.step++;
}

export function advance(fight: Fight, seconds: number): CombatEvent[] {
  const start = fight.log.length;
  if (!Number.isFinite(seconds) || seconds < 0 || fight.outcome) return [];
  if (!fight.step) step(fight);
  fight.carry += seconds;
  while (fight.carry + 1e-8 >= STEP && !fight.outcome) {
    fight.carry -= STEP;
    step(fight);
  }
  return fight.log.slice(start);
}
