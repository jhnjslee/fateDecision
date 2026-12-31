import type { BreakoutEvent, CardId, CrewId } from '../game/breakout';
import type { CombatEvent } from '../game/grid-combat/combat';
import type { DungeonCue } from '../dungeon-sound';
import { BASIC_CONTACT } from '../breakout/motion';

export type SkillEvent = Extract<CombatEvent, { type: 'skill' }>;
const priority = (event: SkillEvent) => event.recipe ? 2 : event.id === 'basic' ? 0 : 1;

export function actionAt(event: SkillEvent | undefined, time: number) {
  const duration = event?.recipe ? 1.55 : event?.id === 'basic' ? .48 : 1.1;
  return event && time - event.time < duration ? event : undefined;
}

export function trackActions(actions: Map<CrewId, SkillEvent>, events: readonly CombatEvent[]) {
  for (const event of events) {
    if (event.type !== 'skill') continue;
    const current = actionAt(actions.get(event.crew), event.time);
    if (!current || priority(event) >= priority(current)) actions.set(event.crew, event);
  }
}

export interface BattleBeat { time: number; cue: DungeonCue; priority: number }
const skillHits: Record<CardId, DungeonCue> = {
  slash: 'steelHit', shot: 'pistol', anchor: 'hammerHit', powder: 'powderCrack', cannon: 'cannon',
  water: 'water', lightning: 'lightning', ward: 'shield', remedy: 'heal', hook: 'guardClang',
  mist: 'wind', poison: 'shadow', grapeshot: 'pistol',
};
const comboHits = { rush: 'rushCut', diagonal: 'crossCut', bloom: 'roseBurst' } as const;

export function combatBeats(events: readonly BreakoutEvent[]): BattleBeat[] {
  const beats: BattleBeat[] = [];
  for (const event of events) {
    const time = event.time;
    switch (event.type) {
      case 'basic':
        beats.push({ time, cue: event.style === 'strike' ? 'deckSwing' : 'deckBolt', priority: 0 });
        if (event.hits.length) beats.push({ time: time + BASIC_CONTACT,
          cue: event.style === 'strike' ? 'steelHit' : 'boltHit', priority: 1 });
        break;
      case 'cast':
        if (event.chain === 3 || event.cardId === 'slash' || event.cardId === 'anchor')
          beats.push({ time, cue: 'deckSwing', priority: 1 });
        break;
      case 'impact':
        if (event.hits.length || event.healed || event.shield) {
          const cue = event.visualCombo ? comboHits[event.visualCombo] : skillHits[event.cardId];
          beats.push({ time, cue, priority: event.visualCombo ? 4 : 2 });
        }
        break;
      case 'harm':
        beats.push({
          time, priority: event.kind === 'jailer' && event.damage >= 25 ? 4 : 3,
          cue: event.absorbed && !event.hpLost ? 'guardClang' : event.kind === 'jailer' && event.damage >= 25 ? 'chainSlam'
            : event.kind === 'charger' ? 'hammerHit' : 'crewHit',
        });
        break;
      case 'telegraph': beats.push({ time, cue: 'ironTell', priority: 3 }); break;
    }
  }
  return beats;
}
