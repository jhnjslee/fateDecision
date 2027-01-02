import { distribute, enemyHeight, followMarch, formation, heights, marchFraming, projectField } from './formation';
import { cameraFrame } from './viewport';
import { drawChain } from '../dungeon-prison';
import { actorMotion, BASIC_CONTACT, foeMotion, marchingActorMotion } from './motion';
import type { BreakoutEvent, BreakoutSnapshot, EnemyKind, EnemySnapshot, Point } from '../game/breakout';
import { createEffects, type Projection } from './effects';
import { createArt, ellipse, light } from './stage-art';

type Threat = Extract<BreakoutEvent, { type: 'telegraph' }>;
type Harm = Extract<BreakoutEvent, { type: 'harm' }>;
type Pose = { enemy: EnemySnapshot; born: number; hit: number; fallen: number; point: Point; facing: -1 | 1 };
type Damage = Point & { at: number; value: string; color: string; high: boolean; lane: number };
const patrols: EnemyKind[][] = [
  ['guard', 'prisoner', 'guard', 'archer'], ['shield', 'guard', 'archer', 'archer'],
  ['charger', 'guard', 'shield', 'charger'], ['shield', 'charger', 'archer', 'shield'], ['jailer', 'guard', 'guard'],
];

function warning(g: Projection, tell: Threat, boss: EnemySnapshot, t: number, facing: -1 | 1) {
  const { ctx, k } = g;
  const hand = g.project(boss, boss.id);
  const foot = g.victim(tell.to, tell.targetRow);
  const progress = Math.min(1, (t - tell.time) / (tell.endsAt - tell.time));
  const grip = { x: hand.x + facing * 23 * k, y: hand.y - k * 116 };
  ellipse(ctx, foot.x, foot.y, k * 99, k * 23, '#db102d57', '#ff8260', 3 * k);
  ellipse(ctx, foot.x, foot.y, k * 99 * (1 - progress), k * 23 * (1 - progress), '#ee573433', '#ffcf86', 2 * k);
  if (progress > .78) {
    drawChain(ctx, grip, foot, .4 + (progress - .78) / .22 * .4, true, k, 0, 0, hand);
  } else {
    ctx.save();
    ctx.setLineDash([k * 5, k * 6]); ctx.lineWidth = 1.4 * k; ctx.strokeStyle = '#ff885fba';
    ctx.beginPath(); ctx.moveTo(grip.x, grip.y); ctx.lineTo(foot.x, foot.y);
    ctx.stroke(); ctx.restore();
  }
}

export interface StageParty {
  steadyEngagement?: boolean;
  courseEnd?: number;
  foeFacings?: ReadonlyMap<number, -1 | 1>;
  members: { hp: number; maxHp: number; shield: number; point: Point; walking: boolean; facing?: -1 | 1 }[];
}

