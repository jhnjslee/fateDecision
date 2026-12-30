import { drawChain } from '../dungeon-prison';
import { drawCanvasLabel } from '../typography';
import type { BreakoutEvent, BreakoutSnapshot, EnemyKind, EnemySnapshot, Point } from '../game/breakout';
import { createEffects, type Projection } from './effects';
import { createArt, ellipse, light } from './stage-art';

const sizes: Record<EnemyKind, number> = { guard: 64, archer: 57, charger: 70, shield: 72, prisoner: 62, jailer: 143 };
type Threat = Extract<BreakoutEvent, { type: 'telegraph' }>;
type Pose = { enemy: EnemySnapshot; born: number; hit: number; fallen: number };
type Damage = Point & { at: number; value: string; color: string; high: boolean; lane: number };
const patrols: EnemyKind[][] = [
  ['guard', 'prisoner', 'guard', 'archer'], ['shield', 'guard', 'archer', 'archer'],
  ['charger', 'guard', 'shield', 'charger'], ['shield', 'charger', 'archer', 'shield'], ['jailer', 'guard', 'guard'],
];

function warning(g: Projection, tell: Threat, boss: EnemySnapshot, t: number) {
  const { ctx, k } = g;
  const hand = g.project(boss, boss.id);
  const foot = g.victim(tell.to);
  const progress = Math.min(1, (t - tell.time) / (tell.endsAt - tell.time));
  ellipse(ctx, foot.x, foot.y, k * 99, k * 23, '#db102d57', '#ff8260', 3 * k);
  ellipse(ctx, foot.x, foot.y, k * 99 * (1 - progress), k * 23 * (1 - progress), '#ee573433', '#ffcf86', 2 * k);
  drawChain(ctx, { x: hand.x - k * 23, y: hand.y - k * 78 }, foot, .2 + progress * .6, true, k, 0, 0, hand);
}

