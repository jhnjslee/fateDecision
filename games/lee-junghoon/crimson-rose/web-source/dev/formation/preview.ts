import '../../src/style.css';
import '../../src/dungeon.css';
import '../../src/pirate-ui.css';
import '../../src/breakout/breakout.css';
import '../../src/breakout/combat.css';
import { createBattleHud } from '../../src/breakout/battle-hud';
import { createStage } from '../../src/breakout/stage';
import { battleView, hud } from '../../src/breakout/view';
import { bindViewport } from '../../src/breakout/viewport';
import { CREW_HP_BONUS, ENCOUNTERS, STARTING_HP } from '../../src/game/breakout/catalog';
import { advanceBattle, createBattle } from '../../src/game/breakout/combat';
import { snapshotEnemy, STEP_SECONDS } from '../../src/game/breakout/combat-state';
import type { BoardRow, BreakoutEvent, BreakoutSnapshot } from '../../src/game/breakout/types';
import { getTypographyPreview } from '../../src/typography/preview';
import { defaults } from '../../src/typography/settings';

if (!import.meta.env.DEV) throw new Error('Use the Vite development server for the formation preview.');

const query = new URLSearchParams(location.search);
function integer(name: string, min: number, max: number, fallback: number): number {
  const raw = query.get(name);
  const value = raw?.trim() ? Number(raw) : NaN;
  return Number.isInteger(value) && value >= min && value <= max ? value : fallback;
}

const count = integer('crew', 1, 4, 4);
const wave = integer('wave', 1, ENCOUNTERS.length, 5);
const seed = integer('seed', 0, 0xffffffff, 319);
const encounter = ENCOUNTERS[wave - 1];
const rawTime = query.get('at')?.trim();
const time = rawTime ? Number(rawTime) : NaN;
const fixed = Number.isFinite(time) && time >= 0;
const targetTime = Math.min(time, encounter.timeLimit);
const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
const standard: BoardRow[] = [
  { crewId: 'captain', slots: ['slash', 'powder', 'shot'] },
  { crewId: 'wanderer', slots: ['water', 'lightning', 'mist'] },
  { crewId: 'diva', slots: ['poison', 'ward', 'remedy'] },
  { crewId: 'giant', slots: ['anchor', 'cannon', 'grapeshot'] },
];
const board = standard.slice(0, count);
const crew = board.map(({ crewId }) => crewId);
const maxHp = STARTING_HP + (count - 1) * CREW_HP_BONUS;
const battle = createBattle(seed, wave, encounter, { maxHp, hp: maxHp, shield: 0 }, board, {});

function snapshot(): BreakoutSnapshot {
  return {
    phase: 'battle', seed, wave, encounter, time: battle.time, timeLimit: encounter.timeLimit,
    team: { ...battle.team }, restHeal: 0,
    enemies: battle.enemies.filter(enemy => enemy.hp > 0).map(enemy => snapshotEnemy(enemy, battle.time)),
    board, crew,
    rows: battle.rows.map(({ crewId, position, column, nextAt, cooldown, casts, chains, finishers, damage }) => ({
      crewId, position, column, nextAt, cooldown, casts, chains, finishers, damage,
    })),
    hand: [], cardLevels: {}, rewards: [], canStart: false, stats: { ...battle.stats },
    outcome: battle.result?.outcome ?? null, lastBattle: battle.result,
  };
}

const root = document.querySelector<HTMLElement>('#breakout')!;
const canvas = root.querySelector<HTMLCanvasElement>('.rb-stage')!;
const screen = root.querySelector<HTMLElement>('.rb-screen')!;
root.dataset.wave = String(wave);
root.dataset.crew = String(count);
root.dataset.reduced = String(reduced);
root.dataset.playback = 'loading';
root.style.setProperty('--crew-count', String(count));
getTypographyPreview().apply(defaults());
bindViewport(root)(count);

let state = snapshot();
screen.innerHTML = hud(state, 1) + battleView(state);
const battleHud = createBattleHud(screen, state, () => {});
for (const button of screen.querySelectorAll('button')) button.tabIndex = -1;

const stage = createStage(canvas);
const assets = await Promise.allSettled([document.fonts.ready, stage.ready(state.encounter.area)]);
root.dataset.assets = assets.every(asset => asset.status === 'fulfilled') ? 'ready' : 'fallback';
await new Promise<void>(resolve => requestAnimationFrame(() => resolve()));

function advance(seconds: number): BreakoutEvent[] {
  const events = advanceBattle(battle, seconds);
  state = snapshot();
  battleHud.refresh(state, events);
  root.dataset.time = state.time.toFixed(2);
  return events;
}

if (fixed) {
  const frames: { state: BreakoutSnapshot; events: BreakoutEvent[] }[] = [];
  const history = Math.ceil(1.5 / STEP_SECONDS);
  const steps = Math.floor((targetTime + 1e-8) / STEP_SECONDS);
  for (let step = 0; step < steps && !battle.result; step++) {
    const events = advance(STEP_SECONDS);
    frames.push({ state, events });
    if (frames.length > history) frames.shift();
  }
  for (const frame of frames) stage.draw(frame.state, frame.events, frame.state.time, STEP_SECONDS, reduced);
  stage.draw(state, [], state.time, 0, reduced);
  root.dataset.time = state.time.toFixed(2);
  root.dataset.playback = 'frozen';
} else {
  let previous = 0;
  function frame(now: number) {
    const delta = previous ? Math.min(.2, (now - previous) / 1000) : 0;
    previous = now;
    if (!document.hidden) {
      const events = advance(delta);
      stage.draw(state, events, state.time, delta, reduced);
    }
    if (battle.result) root.dataset.playback = 'complete';
    else requestAnimationFrame(frame);
  }
  root.dataset.playback = 'live';
  requestAnimationFrame(frame);
}

new ResizeObserver(() => {
  if (root.dataset.playback === 'live') return;
  requestAnimationFrame(() => stage.draw(state, [], state.time, .15, reduced));
}).observe(root);
