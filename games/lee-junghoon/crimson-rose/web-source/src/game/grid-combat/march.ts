import type { Point } from '../breakout';
import { crewStats, rank } from './catalog';
import type { Enemy, Unit } from './combat';

const march = {
  pace: .19,
  pursuit: .235,
  pursuitDepth: .24,
  heldDepth: .055,
  meleeSpacing: .09,
  rangedSpacing: .29,
  rankGap: .13,
  stopAt: .81,
  firstRally: .43,
  rallyPerWave: .095,
  segment: .44,
};

export const waveOrigin = (index: number) => Math.max(0, index) * march.segment;

export function facePoint(current: -1 | 1, from: Point, to: Point): -1 | 1 {
  const dx = to.x - from.x;
  return Math.abs(dx) < .012 ? current : dx < 0 ? -1 : 1;
}

const approach = (current: number, goal: number, distance: number) =>
  current + Math.sign(goal - current) * Math.min(Math.abs(goal - current), distance);

function distanceTo(unit: Unit, foe: Enemy, continuous: boolean) {
  // Favour opponents on the same lane before crossing the formation.
  return (continuous ? Math.abs(foe.x - unit.x) : Math.max(0, foe.x - unit.x)) + Math.abs(foe.y - unit.y) * .34;
}

function nearestThreat(unit: Unit, foes: readonly Enemy[], continuous: boolean): Enemy | undefined {
  let nearest: Enemy | undefined;
  for (const foe of foes) {
    if (foe.hp > 0 && (!nearest || distanceTo(unit, foe, continuous) < distanceTo(unit, nearest, continuous))) nearest = foe;
  }
  return nearest;
}

export function marchParty(units: Unit[], foes: readonly Enemy[], wave: number, seconds: number, continuous = false) {
  const living = units.filter(unit => unit.hp > 0);
  const leaders = living.filter(unit => rank(unit.position) === 'front');
  const followers = living.filter(unit => rank(unit.position) === 'back');
  const origin = continuous ? waveOrigin(wave - 1) : 0;
  const rally = march.firstRally + (continuous ? origin : Math.max(0, wave - 1) * march.rallyPerWave);

  // Advance the leading column first, so followers can close up against its
  // current position. A rear-only party can still close with the enemy.
  for (const unit of [...leaders, ...followers]) {
    unit.previous = { x: unit.x, y: unit.y };
    const target = nearestThreat(unit, foes, continuous);
    const spacing = crewStats[unit.id].ranged ? march.rangedSpacing : march.meleeSpacing;
    let destinationX = target ? target.x - spacing : rally;
    if (rank(unit.position) === 'back' && leaders.length) {
      const guide = leaders.reduce((nearest, lead) =>
        Math.abs(lead.lane - unit.lane) < Math.abs(nearest.lane - unit.lane) ? lead : nearest);
      destinationX = target
        ? Math.min(destinationX, guide.x - march.rankGap)
        : guide.x - march.rankGap;
    }
    const nextX = Math.max(unit.x, Math.min(origin + march.stopAt, destinationX));
    unit.x = approach(unit.x, nextX, seconds * (target ? march.pursuit : march.pace));
    const offset = target ? Math.max(-march.heldDepth, Math.min(march.heldDepth, target.y - unit.lane)) : 0;
    unit.y = approach(unit.y, unit.lane + offset, seconds * march.pursuitDepth);
    unit.walking = unit.x - unit.previous.x > .0001 || Math.abs(unit.y - unit.previous.y) > .0005;
    if (continuous) {
      unit.facing = unit.x - unit.previous.x > .0001 ? 1 : target ? facePoint(unit.facing, unit, target) : 1;
    }
  }
  for (const unit of units) {
    if (unit.hp > 0) continue;
    unit.previous = { x: unit.x, y: unit.y };
    unit.walking = false;
  }
}

export function inBasicReach(unit: Unit, foe: Point) {
  const ranged = crewStats[unit.id].ranged;
  return Math.abs(foe.x - unit.x) <= (ranged ? .57 : .185)
    && Math.abs(foe.y - unit.y) <= (ranged ? .62 : .54);
}
