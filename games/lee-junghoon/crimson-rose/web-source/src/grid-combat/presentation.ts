import type { BreakoutEvent, BreakoutSnapshot, CrewId, EnemySnapshot } from '../game/breakout';
import { crewStats, type Stage } from '../game/grid-combat/catalog';
import { STEP, type CombatEvent, type Fight } from '../game/grid-combat/combat';
import { waveOrigin } from '../game/grid-combat/march';
import type { StageParty } from '../breakout/stage';

export function scene(fight: Fight, stageNumber: number): { state: BreakoutSnapshot; party: StageParty } {
  const enemies: EnemySnapshot[] = fight.foes.map(foe => ({
    id: foe.id, kind: foe.kind, x: foe.x, y: foe.y, hp: foe.hp, maxHp: foe.maxHp, armor: foe.armor,
    action: foe.stunned > fight.time ? 'stagger' : foe.warning ? 'telegraph' : foe.swinging > fight.time ? 'attack'
      : !fight.steadyEngagement || foe.walking ? 'advance' : 'ready',
    actionUntil: foe.warning?.until ?? Math.max(foe.stunned, foe.swinging),
    bossSkillAt: !fight.steadyEngagement || foe.kind === 'jailer' ? foe.nextAt : null,
    statuses: { burn: (foe.status.burn?.until ?? 0) > fight.time ? foe.status.burn!.until : undefined,
      poison: (foe.status.bleed?.until ?? 0) > fight.time ? foe.status.bleed!.until : undefined },
    telegraph: foe.warning ? { endsAt: foe.warning.until, remaining: 1, maximum: 1 } : null,
  }));
  const progress = Math.min(1, Math.max(0, fight.carry / STEP));
  const party: StageParty = {
    steadyEngagement: fight.steadyEngagement,
    courseEnd: fight.continuous ? waveOrigin(fight.stage.waves.length - 1) + .31 : undefined,
    foeFacings: new Map(fight.foes.map(foe => [foe.id, foe.facing])),
    members: fight.units.map(unit => ({
      hp: unit.hp, maxHp: unit.maxHp, shield: unit.shield, walking: unit.walking, facing: unit.facing,
      point: { x: unit.previous.x + (unit.x - unit.previous.x) * progress,
        y: unit.previous.y + (unit.y - unit.previous.y) * progress },
    })),
  };
  const state: BreakoutSnapshot = {
    phase: 'battle', seed: 0, wave: stageNumber + 1, encounter: {
      id: 'entrance', name: fight.stage.name, area: fight.stage.area, minSeconds: 0, timeLimit: fight.stage.duration,
    },
    time: fight.time, timeLimit: fight.stage.duration, restHeal: 0, enemies,
    team: {
      hp: fight.units.reduce((total, unit) => total + unit.hp, 0), maxHp: fight.units.reduce((total, unit) => total + unit.maxHp, 0), shield: 0,
    },
    board: [], crew: fight.units.map(unit => unit.id), hand: [], cardLevels: {}, rewards: [], canStart: false,
    rows: fight.units.map((unit, row) => ({ crewId: unit.id, position: party.members[row].point, column: unit.slot, nextAt: unit.nextAt,
      cooldown: fight.timing.cycle / 9, casts: 0, chains: 0, finishers: 0, damage: unit.damage })),
    stats: { spawned: fight.serial, defeated: fight.kills, damage: 0, damageTaken: 0, absorbed: 0, healed: 0, chains: 0,
      finishers: 0, synergies: 0, breaks: 0 },
    outcome: fight.outcome === 'win' ? 'victory' : fight.outcome === 'loss' ? 'defeat' : null, lastBattle: null,
  };
  return { state, party };
}

export function renderEvents(fight: Fight, events: CombatEvent[]): BreakoutEvent[] {
  const indexOf = (id: CrewId) => fight.units.findIndex(unit => unit.id === id);
  const point = (id: CrewId) => {
    const { x, y } = fight.units[indexOf(id)];
    return { x, y };
  };
  const result: BreakoutEvent[] = [];
  for (const event of events) {
    const { time } = event;
    if (event.type === 'skill') {
      if (!event.hits.length && event.id !== 'remedy' && event.id !== 'ward') continue;
      const row = indexOf(event.crew);
      const from = point(event.crew);
      if (event.id === 'basic') {
        result.push({ type: 'basic', time, row, crewId: event.crew, from, to: event.to, hits: event.hits,
          style: crewStats[event.crew].ranged ? 'projectile' : 'strike' });
        continue;
      }
      const core = {
        time, cardId: event.effect, row, column: event.slot ?? 0, chain: event.recipe ? 3 : 1, from, to: event.to,
        targetIds: event.hits.map(hit => hit.enemyId), synergy: null, resonance: 0, visualCombo: event.recipe,
      };
      result.push({ ...core, type: 'cast', endsAt: time + .13 });
      result.push({ ...core, type: 'impact', time: time + .13, handoff: event.to, hits: event.hits, healed: event.healed,
        shield: event.shield, targetRow: event.ally ? indexOf(event.ally) : undefined,
        damage: event.hits.reduce((sum, hit) => sum + hit.damage, 0) });
    } else if (event.type === 'harm') {
      result.push({ type: 'harm', time, enemyId: event.enemy, kind: event.kind, from: event.from, to: point(event.target), targetRow: indexOf(event.target),
        damage: event.damage + event.absorbed, hpLost: event.damage, absorbed: event.absorbed });
    } else if (event.type === 'warning') {
      result.push({ type: 'telegraph', time, enemyId: event.enemy, from: event.from, to: point(event.target), targetRow: indexOf(event.target), endsAt: event.until, maximum: 1 });
    } else if (event.type === 'interrupt') {
      if (event.kind === 'jailer') result.push({ type: 'break', time, enemyId: event.enemy, position: event.to, endsAt: time + 1.15 });
    } else if (event.type === 'tick') {
      result.push({ time, type: 'ailment', status: event.status === 'bleed' ? 'poison' : 'burn', hits: event.hits });
    }
  }
  return result;
}

export function displayTime(time: number) {
  return Number(time.toFixed(2)).toString();
}

export function stageLabel(stage: Stage) {
  return `${stage.name} · ${stage.waves.length} 웨이브`;
}