export function createStage(canvas: HTMLCanvasElement) {
  const ctx = canvas.getContext('2d', { alpha: false })!;
  const art = createArt();
  const effects = createEffects();
  const actors = new Map<number, Pose>();
  let recent: BreakoutEvent[] = [];
  let numbers: Damage[] = [];
  let danger: Threat | undefined;
  let zoom = 0, focus = .5, tremor = 0;
  let width = 0, height = 0;
  let damageSize = 20, criticalSize = 28;
  function resize() {
    width = canvas.clientWidth; height = canvas.clientHeight;
    const ratio = Math.min(1.5, window.devicePixelRatio || 1, 2100 / width);
    canvas.width = Math.max(1, Math.round(width * ratio));
    canvas.height = Math.max(1, Math.round(height * ratio));
    const css = getComputedStyle(canvas);
    const size = (role: string) => parseFloat(css.getPropertyValue('--type-' + role + (height < 375 ? '-compact' : '-size')));
    damageSize = size('damage') || 18;
    criticalSize = size('critical') || 24;
  }
  const observer = new ResizeObserver(resize);
  observer.observe(canvas);

  function clear() {
    actors.clear(); recent = []; numbers = []; danger = undefined;
    zoom = tremor = 0; focus = .5;
  }

  function draw(state: BreakoutSnapshot, events: BreakoutEvent[], time: number, dt: number, reduced: boolean) {
    if (!width || !height) resize();
    if (!width || !height) return;
    const w = width, h = height;
    const planning = state.phase === 'planning';
    const k = Math.max(.49, Math.min(w / (planning ? 955 : 1090), h / (planning ? 284 : 436)));
    const now = state.time;
    const boss = state.enemies.find(e => e.kind === 'jailer');
    const muted = reduced || !!boss?.telegraph;
    const project = (p: Point, id?: number) => {
      const actor = id ? actors.get(id) : undefined;
      const offset = actor && actor.enemy.kind !== 'jailer' ? ((actor.enemy.id % 5) - 2) * k * 3.5 : 0;
      return { x: Math.round(w * (.067 + p.x * .89) + offset), y: Math.round(h * (.571 + p.y * .364)) };
    };
    const crew = (row: number) => {
      const extra = state.crew.length > 1;
      const posX = [extra ? .21 : .188, .112, .109];
      const posY = [extra ? .768 : .775, .644, .902];
      return { x: Math.round(w * (posX[row] ?? .17)), y: Math.round(h * (planning ? .785 + (posY[row] - .76) * .66 : posY[row])) };
    };
    const victim = (point: Point) => crew(state.rows.findIndex(r => Math.abs(r.position.y - point.y) < .03));
    const g: Projection = { ctx, k, muted, project, crew, victim };
    for (const enemy of state.enemies) {
      const actor = actors.get(enemy.id);
      if (actor) actor.enemy = enemy;
      else actors.set(enemy.id, { enemy, hit: -1, born: now, fallen: Infinity });
    }
    for (const event of events) {
      recent.push(event);
      const at = event.time;
      if (event.type === 'telegraph') danger = event;
      if (event.type === 'break') { danger = undefined; tremor = 1; }
      if ('hits' in event) {
        const high = event.type === 'impact' && event.chain === 3;
        for (const [n, hit] of event.hits.entries()) {
          const actor = actors.get(hit.enemyId);
          if (actor) { actor.hit = at; if (hit.defeated) actor.fallen = at; }
          if (n < (muted ? 1 : high ? 4 : 2) && event.type !== 'ailment') {
            numbers.push({ ...project(hit, hit.enemyId), at, value: String(hit.damage),
              color: high ? '#ffe17b' : '#fff9f0', high, lane: (hit.enemyId + n) % 4 });
          }
        }
        if (event.type === 'impact' && (event.healed || event.shield)) {
          numbers.push({ ...crew(event.row), at, value: '+' + (event.healed || event.shield), color: event.healed ? '#7bffa9' : '#88f4ff', high: false, lane: 1 });
        }
      }
      if (event.type === 'harm') {
        if (event.hpLost > 0) numbers.push({ ...victim(event.to), at, value: '−' + event.hpLost, color: '#ff7864', high: true, lane: event.enemyId % 3 });
        if (event.damage >= 25) tremor = 1;
      }
    }
    recent = recent.filter(e => now - e.time < 1.12);
    numbers = numbers.filter(p => now - p.at < .71).slice(-9);
    const impactful = recent.find(e => e.type === 'impact' && e.chain === 3 && (e.damage > 90 || !!e.synergy) && now - e.time < .43);
    const target = danger && boss?.telegraph ? .075 : impactful ? .045 : 0;
    zoom += ((reduced ? 0 : target) - zoom) * (1 - Math.exp(-dt * 9));
    if (impactful?.type === 'impact') focus += (impactful.to.x - focus) * Math.min(1, dt * 6);
    tremor = Math.max(0, tremor - dt * 4);
    ctx.setTransform(canvas.width / w, 0, 0, canvas.height / h, 0, 0);
    ctx.imageSmoothingEnabled = false;
    ctx.save();
    const vibration = reduced ? 0 : Math.sin(time * 96) * tremor * k * 4;
    ctx.translate(-zoom * w * (.27 + focus * .45) + vibration, -zoom * h * .73 + vibration * .45);
    ctx.scale(1 + zoom, 1 + zoom);
    art.backdrop(ctx, state.encounter.area, w, h, time, planning, reduced, state.wave);
    const planes: { z: number; paint(): void }[] = [];
    const shadow = (p: Point, size: number) => ellipse(ctx, p.x, p.y, size * .42, size * .086, '#090a1aaa');
    if (planning) {
      patrols[state.wave - 1].forEach((kind, i) => {
        const p = { x: w * [.69, .775, .81, .881][i], y: h * [.825, .753, .87, .793][i] };
        const scale = k * (kind === 'jailer' ? 1.07 : 1.17) * sizes[kind];
        planes.push({ z: p.y, paint() { shadow(p, scale); art.foe(ctx, kind, p, scale, 'idle', time + i); } });
      });
    }
    for (const [id, actor] of actors) {
      const { enemy: e, hit, born, fallen } = actor;
      const dead = fallen <= now;
      if (now - fallen >= .38 || (!dead && state.phase === 'planning')) { actors.delete(id); continue; }
      const p = project(e, id);
      const age = now - born;
      const boss = e.kind === 'jailer';
      const size = sizes[e.kind] * k * (.86 + e.y * .26);
      const knocked = e.action === 'stagger';
      const hurt = now - hit < .135;
      const striking = e.action === 'attack' || e.action === 'telegraph';
      p.x += Math.round((reduced ? 0 : Math.max(0, 1 - age * 4) ** 2 * .085 * w) + (hurt && !boss ? 5 * k : 0));
      planes.push({ z: p.y + (boss ? h * .12 : 0), paint() {
        ctx.save();
        if (dead) ctx.globalAlpha = Math.max(.05, 1 - (now - fallen) / .38);
        shadow(p, size);
        if (!dead && e.action === 'charge') ellipse(ctx, p.x, p.y, size * .55, size * .11, '#ff44003c', '#ff5a44');
        const pose = dead ? 'death' : knocked || hurt && !e.telegraph ? 'hurt' : striking ? 'slash'
          : e.action === 'advance' || e.action === 'charge' ? 'walk' : 'idle';
        const timer = dead ? now - fallen : knocked ? .16 : hurt ? now - hit : e.telegraph && danger
          ? Math.min(.73, (now - danger.time) * .44) : striking ? Math.max(0, .48 + now - e.actionUntil) : time + e.id;
        art.foe(ctx, e.kind, p, size, pose, timer);
        if (hurt) light(ctx, { x: p.x, y: p.y - size * .47 }, size * .56, '#ffae73', .56);
        if (!dead && !boss && (e.hp < e.maxHp || e.kind === 'shield' || e.kind === 'charger')) {
          const x = Math.round(p.x - size * .27), y = Math.round(p.y + 1);
          ctx.fillStyle = '#111024'; ctx.fillRect(x - 1, y - 1, size * .54 + 2, 4 * k + 2);
          ctx.fillStyle = e.statuses.poison ? '#cd8cff' : e.statuses.burn ? '#ffa746' : e.statuses.soak ? '#64dcff' : '#ee4b75';
          ctx.fillRect(x, y, size * .54 * e.hp / e.maxHp, Math.max(2, 3.5 * k));
        }
        if (knocked) for (let i = 0; i < 3; i++) {
          const a = i * 2.09 + time * 6;
          ctx.fillStyle = '#ffe851';
          ctx.fillRect(p.x + Math.cos(a) * size * .24, p.y - size + Math.sin(a) * 5, 4 * k, 4 * k);
        }
        ctx.restore();
      } });
    }
    const latest = [...recent].reverse();
    state.crew.forEach((id, row) => {
      const p = crew(row);
      const size = (id === 'captain' ? 92 : id === 'giant' ? 87 : 77) * (planning ? 1.1 : 1) * k;
      const trigger = latest.find(e => (e.type === 'cast' || e.type === 'basic') && e.row === row && now - e.time <= .38);
      const hurt = recent.find(e => e.type === 'harm' && e.hpLost && victim(e.to).y === p.y && now - e.time < .15);
      const attacking = trigger?.type === 'basic' || trigger?.type === 'cast' && ['slash', 'shot', 'hook', 'anchor'].includes(trigger.cardId);
      const pose = state.team.hp <= 0 ? 'down' : trigger ? attacking ? 'attack' : 'cast' : hurt ? 'hit' : 'idle';
      planes.push({ z: p.y, paint() {
        shadow(p, size);
        light(ctx, p, size * .78, '#86e9ff', trigger ? .4 : .16, .31);
        const age = trigger ? now - trigger.time : hurt ? now - hurt.time : time;
        art.ally(ctx, id, p, size, pose, age, trigger?.type === 'cast' ? trigger.chain : 1);
        if (state.team.shield > 0) ellipse(ctx, p.x, p.y - size * .45, size * .42, size * .55, '#3995ea0d', '#6feaff91', k * 1.5);
      } });
    });
    planes.sort((a, b) => a.z - b.z).forEach(item => item.paint());
    for (const event of recent) effects.draw(g, event, now - event.time);
    art.foreground(ctx, state.encounter.area, w, h, reduced ? 0 : time);
    for (const pop of numbers) {
      const lift = (now - pop.at) / .71;
      ctx.globalAlpha = Math.max(0, Math.min(1, 3 - lift * 3));
      ctx.textAlign = 'center';
      drawCanvasLabel(ctx, 'stage', pop.value, Math.min(w - 24, pop.x + (pop.lane - 1.5) * k * 14),
        Math.max(45, pop.y - k * (64 + pop.lane * 15 + lift * 41)), {
          size: Math.min(pop.high ? criticalSize : damageSize, Math.max(13, (pop.high ? 26 : 19) * k)),
          color: pop.color, stroke: '#170b17', width: Math.max(2, 4 * k),
        });
    }
    ctx.globalAlpha = 1;
    if (boss?.telegraph && danger) warning(g, danger, boss, now);
    ctx.restore();
  }

  return { clear, draw };
}
