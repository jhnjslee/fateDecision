import type { BreakoutEvent, CrewId, EnemySnapshot, Point } from '../game/breakout';

export type Action = 'idle' | 'run' | 'windup' | 'attack' | 'hit' | 'down';
type Attack = Extract<BreakoutEvent, { type: 'cast' | 'basic' }>;
type Impact = Extract<BreakoutEvent, { type: 'impact' }>;
type Projection = (p: Point, id?: number) => Point;
export const BASIC_CONTACT = .115;
const clamp = (n: number) => Math.max(0, Math.min(1, n));
const ease = (n: number) => 1 - (1 - clamp(n)) ** 3;
const slide = (from: Point, to: Point, t: number): Point => ({
  x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t,
});
export interface Motion {
  feet: Point;
  lift: number;
  action: Action;
  strong: boolean;
  age: number;
  facing?: -1 | 1;
}

// Inputs are the actual cast and hit events. Position changes are strictly
// presentational and may never feed back into acquisition, damage or cooldown.
export function actorMotion(
  row: number, id: CrewId, home: Point, latest: BreakoutEvent[], project: Projection,
  now: number, k: number, reduced: boolean, down: boolean,
): Motion {
  const result: Motion = { feet: home, lift: 0, action: down ? 'down' : 'idle', strong: false, age: now };
  if (down) return result;
  const move = latest.find((e): e is Attack => e.type === 'cast' && e.row === row && now - e.time < e.endsAt - e.time + .39)
    ?? latest.find((e): e is Attack => e.type === 'basic' && e.row === row && now - e.time < .383);
  if (!move) return result;
  const basic = move.type === 'basic';
  const melee = basic ? move.style === 'strike' : move.cardId === 'slash' || move.cardId === 'anchor';
  const strong = !basic && move.chain === 3;
  const wind = basic ? BASIC_CONTACT : move.endsAt - move.time;
  const elapsed = now - move.time, after = elapsed - wind;
  const impact = basic ? null : latest.find((e): e is Impact => e.type === 'impact' && e.row === row
    && e.time >= move.time && e.column === move.column);
  const target = basic ? move.hits[0]?.enemyId : impact?.targetIds[0] ?? move.targetIds[0];
  const enemy = project(impact?.to ?? move.to, target);
  const phase = clamp(elapsed / wind);
  const hold = strong ? .125 : .086;
  const duration = basic ? .16 : .222;
  result.age = elapsed;
  result.strong = strong;
  result.action = phase < .7 ? 'windup' : after < hold ? 'attack' : 'idle';
  if (melee) {
    const reach = id === 'giant' ? 88 : 68;
    const destination = { x: Math.max(home.x, enemy.x - reach * k), y: enemy.y + 5 * k };
    const approach = ease((phase - .04) / .84);
    const retreat = ease((after - hold) / duration);
    const contact = approach * (1 - retreat);
    result.feet = slide(home, destination, contact);
    result.action = phase < .48 ? 'run' : phase < .84 ? 'windup' : after < hold ? 'attack' : retreat < .98 ? 'run' : 'idle';
    if (!reduced) result.lift = Math.sin(Math.PI * contact) * (strong ? 34 : 13) * k;
  } else {
    const draw = Math.sin(Math.PI * clamp(phase / .7));
    const release = ease((phase - .57) / .43) * (1 - ease(after / .21));
    result.feet = { x: home.x + k * (release * 17 - draw * 8), y: home.y };
    if (!reduced && id === 'wanderer') result.lift = k * draw * 4;
  }
  return result;
}

// The marching party already moved to its target in the simulation. A swing
// chooses a pose at its current feet and never pulls it back to the spawn slot.
export function marchingActorMotion(
  row: number, feet: Point, latest: readonly BreakoutEvent[], now: number, walking: boolean, down: boolean, facing: -1 | 1 = 1,
): Motion {
  if (down) return { feet, lift: 0, action: 'down', strong: false, age: now, facing };
  const swing = latest.find((event): event is Attack =>
    (event.type === 'cast' || event.type === 'basic') && event.row === row
      && event.time <= now && now - event.time < (event.type === 'cast' ? .32 : .25));
  if (!swing) return { feet, lift: 0, action: walking ? 'run' : 'idle', strong: false, age: now, facing };
  const contact = swing.type === 'cast' ? swing.endsAt : swing.time + BASIC_CONTACT;
  const support = swing.type === 'cast' && (swing.cardId === 'ward' || swing.cardId === 'remedy');
  const dx = swing.to.x - swing.from.x;
  return { feet, lift: 0, action: now < contact ? 'windup' : 'attack',
    strong: swing.type === 'cast' && swing.chain === 3, age: now - swing.time,
    facing: support || Math.abs(dx) < .012 ? facing : dx < 0 ? -1 : 1 };
}

export function foeMotion(enemy: EnemySnapshot, feet: Point, victim: Point, now: number, k: number, facing: -1 | 1 = -1): Point {
  if (enemy.kind === 'archer' || enemy.kind === 'jailer') return feet;
  const distance = enemy.actionUntil - now;
  const ready = enemy.action === 'ready' || enemy.action === 'charge';
  const strike = enemy.action === 'attack';
  if (!ready && !strike || distance <= 0) return feet;
  const factor = ready ? ease((.19 - distance) / .19) : 1 - ease((.18 - distance) / .18);
  const contact = victim.x - facing * k * (enemy.kind === 'charger' ? 72 : 50);
  const x = facing === 1 ? Math.max(feet.x, contact) : Math.min(feet.x, contact);
  return slide(feet, { x, y: victim.y - k * 3 }, factor);
}

export function hitStop(events: readonly BreakoutEvent[]): number {
  if (events.some(e => e.type === 'break')) return .083;
  if (events.some(e => e.type === 'harm' && e.kind === 'jailer' && e.damage >= 25)) return .068;
  if (events.some(e => e.type === 'impact' && e.chain === 3 && e.damage >= 120)) return .045;
  return 0;
}
