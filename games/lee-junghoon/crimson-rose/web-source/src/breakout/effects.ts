import { BASIC_CONTACT } from './motion';
import { drawChain } from '../dungeon-prison';
import type { BreakoutEvent, CardId, Point } from '../game/breakout';
import { ellipse, light, sprite } from './stage-art';

const files = import.meta.glob<string>('../assets/breakout/fx/*.png', { eager: true, query: '?url', import: 'default' });
// The pivots are relative to the caster's or target's feet, not the image centre.
// Values from the PixelFX renders: frame width, height, columns, count, pivot x/y.
const atlas = {
  slash: [136, 104, 4, 16, 44, 92], burst: [300, 240, 5, 21, 150, 196],
  ground: [288, 208, 4, 16, 144, 164], spark: [136, 80, 3, 10, 44, 64],
  ward: [148, 104, 4, 14, 40, 88], water: [224, 104, 4, 20, 112, 86],
  lightning: [240, 264, 5, 20, 120, 228], poison: [184, 116, 4, 16, 92, 100],
  mist: [140, 120, 4, 15, 70, 106], remedy: [256, 136, 4, 18, 128, 104],
  muzzle: [160, 88, 3, 11, 44, 82],
} as const;
type Fx = keyof typeof atlas;
type Pen = CanvasRenderingContext2D;
type EventOf<K extends BreakoutEvent['type']> = Extract<BreakoutEvent, { type: K }>;
type Cast = EventOf<'cast'>;
type Impact = EventOf<'impact'>;
const colors: Record<CardId, string> = {
  slash: '#ff496e', shot: '#ffde84', hook: '#94ebff', powder: '#ff8930',
  water: '#32d6ff', lightning: '#fbe757', mist: '#97ebff', poison: '#dc67ff',
  remedy: '#61ff89', ward: '#76e6ff', anchor: '#ceedff', cannon: '#ff6034', grapeshot: '#ffb252',
};
const above = (p: Point, amount: number): Point => ({ x: p.x, y: p.y - amount });

function line(ctx: Pen, a: Point, b: Point, color: string, size: number) {
  ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y);
  ctx.lineWidth = size; ctx.strokeStyle = color; ctx.stroke();
}

function streak(ctx: Pen, from: Point, to: Point, color: string, size: number) {
  line(ctx, from, to, color + '44', size * 3.5);
  line(ctx, from, to, color, size);
  line(ctx, from, to, '#fffde5', size * .47);
}

function bladeArc(ctx: Pen, point: Point, direction: number, size: number, age: number, color: string, reverse = false) {
  if (age < 0 || age >= .21) return;
  const t = age / .21, hand = reverse ? -1 : 1;
  ctx.save();
  ctx.globalAlpha *= (1 - t) ** 1.3;
  ctx.translate(point.x, point.y);
  ctx.scale(direction, hand);
  ctx.beginPath();
  ctx.moveTo(-.83 * size, -.54 * size);
  ctx.quadraticCurveTo(.42 * size, (-.86 + t * .32) * size, .78 * size, .12 * size);
  ctx.quadraticCurveTo(.51 * size, -.32 * size, -.83 * size, -.54 * size);
  ctx.fillStyle = color;
  ctx.fill();
  ctx.beginPath();
  ctx.moveTo(-.68 * size, -.54 * size);
  ctx.quadraticCurveTo(.45 * size, -.69 * size, .77 * size, .11 * size);
  ctx.lineWidth = Math.max(1.3, size * .028);
  ctx.strokeStyle = '#fff0d7';
  ctx.stroke();
  ctx.restore();
}

function contact(g: Projection, point: Point, direction: number, age: number, color: string, strong = false) {
  if (age < 0 || age >= .29) return;
  const { ctx, k, reduced, muted } = g;
  const t = age / .29;
  const reach = k * (strong ? 54 : 30);
  const count = reduced ? 3 : strong && !muted ? 11 : 6;
  ctx.save();
  ctx.globalAlpha *= 1 - t;
  ctx.lineCap = 'square';
  const center = above(point, 31 * k);
  for (let i = 0; i < count; i++) {
    const angle = (i - (count - 1) / 2) * .29;
    const dx = direction * Math.cos(angle) * reach * (.66 + i % 3 * .19);
    const dy = Math.sin(angle) * reach - k * 6;
    const to = { x: center.x + dx * (.16 + t), y: center.y + dy * t + t * t * 17 * k };
    const from = { x: to.x - dx * (1 - t) * .36, y: to.y - dy * (1 - t) * .36 };
    line(ctx, from, to, i % 3 === 0 ? '#fff4df' : color, k * (i % 2 ? 2.2 : 1.4));
  }
  if (strong) {
    const radius = (13 + 48 * t) * k;
    ellipse(ctx, point.x, point.y, radius, radius * .26, color + '16', color, k * 1.3);
  }
  ctx.restore();
}