export function createStage(canvas: HTMLCanvasElement, rail?: HTMLElement) {
  const ctx = canvas.getContext('2d', { alpha: false })!;
  const art = createArt();
  const effects = createEffects();
  const actors = new Map<number, Pose>();
  let recent: BreakoutEvent[] = [];
  let numbers: Damage[] = [];
  let danger: Threat | undefined;
  let zoom = 0, focus = .5, tremor = 0, offset = 0, railRight = 0;
  let frame: ReturnType<typeof cameraFrame> | undefined;
  let damageSize = 20, criticalSize = 28, font = 'Galmuri11';
  let baseColor = '#fff9f0', highColor = '#ffe079';
  const observer = new ResizeObserver(() => { frame = undefined; });
  observer.observe(canvas);

  function begin(planning: boolean) {
    if (!frame) {
      const width = canvas.clientWidth, height = canvas.clientHeight;
      if (!width || !height) return;
      frame = cameraFrame(width, height, planning, window.devicePixelRatio);
      railRight = rail ? rail.offsetLeft + rail.offsetWidth : 0;
      canvas.width = frame.pixelWidth;
      canvas.height = frame.pixelHeight;
      const css = getComputedStyle(canvas);
      const size = (role: string) => parseFloat(css.getPropertyValue('--type-' + role + (height < 375 ? '-compact' : '-size')));
      damageSize = (size('damage') || 18) / frame.scale;
      criticalSize = (size('critical') || 24) / frame.scale;
      font = css.fontFamily;
      baseColor = css.getPropertyValue('--type-color-damage').trim() || '#fff9f0';
      highColor = css.getPropertyValue('--type-color-critical').trim() || '#ffe079';
      numbers = [];
    }
    ctx.setTransform(canvas.width / frame.w, 0, 0, canvas.height / frame.h, 0, 0);
    ctx.globalAlpha = 1;
    ctx.globalCompositeOperation = 'source-over';
    ctx.imageSmoothingEnabled = false;
    return frame;
  }

  function tableau(state: BreakoutSnapshot, time: number, reduced: boolean) {
    const camera = begin(false);
    if (!camera) return;
    const { w, h } = camera;
    art.backdrop(ctx, state.encounter.area, w, h, time, false, reduced, state.wave);
    art.foreground(ctx, state.encounter.area, w, h, reduced ? 0 : time);
  }

  function clear() {
    frame = undefined;
    actors.clear(); recent = []; numbers = []; danger = undefined;
    zoom = tremor = offset = 0; focus = .5;
  }

  function draw(state: BreakoutSnapshot, events: BreakoutEvent[], time: number, dt: number, reduced: boolean, tail = 0, party?: StageParty) {
    const planning = state.phase === 'planning';
    const resized = !frame;
    const camera = begin(planning);
    if (!camera) return;
    const { w, h, left, span } = camera;
    const courseEnd = party?.courseEnd;
    if (party && courseEnd) offset = followMarch(offset, party.members, dt);
    const framing = party && marchFraming(camera, h * camera.scale, courseEnd ? { offset, railRight } : undefined);
    const shift = framing ? framing.shift : 0;
    const toScreen = (point: Point): Point => ({ x: Math.round(point.x - shift), y: Math.round(point.y) });
    const k = framing ? framing.size : planning ? Math.min(1.75, Math.max(1.44, w / 1410)) : Math.min(2.52, Math.max(1.94, w / 1050));
    const now = state.time + tail;
    const boss = state.enemies.find(e => e.kind === 'jailer');
    const muted = reduced || !!boss?.telegraph;
    const projection = framing ? framing.project : projectField;
    const stable = party?.steadyEngagement === true;
    const feet = stable ? new Map(state.enemies.map(enemy => [enemy.id, projection(camera, enemy)]))
      : distribute(state.enemies, camera, k, projection, framing ? framing.bounds : undefined, !!party);
    for (const enemy of state.enemies) {
      const actor = actors.get(enemy.id);
      const point = feet.get(enemy.id)!;
      if (actor) {
        actor.enemy = enemy;
        actor.facing = party?.foeFacings?.get(enemy.id) ?? -1;
        const factor = Math.min(1, 1 - Math.exp(-dt * 23));
        if (resized || Math.abs(actor.point.x - point.x) + Math.abs(actor.point.y - point.y) > k * 260) actor.point = point;
        else {
          actor.point.x += (point.x - actor.point.x) * factor;
          actor.point.y += (point.y - actor.point.y) * factor;
        }
      } else actors.set(enemy.id, { enemy, point, hit: -1, born: now, fallen: Infinity,
        facing: party?.foeFacings?.get(enemy.id) ?? -1 });
    }
    const anchors = party ? party.members.map(({ point }) => toScreen(projection(camera, point))) : formation(state.crew, camera, planning);
    const project = (p: Point, id?: number) => {
      const foot = id ? actors.get(id)?.point : undefined;
      return courseEnd ? toScreen(foot ?? projection(camera, p)) : foot ? toScreen(foot) : projection(camera, p);
    };
    recent = [...recent.filter(e => now - e.time < (party && e.type === 'telegraph' ? 3 : 1.12)), ...events];
    const latest = [...recent].reverse();
    const motions = state.crew.map((id, row) => {
      const member = party?.members[row];
      return member ? marchingActorMotion(row, anchors[row], latest, now, member.walking, !member.hp, member.facing)
        : actorMotion(row, id, anchors[row], latest, project, now, k, reduced, state.team.hp <= 0);
    });
    const crew = (row: number) => motions[row]?.feet ?? anchors[0];
    const targetRow = (point: Point, row?: number) => row ?? state.rows.findIndex(r => Math.abs(r.position.y - point.y) < .03);
    const victim = (point: Point, row?: number) => crew(targetRow(point, row));
    const g: Projection = { ctx, k, muted, reduced, project, crew, victim, skillViewport: party ? { w, h } : undefined };
    const worldLabel = (point: Point): Point => ({ x: point.x + shift, y: point.y });
    for (const event of events) {
      const at = event.time + (event.type === 'basic' ? BASIC_CONTACT : 0);
      if (event.type === 'telegraph') danger = event;
      if (event.type === 'break') { danger = undefined; tremor = 1; }
      if ('hits' in event) {
        const high = event.type === 'impact' && event.chain === 3;
        for (const [n, hit] of event.hits.entries()) {
          const actor = actors.get(hit.enemyId);
          if (actor && (event.type !== 'ailment' || hit.defeated)) actor.hit = at;
          if (actor && hit.defeated) actor.fallen = at;
          if (n < (muted ? 1 : high ? 3 : 2) && event.type !== 'ailment') {
            numbers.push({ ...worldLabel(project(hit, hit.enemyId)), at, value: String(hit.damage),
              color: high ? highColor : baseColor, high, lane: (hit.enemyId + n) % 4 });
          }
        }
        if (event.type === 'impact' && (event.healed || event.shield))
          numbers.push({ ...worldLabel(crew(event.targetRow ?? event.row)), at, value: '+' + (event.healed || event.shield),
            color: event.healed ? '#7bffa9' : '#88f4ff', high: false, lane: 1 });
      }
      if (event.type === 'harm') {
        if (event.hpLost > 0) numbers.push({ ...worldLabel(victim(event.to, event.targetRow)), at, value: '−' + event.hpLost, color: '#ff7864', high: true, lane: event.enemyId % 3 });
        else if (event.absorbed > 0) numbers.push({ ...worldLabel(victim(event.to, event.targetRow)), at, value: String(event.absorbed),
          color: '#a2eaff', high: false, lane: 1 });
        if (event.damage >= 25) tremor = 1;
      }
    }
    numbers = numbers.filter(p => now - p.at < .71).slice(-9);
    const impactful = recent.find(e => e.type === 'impact' && e.chain === 3 && e.damage > 120 && now - e.time < .43);
    const target = danger && boss?.telegraph ? .038 : impactful ? .042 : tremor ? .06 : 0;
    zoom += ((reduced ? 0 : target) - zoom) * (1 - Math.exp(-dt * 9));
    if (impactful?.type === 'impact') {
      const targetX = Math.max(.1, Math.min(.9, project(impactful.to).x / w));
      focus += (targetX - focus) * Math.min(1, dt * 6);
    }
    tremor = Math.max(0, tremor - dt * 4);
    ctx.save();
    const vibration = reduced ? 0 : Math.sin(time * 96) * tremor * k * 4;
    ctx.translate(-zoom * w * (.27 + focus * .45) + vibration, -zoom * h * .73 + vibration * .45);
    ctx.scale(1 + zoom, 1 + zoom);
    art.backdrop(ctx, state.encounter.area, w, h, time, planning, reduced, state.wave, framing ? framing.horizon : undefined, courseEnd ? offset / courseEnd : undefined);
    const planes: { z: number; paint(): void }[] = [];
    const shadow = (p: Point, size: number) => ellipse(ctx, p.x, p.y, size * .42, size * .086, '#090a1aaa');
    if (planning) {
      patrols[state.wave - 1].forEach((kind, i) => {
        const p = { x: left + span * [.644, .739, .81, .88][i], y: h * [.825, .702, .87, .738][i] };
        const scale = k * (kind === 'jailer' ? 1.02 : 1.22) * heights[kind];
        planes.push({ z: p.y, paint() { shadow(p, scale); art.foe(ctx, kind, p, scale, 'idle', time + i); } });
      });
    }
    for (const [id, actor] of actors) {
      const { enemy: e, hit, born, fallen, facing } = actor;
      const dead = fallen <= now;
      if (now - fallen >= .38 || (!dead && state.phase === 'planning')) { actors.delete(id); continue; }
      const grounded = project(e, id);
      const p = stable ? grounded : foeMotion(e, grounded, anchors[state.rows.reduce((nearest, r, index) =>
        Math.abs(e.y - r.position.y) < Math.abs(e.y - state.rows[nearest].position.y) ? index : nearest, 0)], now, k, facing);
      const age = now - born;
      const boss = e.kind === 'jailer';
      const size = enemyHeight(e.kind, !!party) * k * (.88 + e.y * .22);
      const knocked = e.action === 'stagger';
      const ageHit = now - hit;
      const impact = latest.find((ev): ev is Extract<BreakoutEvent, { type: 'impact' }> =>
        ev.type === 'impact' && ev.time === hit && ev.hits.some(h => h.enemyId === id));
      const electric = impact?.cardId === 'lightning';
      const hurt = ageHit >= 0 && ageHit < (electric ? .235 : .19);
      const flash = party && hurt && ageHit < .13 ? {
        color: electric ? '#adf0ff' : '#ffe0b8', alpha: (1 - ageHit / .13) * (reduced ? .18 : .48),
      } : undefined;
      if (ageHit >= 0 && ageHit < .29 && !boss && !reduced) {
        const push = impact?.cardId === 'hook' ? -7 : impact?.cardId === 'water' ? (stable ? 0 : 16) : impact?.chain === 3 ? 19 : 6;
        const direction = impact ? Math.sign(impact.to.x - impact.from.x) || 1 : -facing;
        p.x += Math.round(k * Math.sin(Math.PI * (ageHit / .29) ** .62) * push * direction);
        if (electric && hurt) p.x += Math.round(Math.cos(ageHit * 140) * k * 3);
      }
      const striking = e.action === 'attack';
      p.x -= facing * Math.round(reduced || stable ? 0 : Math.max(0, 1 - age * 4) ** 2 * .045 * span);
      planes.push({ z: p.y, paint() {
        ctx.save();
        if (dead) ctx.globalAlpha = Math.max(.05, Math.min(1, (.38 - (now - fallen)) / .12));
        shadow(p, size);
        if (!dead && e.action === 'charge') ellipse(ctx, p.x, p.y, size * .55, size * .11, '#ff44003c', '#ff5a44');
        const pose = dead ? 'death' : e.telegraph || (e.bossSkillAt !== null && e.bossSkillAt - now < 1.2 && !knocked && !striking) ? 'windup' : knocked || hurt && !boss ? 'hurt' : striking ? 'slash'
          : e.action === 'advance' || e.action === 'charge' ? 'walk' : e.action === 'ready' && e.actionUntil > now ? 'windup' : 'idle';
        const timer = dead ? now - fallen : knocked ? .16 : hurt ? now - hit : e.telegraph && danger
          ? Math.min(.73, (now - danger.time) * .44) : striking ? Math.max(0, .48 + now - e.actionUntil) : time + e.id;
        art.foe(ctx, e.kind, p, size, pose, timer, facing, flash);
        if (hurt && !muted) light(ctx, { x: p.x, y: p.y - size * .47 }, size * .52, electric ? '#8bdcff' : '#ffae73', electric ? .55 : .32);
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
    state.crew.forEach((id, row) => {
      const m = motions[row], p = m.feet;
      const depth = framing ? .91 + .16 * party!.members[row].point.y : 1;
      const size = heights[id] * (planning ? 1.07 : 1) * k * depth;
      const harm = latest.find((event): event is Harm => event.type === 'harm' && event.hpLost > 0
        && targetRow(event.to, event.targetRow) === row && event.time <= now);
      const ageHit = harm ? now - harm.time : Infinity;
      const hurt = ageHit < .21;
      const pose = hurt && (party || m.action === 'idle') ? 'hit' : m.action;
      planes.push({ z: p.y, paint() {
        ctx.save();
        shadow(p, size);
        const facing = m.facing ?? 1;
        const side = harm ? Math.sign(harm.from.x - harm.to.x) || facing : facing;
        const recoil = hurt && !reduced ? Math.sin(Math.PI * (ageHit / .21) ** .56) * k * (harm!.damage >= 25 ? 15 : 8) : 0;
        const pos = { x: p.x - side * recoil, y: p.y - m.lift };
        if (pose === 'run' && !party && !muted) {
          const sign = pos.x > anchors[row].x ? -1 : 1;
          for (let i = 0; i < 4; i++) {
            ctx.fillStyle = i % 2 ? '#d3efffaa' : '#e6506499';
            ctx.fillRect(pos.x + sign * k * (18 + i * 6), pos.y - size * (.13 + i * .15), sign * k * (26 + i * 5), 2 * k);
          }
        }
        if (m.strong && pose === 'windup' && !muted) light(ctx, p, size * .76, '#ffbd76', .33, .32);
        const member = party?.members[row];
        const down = member?.hp === 0;
        const flash = party && ageHit < .15 ? { color: '#ff967e', alpha: (1 - ageHit / .15) * (reduced ? .18 : .49) } : undefined;
        if (down) {
          const fall = reduced ? 1 : Math.min(1, ageHit / .25);
          ctx.save();
          ctx.translate(p.x - side * size * fall * .24, p.y - size * fall * .22);
          ctx.rotate(-side * 1.34 * fall);
          art.ally(ctx, id, { x: 0, y: 0 }, size, 'hit', 0, false, facing, flash);
          ctx.restore();
        } else art.ally(ctx, id, pos, size, pose, planning ? time : m.age, !!party && pose === 'run' && !reduced, facing, flash);
        if (member && !down) {
          const width = size * .63, x = p.x - width * .5;
          ctx.fillStyle = '#0e1723';
          ctx.fillRect(x - 1, p.y + 1, width + 2, 5 * k);
          ctx.fillStyle = '#94e9c1';
          ctx.fillRect(x, p.y + 2, width * member.hp / member.maxHp, 3.2 * k);
        }
        if ((member?.shield ?? state.team.shield) > 0) ellipse(ctx, p.x, p.y - size * .45, size * .42, size * .55, '#3995ea0d', '#6feaff91', k * 1.5);
        ctx.restore();
      } });
    });
    planes.sort((a, b) => a.z - b.z).forEach(item => item.paint());
    for (const event of recent) effects.draw(g, event, now - event.time);
    if (party) {
      for (const foe of state.enemies) {
        if (!foe.telegraph || foe.kind === 'jailer') continue;
        const tell = latest.find((event): event is Threat => event.type === 'telegraph' && event.enemyId === foe.id);
        if (!tell) continue;
        const from = project(foe, foe.id), to = victim(tell.to, tell.targetRow);
        ellipse(ctx, to.x, to.y, 62 * k, 15 * k, '#b61a3044', '#ff966d', 2 * k);
        ctx.save();
        ctx.strokeStyle = '#ffa78c'; ctx.lineWidth = k; ctx.setLineDash([5 * k, 4 * k]);
        ctx.beginPath(); ctx.moveTo(from.x, from.y - 24 * k); ctx.lineTo(to.x, to.y); ctx.stroke(); ctx.restore();
      }
    }
    art.foreground(ctx, state.encounter.area, w, h, reduced ? 0 : time);
    // New hits take precedence. Reuse a free space above the target rather
    // than covering another number or the jailer's warning with a minor hit.
    const labels: Point[] = [];
    ctx.textAlign = 'center'; ctx.lineJoin = 'round';
    for (const pop of [...numbers].reverse()) {
      const lift = (now - pop.at) / .71;
      if (lift < 0) continue;
      const min = 12 / camera.scale;
      const size = Math.round(Math.max(min, Math.min(pop.high ? criticalSize : damageSize, (pop.high ? 24 : 18) * k)));
      const screenX = pop.x - shift;
      if (courseEnd && (screenX < railRight / camera.scale || screenX > w)) continue;
      const atBoss = boss && Math.abs(screenX - project(boss, boss.id).x) < k * 72;
      const x = Math.max(50, Math.min(w - 50, screenX + (atBoss ? 83 : 0) * k + (pop.lane - 1.5) * k * 8));
      let y = pop.y - k * ((atBoss ? 97 : 69) + lift * 42);
      for (let attempt = 0; attempt < 3; attempt++) {
        if (!labels.some(p => Math.abs(x - p.x) < size * 2.4 && Math.abs(y - p.y) < size * 1.1)) break;
        y -= size * 1.15;
      }
      if ((boss?.telegraph && atBoss && labels.length >= 1) || y < h * .28 || labels.some(p => Math.abs(x - p.x) < size * 2 && Math.abs(y - p.y) < size)) continue;
      labels.push({ x, y });
      ctx.globalAlpha = Math.max(0, Math.min(1, 3 - lift * 3));
      ctx.font = '700 ' + size + 'px ' + font;
      ctx.strokeStyle = '#0c091a'; ctx.lineWidth = Math.max(3, size * .17);
      ctx.fillStyle = pop.color;
      ctx.strokeText(pop.value, x, y); ctx.fillText(pop.value, x, y);
    }
    ctx.globalAlpha = 1;
    if (boss?.telegraph && danger) warning(g, danger, boss, now, actors.get(boss.id)?.facing ?? -1);
    ctx.restore();
  }

  const ready = (area: BreakoutSnapshot['encounter']['area']) => Promise.all([art.ready(area), effects.ready()]);
  return { clear, draw, tableau, ready, dispose: () => observer.disconnect() };
}
