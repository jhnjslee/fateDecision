import type { CrewId } from '../game/breakout';
import type { CombatEvent } from '../game/grid-combat/combat';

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