function path(a: Point, b: Point, t: number, lift = 0): Point {
  return { x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t - Math.sin(t * Math.PI) * lift };
}

function pull(ctx: Pen, a: Point, b: Point, scale: number) {
  const distance = Math.hypot(b.x - a.x, b.y - a.y);
  ctx.save();
  ctx.translate(a.x, a.y);
  ctx.rotate(Math.atan2(b.y - a.y, b.x - a.x));
  ctx.scale(scale, scale);
  for (let x = 0; x < distance / scale; x += 9) {
    ctx.fillStyle = '#162237'; ctx.fillRect(x, -3, 10, 6);
    ctx.fillStyle = '#95b4cb'; ctx.fillRect(x, -2, 9, 4);
    ctx.fillStyle = '#304f73'; ctx.fillRect(x + 1, -1, 7, 2);
    ctx.fillStyle = '#ebffff'; ctx.fillRect(x + 5, -1, 7, 2);
  }
  ctx.restore();
}

function bolts(ctx: Pen, a: Point, b: Point, k: number, age: number) {
  let last = a;
  for (let i = 1; i <= 6; ++i) {
    const dest = path(a, b, i / 6);
    if (i !== 6) dest.y += k * Math.sin(i * 4.9 + Math.floor(age * 20)) * 19;
    streak(ctx, last, dest, '#8ff5ff', k * 3);
    last = dest;
  }
}

export interface Projection {
  ctx: Pen;
  k: number;
  muted: boolean;
  reduced?: boolean;
  skillViewport?: { w: number; h: number };
  project(p: Point, enemyId?: number): Point;
  crew(row: number): Point;
  victim(point: Point, row?: number): Point;
}

