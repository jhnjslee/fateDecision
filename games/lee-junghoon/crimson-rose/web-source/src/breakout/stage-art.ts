import prison from '../assets/breakout/tidegate.png';
import courtyard from '../assets/breakout/bastion.png';
import gate from '../assets/breakout/sunrise.png';
import { backdropFrame } from './viewport';
import { actorArt, type ActorFlash } from './actors';
import type { Area, CrewId, EnemyKind, Point } from '../game/breakout';

type Pen = CanvasRenderingContext2D;
type Pose = 'idle' | 'walk' | 'slash' | 'hurt' | 'death' | 'windup';
const scenery = {
  prison: { url: prison, floor: 496 / 809, flames: [.061, .191, .326, .676, .812, .94], fireY: .343 },
  courtyard: { url: courtyard, floor: 452 / 809, flames: [.105, .896], fireY: .345 },
  gate: { url: gate, floor: 477 / 809, flames: [.275, .725], fireY: .39 },
};

export function sprite(url: string): HTMLImageElement {
  const image = new Image();
  image.src = url;
  return image;
}

export function ellipse(ctx: Pen, x: number, y: number, w: number, h: number, color: string, edge?: string, stroke = 2) {
  ctx.beginPath();
  ctx.ellipse(x, y, Math.max(.1, w), Math.max(.1, h), 0, 0, Math.PI * 2);
  ctx.fillStyle = color;
  ctx.fill();
  if (edge) {
    ctx.lineWidth = stroke;
    ctx.strokeStyle = edge;
    ctx.stroke();
  }
}

export function light(ctx: Pen, p: Point, radius: number, tint: string, strength: number, flat = 1) {
  if (strength <= 0 || radius <= 0) return;
  ctx.save();
  ctx.translate(p.x, p.y);
  ctx.scale(1, flat);
  const g = ctx.createRadialGradient(0, 0, 0, 0, 0, radius);
  g.addColorStop(0, tint);
  g.addColorStop(1, tint + '00');
  ctx.fillStyle = g;
  ctx.globalAlpha *= Math.min(1, strength);
  ctx.globalCompositeOperation = 'lighter';
  ctx.fillRect(-radius, -radius, 2 * radius, 2 * radius);
  ctx.restore();
}

export function createArt() {
  const backdrops: Partial<Record<Area, HTMLImageElement>> = {};
  const paint = actorArt();

  // Register the horizon and lights against each original panorama. No separate
  // vertical scaling of architecture, floor, or reflections at any aspect ratio.
  function backdrop(ctx: Pen, area: Area, w: number, h: number, time: number, planning: boolean, reduced: boolean, wave: number, horizon = planning ? .54 : .56, progress?: number) {
    const scene = scenery[area];
    const image = backdrops[area] ??= sprite(scene.url);
    const t = reduced ? 0 : time;
    ctx.fillStyle = '#0b1222';
    ctx.fillRect(0, 0, w, h);
    if (!image.naturalWidth) return;
    const { width, height, x, y } = backdropFrame(w, h, image.naturalWidth, image.naturalHeight, scene.floor, horizon, progress);
    const shift = progress === undefined ? Math.max(0, -x) * (wave === 2 ? .34 : wave === 4 ? -.16 : 0) : 0;
    const edge = Math.floor(x + shift);
    ctx.drawImage(image, edge, Math.floor(y), Math.ceil(width) + 1, Math.ceil(height) + 1);
    const shade = ctx.createLinearGradient(0, 0, 0, h);
    shade.addColorStop(0, '#0306134a');
    shade.addColorStop(.48, '#08122622');
    shade.addColorStop(.65, '#0a102645');
    shade.addColorStop(1, '#090a1d7a');
    ctx.fillStyle = shade;
    ctx.fillRect(0, 0, w, h);
    for (const u of scene.flames) {
      const x = edge + u * width, cy = y + height * scene.fireY;
      const flicker = Math.sin(7 * t + 19 * u) * .06 + Math.sin(13 * t + u * 56) * .045;
      light(ctx, { x, y: cy }, Math.min(.23 * h, width * .087), '#ff8e38', .22 + flicker);
      light(ctx, { x, y: h * .75 }, h * .24, '#ff8737', .065 + flicker * .25, .27);
    }
    if (!reduced) {
      for (let i = 0; i < 36; i++) {
        const life = (t * .18 + i * .381966) % 1;
        const x = edge + width * scene.flames[i % scene.flames.length] + 15 * Math.sin(i * .57 + t * 3) * life;
        const cy = y + scene.fireY * height - life * h * .28;
        ctx.globalAlpha = Math.sin(life * Math.PI) * .64;
        ctx.fillStyle = i % 2 ? '#ffab5a' : '#ffffa2';
        ctx.fillRect(Math.round(x), Math.round(cy), 2, 3);
      }
      ctx.globalAlpha = 1;
    }
  }

  function foreground(ctx: Pen, _area: Area, w: number, h: number, _t: number) {
    const shade = ctx.createRadialGradient(w / 2, h * .58, h * .26, w / 2, h * .52, Math.max(w * .58, h * .76));
    shade.addColorStop(0, '#02051400');
    shade.addColorStop(.68, '#04071b10');
    shade.addColorStop(1, '#010313c0');
    ctx.fillStyle = shade;
    ctx.fillRect(0, 0, w, h);
  }

  function ally(ctx: Pen, crew: CrewId, p: Point, size: number,
    motion: 'idle' | 'run' | 'windup' | 'attack' | 'cast' | 'hit' | 'down', age: number, stride = false, facing: -1 | 1 = 1, flash?: ActorFlash) {
    const index = motion === 'idle' || stride && Math.floor(age * 8) % 2 === 0 ? 0 : motion === 'run' || motion === 'down' ? 1
      : motion === 'windup' || motion === 'hit' ? 2 : 3;
    const breath = motion === 'idle' ? Math.sin(age * 3 + size) * .009 : 0;
    paint(ctx, crew, index, p, size * (1 + breath), facing === -1, flash);
  }

  function foe(ctx: Pen, kind: EnemyKind, p: Point, size: number, pose: Pose, age: number, facing: -1 | 1 = -1, flash?: ActorFlash) {
    const walk = pose === 'walk' && kind !== 'jailer';
    const index = pose === 'death' || pose === 'hurt' ? 3 : pose === 'slash' ? 2
      : pose === 'windup' || (walk && Math.floor(age * 6) % 2 === 0) ? 1 : 0;
    paint(ctx, kind, index, p, size * (walk ? 1 + .025 * Math.sin(age * Math.PI * 6) : 1), facing === 1, flash);
  }

  function ready(area: Area) {
    const image = backdrops[area] ??= sprite(scenery[area].url);
    return Promise.all([image.decode(), paint.ready()]);
  }
  return { backdrop, foreground, ally, foe, ready };
}
