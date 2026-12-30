import { dungeonSceneFor } from '../dungeon-scenes';
import { chapterClip, drawChapterSprite, frameAt, warmChapterActor } from '../dungeon-chapter-sprites';
import { heroAnimation, heroBodyPixels, heroFrame, paintHero, warmHeroArt, type HeroMotion } from '../dungeon-hero-art';
import { drawPrisonActor } from '../dungeon-prison';
import type { Area, CrewId, EnemyKind, Point } from '../game/breakout';

type Pen = CanvasRenderingContext2D;
type Pose = 'idle' | 'walk' | 'slash' | 'hurt' | 'death';
const world = { prison: 0, courtyard: 1, gate: 2 };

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

function scratch(w: number, h: number): HTMLCanvasElement {
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  return canvas;
}

function drawSunshaft(ctx: Pen, x: number, w: number, h: number, color: string) {
  ctx.save();
  ctx.transform(1, 0, -.43, 1, x, 0);
  const shaft = ctx.createLinearGradient(0, 0, w, 0);
  for (const [at, alpha] of [[0,'00'],[.24,'15'],[.29,'05'],[.45,'23'],[.75,'0a'],[.82,'12'],[1,'00']] as const) {
    shaft.addColorStop(at, color + alpha);
  }
  ctx.globalCompositeOperation = 'screen';
  ctx.fillStyle = shaft;
  ctx.fillRect(0, 0, w, h);
  ctx.restore();
}

function ironChain(ctx: Pen, x: number, y: number, length: number, size: number, slope: number) {
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(slope);
  ctx.scale(size, size);
  for (let i = 0; i < length; i++) {
    const width = i % 2 ? 3 : 8;
    const v = i * 16;
    ctx.lineWidth = 6;
    ctx.strokeStyle = '#070612';
    ctx.strokeRect(-width, v, width * 2, 21);
    ctx.lineWidth = 2;
    ctx.strokeStyle = i % 2 ? '#252436' : '#3e3740';
    ctx.strokeRect(-width, v, width * 2, 20);
    ctx.fillStyle = '#754538';
    ctx.fillRect(width, v + 3, 2, 7);
  }
  ctx.restore();
}