export function createEffects() {
  const images = new Map<Fx, HTMLImageElement>();
  for (const key of Object.keys(atlas) as Fx[]) images.set(key, sprite(files['../assets/breakout/fx/' + key + '.png']));

  function fx(ctx: Pen, name: Fx, phase: number, p: Point, k: number, mirror = false) {
    const image = images.get(name);
    if (!image?.naturalWidth || phase < 0 || phase >= 1) return;
    const [w, h, columns, count, x, y] = atlas[name];
    const index = Math.floor(phase * count);
    if (mirror || name === 'lightning') ctx.save();
    if (name === 'lightning') ctx.globalCompositeOperation = 'screen';
    if (mirror) { ctx.translate(Math.round(p.x), 0); ctx.scale(-1, 1); }
    ctx.drawImage(image, index % columns * w, Math.floor(index / columns) * h, w, h,
      Math.round((mirror ? 0 : p.x) - x * k), Math.round(p.y - y * k), Math.round(w * k), Math.round(h * k));
    if (mirror || name === 'lightning') ctx.restore();
  }

  function skillFx(g: Projection, name: Fx, phase: number, point: Point, size: number, mirror = false) {
    if (!g.skillViewport) {
      fx(g.ctx, name, phase, point, size, mirror);
      return;
    }
    const [width, height] = atlas[name];
    const { w, h } = g.skillViewport;
    const scale = Math.max(size, Math.min(size * 3, w * .57 / width, h * .73 / height));
    fx(g.ctx, name, phase, point, scale, mirror);
  }

  function windup(g: Projection, cast: Cast, age: number) {
    const { ctx, k, muted } = g;
    const id = cast.cardId, color = colors[id], elapsed = age / (cast.endsAt - cast.time);
    if (elapsed < 0 || elapsed > 1) return;
    const strong = cast.chain === 3;
    const from = above(g.crew(cast.row), k * 56);
    const local = id === 'ward' || id === 'remedy';
    const to = local ? g.crew(cast.row) : g.project(cast.to, cast.targetIds[0]);
    const chest = above(to, k * 30);
    const mirror = cast.to.x < cast.from.x;
    const size = (strong ? 1.4 : 1) * k;
    const radius = (1.8 - elapsed) * size * 46;
    ellipse(ctx, to.x, to.y, radius, radius * .24, color + '15', color + 'cc', Math.max(1, size * 1.7));
    light(ctx, from, size * 69, color, .38);
    if (strong && !muted) {
      for (let i = 0; i < 8; i++) {
        const a = Math.PI * i / 4 + elapsed * 1.4;
        const r = (1 - elapsed) * size * 78;
        const x = chest.x + r * Math.cos(a), y = chest.y + r * Math.sin(a) * .62;
        ctx.fillStyle = color; ctx.fillRect(x, y, 4 * k, 4 * k);
      }
    }
    if (id === 'powder' || id === 'cannon' || id === 'poison') {
      const p = path(from, chest, elapsed, (id === 'cannon' ? 20 : 100) * k);
      const tail = path(from, chest, Math.max(0, elapsed - .15), (id === 'cannon' ? 20 : 100) * k);
      streak(ctx, tail, p, color, k * (g.skillViewport ? 6 : 3));
      const projectileRadius = size * (g.skillViewport ? 14 : 6);
      ellipse(ctx, p.x, p.y, projectileRadius, projectileRadius, '#211829', color);
      if (id === 'cannon') skillFx(g, 'muzzle', elapsed * .85, above(from, -34 * k), size, mirror);
    } else if (id === 'hook') {
      pull(ctx, from, path(from, chest, elapsed), size * (g.skillViewport ? 1.8 : 1));
    } else if (id === 'anchor') {
      const drop = above(chest, (1 - elapsed ** 2) * k * 150);
      pull(ctx, above(drop, 115 * k), drop, size);
      line(ctx, { x: drop.x - 15 * size, y: drop.y - 18 * size }, { x: drop.x + 15 * size, y: drop.y - 18 * size }, '#baf4ff', size * 6);
      ctx.beginPath(); ctx.arc(drop.x, drop.y - 9 * size, 24 * size, .28, 2.86);
      ctx.strokeStyle = '#bed7ee'; ctx.lineWidth = size * 7; ctx.stroke();
    } else if (id === 'lightning') {
      skillFx(g, 'lightning', elapsed * .28, to, size * 1.45);
    } else if (id === 'water' || id === 'mist') {
      const wave = path(g.crew(cast.row), to, elapsed);
      skillFx(g, id, .08 + elapsed * .27, wave, size * .9, mirror);
    } else if (!local && id !== 'slash') {
      const origin = from;
      const pos = path(origin, chest, elapsed);
      streak(ctx, path(origin, chest, Math.max(0, elapsed - .18)), pos, color, k * 2);
    }
  }

  function impact(g: Projection, event: Impact, age: number) {
    const { ctx, k, muted, project, crew } = g;
    const id = event.cardId;
    const from = above(crew(event.row), k * 54);
    const to = id === 'ward' || id === 'remedy' ? crew(event.targetRow ?? event.row) : project(event.to, id === 'shot' ? undefined : event.targetIds[0]);
    const chest = above(to, k * 32);
    const mirror = event.to.x < event.from.x, direction = mirror ? -1 : 1;
    const strong = event.chain === 3;
    const amp = strong ? 1.33 : event.synergy ? 1.12 : .91;
    const scale = k * amp * (muted ? .83 : 1);
    const color = colors[id];
    ctx.save();
    if (muted) ctx.globalAlpha *= .52;
    if (!muted && (strong || event.synergy)) light(ctx, chest, scale * 95, color, .32 - age * 1.3);
    if (strong && age < .36) {
      const radius = k * (28 + age * 315);
      ctx.save();
      ctx.globalAlpha *= 1 - age / .36;
      ellipse(ctx, to.x, to.y, radius, radius * .22, color + '1a', color, k * 2);
      ctx.restore();
    }
    if (event.visualCombo === 'bloom') {
      for (const [index, hit] of event.hits.entries()) {
        const t = (age - index * .045) / .61;
        if (t < 0 || t > 1) continue;
        const spot = project(hit, hit.enemyId);
        ellipse(ctx, spot.x, spot.y, k * (22 + t * 46), k * (6 + t * 11), '#c51f581f', '#ff97b3', k);
        skillFx(g, 'slash', t, { x: spot.x, y: spot.y - 22 * k }, k * 1.33, hit.x < event.from.x);
        if (index < 4) contact(g, spot, hit.x < event.from.x ? -1 : 1, age - index * .045, '#ff83ad', true);
      }
      ctx.restore();
      return;
    }
    if (event.visualCombo === 'diagonal') {
      for (const hit of event.hits) {
        const spot = project(hit, hit.enemyId);
        skillFx(g, 'slash', age / .46, { x: spot.x, y: spot.y - 27 * k }, k * 1.27, hit.x < event.from.x);
        bladeArc(ctx, above(spot, 32 * k), direction, k * 60, age - .065, '#c88cff', true);
      }
    }
    if (g.skillViewport && event.hits.length) {
      contact(g, to, direction, age, color, strong || id === 'anchor' || id === 'cannon');
      if (event.visualCombo === 'rush') {
        bladeArc(ctx, above(to, 28 * k), direction, 75 * k, age, '#ff7894');
        bladeArc(ctx, above(to, 39 * k), direction, 56 * k, age - .085, '#ffbd84', true);
      }
    }
    switch (id) {
      case 'slash': {
        const origin = { x: to.x - direction * 42 * scale, y: to.y + 6 * scale };
        skillFx(g, 'slash', .13 + age / .39, origin, 1.54 * scale, mirror);
        if (age < .13) streak(ctx, { x: to.x - direction * 57 * scale, y: to.y + 3 }, { x: to.x + direction * 48 * scale, y: to.y - 73 * scale }, color, k * 3);
        break;
      }
      case 'powder':
      case 'cannon':
        skillFx(g, 'burst', .08 + age / (id === 'cannon' ? .8 : .59), to, scale * (id === 'cannon' ? 1.15 : 1));
        if (id === 'cannon' && !muted) skillFx(g, 'ground', age / .45, to, scale * .8);
        break;
      case 'hook':
        if (age < .21) {
          pull(ctx, from, chest, scale * (g.skillViewport ? 1.8 : 1));
          if (!muted) for (const hit of event.hits.slice(0, 4)) pull(ctx, chest, above(project(hit, hit.enemyId), k * 23), k * .77);
        }
        skillFx(g, 'spark', age / .31, to, scale * 1.4);
        break;
      case 'shot':
      case 'grapeshot':
        skillFx(g, 'muzzle', age / .24, above(from, -35 * k), scale, mirror);
        if (age < .18) {
          ctx.globalAlpha *= 1 - age / .18;
          if (id === 'shot') {
            streak(ctx, from, above(project(event.handoff), 32 * k), '#ffd279', 5 * scale);
          } else {
            for (const hit of event.hits.slice(0, muted ? 3 : 6)) streak(ctx, from, above(project(hit, hit.enemyId), 31 * k), '#ff9a5a', 2.4 * scale);
          }
        }
        break;
      case 'water':
        skillFx(g, 'water', .31 + age / .77, { x: to.x + direction * (age - .15) * 90 * k, y: to.y }, scale * 1.4, mirror);
        break;
      case 'mist': skillFx(g, 'mist', age / .68, to, scale * 1.66); break;
      case 'poison': skillFx(g, 'poison', .06 + age / .72, to, scale * 1.46); break;
      case 'lightning': {
        skillFx(g, 'lightning', .28 + age / .68, to, scale * 1.45);
        let last = chest;
        for (const [i, hit] of event.hits.entries()) {
          const point = above(project(hit, hit.enemyId), 33 * k);
          if (age > i * .02 && age < i * .02 + .14) bolts(ctx, last, point, k, age);
          last = point;
        }
        break;
      }
      case 'remedy': skillFx(g, 'remedy', .07 + age / .7, to, scale * 1.1); break;
      case 'ward': {
        const shield = { x: to.x + 8 * k, y: to.y };
        if (g.skillViewport) ctx.globalAlpha *= .78;
        fx(ctx, 'ward', age / .51, shield, scale * (g.skillViewport ? 1.78 : 1.29));
        break;
      }
      case 'anchor': skillFx(g, 'ground', .07 + age / .56, to, scale); break;
    }
    if (!muted && id !== 'shot' && id !== 'grapeshot' && age < .2 && event.hits.length) {
      for (const hit of event.hits.slice(0, 3)) fx(ctx, 'spark', age / .2, above(project(hit, hit.enemyId), 9 * k), k * .61);
    }
    ctx.restore();
  }

  function draw(g: Projection, event: BreakoutEvent, age: number) {
    const { ctx, k, project } = g;
    if (age < 0) return;
    switch (event.type) {
      case 'cast': windup(g, event, age); break;
      case 'impact': impact(g, event, age); break;
      case 'basic': {
        if (age > BASIC_CONTACT + (g.skillViewport ? .29 : .19)) break;
        const point = project(event.to, event.hits[0]?.enemyId);
        const flight = age / BASIC_CONTACT;
        const contactAge = age - BASIC_CONTACT;
        const direction = event.to.x < event.from.x ? -1 : 1;
        if (event.style === 'projectile' && flight < 1) {
          const from = above(g.crew(event.row), k * 48), to = above(point, k * 28);
          const color = event.crewId === 'diva' ? '#ffafc5' : '#84e6ff';
          const head = path(from, to, flight);
          streak(ctx, path(from, to, Math.max(0, flight - .20)), head, color, k * (g.skillViewport ? 3 : 1.7));
          if (g.skillViewport) ellipse(ctx, head.x, head.y, k * 4, k * 3, '#e9fdff', color, k);
        }
        if (g.skillViewport) {
          const color = event.style === 'strike' ? '#ffc477' : event.crewId === 'diva' ? '#ffafc5' : '#84e6ff';
          if (event.style === 'strike') bladeArc(ctx, above(point, 35 * k), direction, k * (event.crewId === 'giant' ? 61 : 45), contactAge, color);
          contact(g, point, direction, contactAge, color);
        }
        fx(ctx, 'spark', contactAge / .19, above(point, k * 13), k * (g.skillViewport ? 1.06 : .58));
        break;
      }
      case 'break': {
        const pos = project(event.position, event.enemyId);
        fx(ctx, 'ground', age / .66, pos, k * 1.4);
        if (!g.muted && age < .58) {
          ctx.save();
          ctx.globalAlpha = Math.min(1, 2 - age * 3.45);
          for (let n = -3; n <= 3; ++n) {
            ctx.save();
            ctx.translate(pos.x + n * age * k * 88, pos.y - k * (70 + age * (220 + n * 18) - 645 * age * age));
            ctx.rotate(n * .57 + 9 * age);
            ctx.lineWidth = 3 * k; ctx.strokeStyle = '#c2f6ff';
            ctx.strokeRect(-4 * k, -8 * k, 8 * k, 16 * k);
            ctx.restore();
          }
          ctx.restore();
        }
        break;
      }
      case 'harm': {
        if (age > .46) break;
        const dest = g.victim(event.to, event.targetRow);
        const p = project(event.from, event.enemyId);
        const end = above(dest, 38 * k);
        const blocked = !event.hpLost && event.absorbed > 0;
        const heavy = event.kind === 'jailer' && event.damage >= 25;
        const direction = event.to.x < event.from.x ? -1 : 1;
        if (g.skillViewport) {
          const color = blocked ? '#8be4ff' : heavy ? '#ff6142' : '#ff9772';
          contact(g, dest, direction, age, color, blocked || heavy || event.kind === 'charger');
          if (!heavy && event.kind !== 'archer') bladeArc(ctx, end, direction, k * (event.kind === 'charger' ? 64 : 40), age, color);
          if (blocked && age < .22) {
            const t = age / .22, radius = k * (24 + t * 12);
            ctx.save();
            ctx.globalAlpha *= 1 - t;
            ellipse(ctx, end.x, end.y, radius, radius * 1.25, '#4bafdb32', '#a3f0ff', 2 * k);
            ctx.restore();
          }
        }
        if (age < .11) {
          if (event.kind === 'archer') streak(ctx, above(p, 25 * k), end, '#ff7777', k * 2);
          if (event.kind === 'charger') streak(ctx, above(p, 21 * k), end, '#ff523a', 3 * k);
        }
        if (heavy) {
          drawChain(ctx, above(p, 76 * k), dest, .8 + age, true, k, 0, 0, p);
          if (g.skillViewport) {
            ctx.save();
            ctx.globalAlpha *= .72;
            skillFx(g, 'ground', age / .48, dest, k * .86);
            ctx.restore();
          } else fx(ctx, 'ground', age / .48, dest, k);
        } else if (!blocked) fx(ctx, 'spark', age / .22, above(dest, 17 * k), k * (g.skillViewport ? 1.18 : .78));
        break;
      }
    }
  }
  return { draw, ready: () => Promise.all([...images.values()].map(image => image.decode())) };
}
