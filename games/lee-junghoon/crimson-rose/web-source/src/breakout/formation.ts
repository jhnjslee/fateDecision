import type { CrewId, EnemyKind, EnemySnapshot, Point } from '../game/breakout';
import type { cameraFrame } from './viewport';

type Viewport = ReturnType<typeof cameraFrame>;
export const heights: Record<EnemyKind | CrewId, number> = {
  captain: 103, giant: 112, wanderer: 95, diva: 93, guard: 58, archer: 56, charger: 63,
  shield: 69, prisoner: 61, jailer: 145,
};
const marchingEnemyHeights: Record<EnemyKind, number> = {
  guard: 96, archer: 94, charger: 105, shield: 104, prisoner: 101, jailer: 145,
};

export function enemyHeight(kind: EnemyKind, marching: boolean) {
  return marching ? marchingEnemyHeights[kind] : heights[kind];
}

// These slots are visual only. Card row indices and the targeting routines in
// the simulation always refer to the same crew, even when facing is reordered.
export function formation(crew: readonly CrewId[], camera: Viewport, planning: boolean): Point[] {
  const { w, h, span, left } = camera;
  const close = crew.filter(id => id === 'captain' || id === 'giant');
  const far = crew.filter(id => !close.includes(id as 'captain' | 'giant'));
  const narrow = w < 1500;
  return crew.map(id => {
    const front = id === 'captain' || id === 'giant';
    const rank = front ? close : far;
    const i = rank.indexOf(id);
    const y = rank.length === 1 ? (crew.length === 2 && far.length ? (front ? .812 : .682) : .762)
      : rank.length === 2 ? (i === 0 ? .655 : .888) : [.647, .764, .895][i];
    const lateral = crew.length === 1 ? .32 : front ? .337 : .188;
    const x = lateral - (planning ? .046 : 0) - (narrow ? .041 : 0) + (i % 2 ? -.016 : .014);
    return { x: Math.round(left + span * x), y: Math.round(h * y) };
  });
}

export function projectField(view: Viewport, point: Point): Point {
  const { left, span, h } = view;
  return { x: left + span * (.27 + .562 * point.x), y: h * (.585 + .346 * point.y) };
}

interface MarchCourse {
  offset: number;
  railRight: number;
}

export function followMarch(offset: number, units: readonly { hp: number; point: Point }[], delta: number) {
  const positions = units.filter(unit => unit.hp > 0).map(unit => unit.point.x);
  if (!positions.length) return offset;
  const lead = Math.max(...positions), rear = Math.min(...positions);
  const target = .72 * lead + .28 * rear - .5;
  return offset + Math.max(0, target - offset) * (1 - Math.exp(-delta * 6));
}

export function marchFraming(view: Viewport, footerTop: number, course?: MarchCourse) {
  const { w, h, span, left, scale } = view;
  const bottom = Math.min(h * .93, footerTop / scale - 15 / scale);
  const horizon = Math.min(w < h ? .44 : .48, bottom / h - .24);
  const top = h * (horizon + .065);
  const start = course ? Math.min(.43, Math.max(.14, (course.railRight / scale - left) / span + .055)) : .10;
  const across = course ? .93 - start : .81;
  const size = Math.min(2.22, span / (course ? 950 : 810), (bottom - top) / 130);
  const shift = (course?.offset ?? 0) * across * span;
  return {
    horizon, size, shift,
    bounds: {
      minX: left + span * (course ? start - .035 : .075) + shift,
      maxX: left + span * .965 + shift, top, bottom, open: !!course,
    },
    project: (_view: Viewport, point: Point): Point => ({
      x: left + span * (start + across * point.x + .14 * (point.y - .5)),
      y: top + (bottom - top) * point.y,
    }),
  };
}

type Placement = Point & { id: number; scale: number; kind: EnemyKind; originX: number };
// Overlapping hit circles are legal in the simulation. Separate feet in the
// presentation only, then use those same anchors for bars, blades and effects.
export function distribute(enemies: readonly EnemySnapshot[], view: Viewport, k: number, project = projectField, bounds?: ReturnType<typeof marchFraming>['bounds'], marching = false) {
  const { left, span, h } = view;
  const points: Placement[] = enemies.map(e => {
    const p = project(view, e);
    const scale = enemyHeight(e.kind, marching) * k * (.88 + e.y * .22);
    return { id: e.id, kind: e.kind, x: p.x, y: p.y, scale, originX: p.x };
  });
  for (let round = 0; round < 9; ++round) {
    for (let i = 0; i < points.length; i++) {
      const a = points[i];
      for (let j = 0; j < i; j++) {
        const b = points[j];
        const dx = a.x - b.x || (a.id % 2 ? 1 : -1);
        const dy = (a.y - b.y) * 1.35 || ((a.id + b.id) % 2 ? 1 : -1);
        const gap = (a.scale + b.scale) * (span < 1500 ? .32 : .416);
        const distance = Math.hypot(dx, dy);
        if (distance >= gap) continue;
        const push = (gap - distance) * .53 / distance;
        const wa = a.kind === 'jailer' ? .14 : b.kind === 'jailer' ? 1.86 : 1;
        a.x += dx * push * wa; b.x -= dx * push * (2 - wa);
        a.y += dy / 1.35 * push * wa; b.y -= dy / 1.35 * push * (2 - wa);
      }
    }
    for (const p of points) {
      const min = bounds?.minX ?? left + span * .387;
      const max = (bounds?.maxX ?? left + span * .94) - p.scale * .19;
      // Enemies outside the travelling camera may enter the screen on their own.
      p.x = Math.max(bounds?.open ? Math.min(min, p.originX) : min,
        Math.min(bounds?.open ? Math.max(max, p.originX) : max, p.x));
      p.y = Math.max(bounds?.top ?? h * .605, Math.min(bounds?.bottom ?? h * .923, p.y));
    }
  }
  return new Map(points.map(p => [p.id, p]));
}