export function createArt() {
  const backdrops = Object.keys(world).map((_, n) => sprite(dungeonSceneFor(n).backdrop.url));
  void warmChapterActor('swordsman');
  void warmChapterActor('harborGuard');
  for (const id of ['captain', 'wanderer', 'diva', 'giant'] as const) warmHeroArt(id);
  const hero = scratch(heroFrame.width * 2, heroFrame.height * 2);
  const brute = scratch(112, 104);
  const convict = scratch(112, 104);

  // Extend the ground plane between the wall and the foreground rails. This keeps
  // the boot line and the projected hit rings on the same part of the floor.
  function backdrop(ctx: Pen, area: Area, w: number, h: number, t: number, planning: boolean, reduced: boolean, wave: number) {
    const index = world[area];
    const scene = dungeonSceneFor(index);
    const image = backdrops[index];
    const clock = reduced ? 0 : t;
    const drift = Math.sin(clock * .105) * .031;
    const wall = Math.round(h * (planning ? .656 : .535));
    const rail = Math.ceil(h * .94);
    const mapW = Math.ceil(Math.max(w * 1.14, wall * 4.3));
    const left = Math.round(-(mapW - w) * ((wave === 2 ? .71 : .35) + drift));
    const mapX = (nx: number) => left + mapW * nx;
    const floor = scene.floor;
    ctx.fillStyle = '#0f1422';
    ctx.fillRect(-40, -40, w + 80, h + 80);
    if (image.naturalWidth) {
      const iw = image.naturalWidth, ih = image.naturalHeight;
      const sy = Math.round(floor.far * ih);
      const edge = Math.round((index === 0 ? .824 : floor.near) * ih);
      const mapH = Math.max(wall, Math.round(mapW / 3 * floor.far));
      ctx.drawImage(image, 0, 0, iw, sy, left, wall - mapH, mapW, mapH);
      ctx.drawImage(image, 0, sy, iw, edge - sy, left, wall, mapW, rail - wall);
      ctx.drawImage(image, 0, edge, iw, ih - edge, left, rail, mapW, Math.max(h - rail, mapW * .06));
      ctx.fillStyle = area === 'prison' ? '#050e233e' : '#070f244d';
      ctx.fillRect(0, 0, w, h);
      for (const [u, v] of scene.cinema?.lights ?? []) {
        const x = mapX(u);
        const y = wall - mapH * (1 - v / floor.far);
        const pulse = Math.sin(11 * clock + x) * .07 + Math.sin(4 * clock + x) * .06;
        light(ctx, { x, y }, h * .28, '#ff862c', .36 + pulse);
        light(ctx, { x, y }, h * .095, '#ffc959', .35 + pulse);
        light(ctx, { x, y: h * .79 }, h * .31, '#f99856', .16 + pulse * .3, .2);
      }
    }
    const fog = ctx.createLinearGradient(0, wall - h * .5, 0, h);
    fog.addColorStop(0, '#04132a15');
    fog.addColorStop(.67, area === 'prison' ? '#4588a64d' : '#80ceff55');
    fog.addColorStop(1, '#0906216b');
    ctx.fillStyle = fog;
    ctx.fillRect(0, 0, w, h);
    drawSunshaft(ctx, w * .2 + h * .24, h * .52, h, '#a3dfff');
    drawSunshaft(ctx, w * .71 + h * .22, h * .32, h, '#ffca87');
    light(ctx, { x: w * .22, y: h * .4 }, h * .83, '#44adff', .13);
    if (!reduced) {
      for (let i = 0; i < Math.min(110, w / 10); i++) {
        const z = (i * .73865) % 1;
        const x = (i * 357 + clock * (5 + 6 * z) + 8 * Math.sin(i + clock)) % w;
        const y = (1 - ((i * .427 + clock * (.04 + .06 * z)) % 1)) * h;
        const size = 1 + Math.floor(z * 2.3);
        ctx.fillStyle = i % 4 ? '#ffbd6a' : '#c7efff';
        ctx.globalAlpha = .17 + .5 * Math.pow(Math.cos(i * 2 + clock * 1.7), 2);
        ctx.fillRect(Math.round(x), Math.round(y), size, size);
      }
      ctx.globalAlpha = 1;
    }
  }

  function foreground(ctx: Pen, area: Area, w: number, h: number, t: number) {
    const shade = ctx.createRadialGradient(w / 2, h * .6, h * .22, w / 2, h * .5, Math.max(w * .61, h * .75));
    shade.addColorStop(0, '#02051400');
    shade.addColorStop(.7, '#04071b19');
    shade.addColorStop(1, '#010313cb');
    ctx.fillStyle = shade;
    ctx.fillRect(0, 0, w, h);
    if (area === 'prison') {
      const size = Math.max(.42, Math.min(1.5, h / 340));
      ironChain(ctx, -6, -5, 11, size, -.56 + Math.sin(t * .33) * .02);
      ironChain(ctx, w + 7, -5, 14, size * 1.3, .26 + Math.cos(t * .41) * .013);
    }
  }

  function ally(ctx: Pen, crew: CrewId, p: Point, height: number, motion: HeroMotion, age: number, combo: number) {
    const { x, y } = p;
    if (crew === 'captain') {
      const key = motion === 'down' ? 'down' : motion === 'hit' ? 'hurt' : motion === 'attack' ? `slash${Math.max(1, Math.min(3, combo))}`
        : motion === 'cast' ? 'combat' : 'idle';
      const clip = chapterClip('swordsman', key);
      if (clip) {
        drawChapterSprite(ctx, clip, frameAt(clip, age, motion === 'attack' ? 18 : clip.motion.fps), x, y, height / 69);
        return;
      }
    }
    const anim = heroAnimation(crew, motion);
    const frame = motion === 'idle' ? 0 : Math.min(anim.frames - 1, Math.floor(age * anim.frames * 2.5));
    paintHero(hero, crew, motion, frame, motion === 'hit' && age < .08);
    const scale = height / heroBodyPixels;
    const breath = motion === 'idle' ? Math.round(Math.sin(age * 3) * height * .012) : 0;
    ctx.drawImage(hero, x - heroFrame.x * scale, y - heroFrame.y * scale + breath, heroFrame.width * scale, heroFrame.height * scale);
  }

  function foe(ctx: Pen, kind: EnemyKind, p: Point, height: number, pose: Pose, age: number) {
    const { x, y } = p;
    if (kind === 'prisoner' || kind === 'jailer') {
      const boss = kind === 'jailer';
      const target = boss ? brute : convict;
      if (drawPrisonActor(target, boss ? 'elite' : 'recruit', pose, age, false)) {
        const k = height / (boss ? 83 : 76);
        ctx.drawImage(target, x - 56 * k, y - 101 * k, 112 * k, 104 * k);
      }
      return;
    }
    const clip = chapterClip('harborGuard', pose);
    if (!clip) return;
    const yStep = pose === 'walk' ? Math.floor(age * 10) % 2 : 0;
    drawChapterSprite(ctx, clip, frameAt(clip, age), x, y, height / 83);
    if (pose === 'death' || kind === 'guard') return;
    ctx.save();
    ctx.translate(x, y - height * .37 + yStep);
    ctx.scale(height / 44, height / 44);
    // Pixel silhouettes are part of the uniform. They stay legible even at 1x.
    if (kind === 'shield') {
      ctx.fillStyle = '#130f19'; ctx.fillRect(-18, -11, 16, 21); ctx.fillRect(-16, 10, 12, 2); ctx.fillRect(-13, 12, 6, 2);
      ctx.fillStyle = '#ffcd77'; ctx.fillRect(-17, -10, 14, 19); ctx.fillRect(-15, 9, 10, 2); ctx.fillRect(-12, 11, 4, 2);
      ctx.fillStyle = '#2e4469'; ctx.fillRect(-16, -8, 12, 16); ctx.fillRect(-14, 8, 8, 2);
      ctx.fillStyle = '#152238'; ctx.fillRect(-10, -8, 6, 16);
      ctx.fillStyle = '#fff3bf'; ctx.fillRect(-11, -5, 2, 11); ctx.fillRect(-14, -2, 8, 2);
    } else if (kind === 'archer') {
      ctx.fillStyle = '#241120'; ctx.fillRect(-26, -6, 29, 6); ctx.fillRect(-19, -12, 3, 18);
      ctx.fillStyle = '#9fb7cf'; ctx.fillRect(-25, -5, 18, 2); ctx.fillRect(-19, -11, 1, 15);
      ctx.fillStyle = '#d08742'; ctx.fillRect(-16, -3, 17, 2); ctx.fillRect(-20, -6, 4, 4);
      ctx.fillStyle = '#ffc55d'; ctx.fillRect(-24, -7, 5, 1);
    } else {
      ctx.fillStyle = '#2b0d1c'; ctx.fillRect(-31, -2, 42, 4);
      ctx.fillStyle = '#ddab6d'; ctx.fillRect(-31, -1, 42, 1);
      ctx.fillStyle = '#fff1c9'; ctx.fillRect(-34, -2, 10, 4); ctx.fillRect(-37, -1, 4, 2);
      ctx.fillStyle = '#ed3655'; ctx.fillRect(-23, -1, 3, 10); ctx.fillRect(-20, 3, 3, 8); ctx.fillRect(-7, -9, 14, 3);
    }
    ctx.restore();
  }

  return { backdrop, foreground, ally, foe };
}
