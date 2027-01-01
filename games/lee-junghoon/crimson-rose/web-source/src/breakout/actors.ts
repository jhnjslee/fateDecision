import party from '../assets/breakout/crew.png';
import guard from '../assets/breakout/guards.png';
import boss from '../assets/breakout/warden.png';
import type { CrewId, EnemyKind, Point } from '../game/breakout';

// Trim rectangles and ground pivots in original sheet pixels. Weapon tips and
// raised arms must not change the apparent height or move the supporting foot.
type Cut = readonly [number, number, number, number, number, number];
interface Strip {
  sheet: string;
  body: number;
  poses: readonly [Cut, Cut, Cut, Cut];
}
const strips: Record<CrewId | EnemyKind, Strip> = {
  captain: { sheet: party, body: 275, poses: [
    [10,9,284,296,151,288], [329,17,588,296,451,285], [647,0,881,296,755,284], [940,19,1254,296,1081,286],
  ] },
  wanderer: { sheet: party, body: 291, poses: [
    [39,300,275,616,150,608], [313,307,615,616,442,606], [635,297,894,616,757,608], [938,326,1254,616,1074,605],
  ] },
  diva: { sheet: party, body: 302, poses: [
    [27,619,275,940,155,929], [323,622,593,940,448,925], [625,619,880,940,760,930], [945,618,1230,940,1080,932],
  ] },
  giant: { sheet: party, body: 288, poses: [
    [25,944,291,1247,145,1236], [291,949,593,1247,463,1238], [603,944,866,1247,750,1238], [872,966,1254,1247,1024,1237],
  ] },
  guard: { sheet: guard, body: 282, poses: [
    [8,1,272,305,145,297], [312,5,588,303,434,291], [590,20,940,304,809,295], [969,18,1254,306,1095,296],
  ] },
  shield: { sheet: guard, body: 292, poses: [
    [18,309,264,619,143,611], [308,308,590,619,430,612], [612,313,945,619,798,610], [970,319,1233,619,1091,609],
  ] },
  archer: { sheet: guard, body: 288, poses: [
    [10,624,286,937,149,925], [294,624,600,937,439,924], [606,625,937,937,780,926], [944,624,1254,937,1090,923],
  ] },
  charger: { sheet: guard, body: 286, poses: [
    [0,941,272,1254,151,1240], [291,941,583,1254,433,1234], [586,941,945,1254,815,1233], [951,941,1254,1254,1110,1239],
  ] },
  jailer: { sheet: boss, body: 370, poses: [
    [0,37,440,443,240,427], [455,0,879,440,641,429], [874,99,1336,445,1166,424], [1337,119,1774,441,1559,425],
  ] },
  prisoner: { sheet: boss, body: 376, poses: [
    [63,475,354,887,202,872], [498,485,826,887,634,874], [873,504,1313,887,1115,873], [1352,496,1774,887,1517,875],
  ] },
};

export function standingSprite(id: CrewId | 'guard', index: PoseIndex = 0): string {
  const { sheet, poses } = strips[id];
  const [left, top, right, bottom] = poses[index];
  const width = right - left, height = bottom - top;
  const columns = 1254 / width * 100, rows = 1254 / height * 100;
  return `background-image:url('${sheet}');aspect-ratio:${width}/${height};background-size:${columns}% ${rows}%;background-position:${left / (1254 - width) * 100}% ${top / (1254 - height) * 100}%`;
}

export type PoseIndex = 0 | 1 | 2 | 3;
type Actor = keyof typeof strips;
export type ActorFlash = { color: string; alpha: number };
type Prepared = { frame: HTMLCanvasElement; dx: number; dy: number; density: number; masks: Map<string, HTMLCanvasElement> };

function flashMask(sprite: Prepared, color: string) {
  const cached = sprite.masks.get(color);
  if (cached) return cached;
  const mask = document.createElement('canvas');
  mask.width = sprite.frame.width;
  mask.height = sprite.frame.height;
  const ctx = mask.getContext('2d')!;
  ctx.drawImage(sprite.frame, 0, 0);
  ctx.globalCompositeOperation = 'source-in';
  ctx.fillStyle = color;
  ctx.fillRect(0, 0, mask.width, mask.height);
  sprite.masks.set(color, mask);
  return mask;
}
export function actorArt() {
  const images = new Map<string, HTMLImageElement>();
  const cache = new Map<string, Prepared>();
  for (const source of [party, guard, boss]) {
    const image = new Image();
    image.src = source;
    images.set(source, image);
  }

  function prepare(id: Actor, index: PoseIndex): Prepared | undefined {
    const key = id + index;
    if (cache.has(key)) return cache.get(key);
    const strip = strips[id], image = images.get(strip.sheet)!;
    if (!image.complete || !image.naturalWidth) return;
    const [left, top, right, bottom, footX, footY] = strip.poses[index];
    // Downsample once into an authored sprite grid. All subsequent scale and
    // camera operations use nearest-neighbour sampling on this grid.
    const density = id === 'jailer' ? 150 : strip.sheet === party ? 104 : 74;
    const ratio = density / strip.body;
    const frame = document.createElement('canvas');
    frame.width = Math.round((right - left) * ratio);
    frame.height = Math.round((bottom - top) * ratio);
    const pen = frame.getContext('2d')!;
    pen.imageSmoothingQuality = 'high';
    pen.drawImage(image, left, top, right - left, bottom - top, 0, 0, frame.width, frame.height);
    const prepared: Prepared = { frame, dx: (left - footX) * ratio, dy: (top - footY) * ratio, density, masks: new Map() };
    cache.set(key, prepared);
    return prepared;
  }

  const paint = (ctx: CanvasRenderingContext2D, id: Actor, index: PoseIndex, p: Point, height: number, mirror = false, flash?: ActorFlash) => {
    const sprite = prepare(id, index);
    if (!sprite) return;
    const { frame, dx, dy, density } = sprite;
    const k = height / density;
    if (mirror || flash) ctx.save();
    if (mirror) {
      ctx.translate(Math.round(p.x), 0);
      ctx.scale(-1, 1);
    }
    const x = Math.round((mirror ? 0 : p.x) + dx * k), y = Math.round(p.y + dy * k);
    const width = Math.round(frame.width * k), heightPx = Math.round(frame.height * k);
    ctx.drawImage(frame, x, y, width, heightPx);
    if (flash) {
      ctx.globalAlpha *= flash.alpha;
      ctx.drawImage(flashMask(sprite, flash.color), x, y, width, heightPx);
    }
    if (mirror || flash) ctx.restore();
  };
  return Object.assign(paint, { ready: () => Promise.all([...images.values()].map(image => image.decode())) });
}
