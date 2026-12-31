import assert from 'node:assert/strict';
import { after, test } from 'node:test';
import { createServer } from 'vite';

const vite = await createServer({
  configFile: false, optimizeDeps: { noDiscovery: true, include: [] },
  server: { middlewareMode: true, hmr: false, ws: false },
});
after(() => vite.close());
const { cameraFrame, layoutFor, backdropFrame } = await vite.ssrLoadModule('/src/breakout/viewport.ts');
const { formation, distribute, followMarch, marchFraming } = await vite.ssrLoadModule('/src/breakout/formation.ts');
const { actorMotion, hitStop, marchingActorMotion } = await vite.ssrLoadModule('/src/breakout/motion.ts');
const { combatBeats } = await vite.ssrLoadModule('/src/grid-combat/feedback.ts');

test('combat sounds separate a swing from contact, a block from damage, and a combo from a basic hit', () => {
  const beats = combatBeats([
    { type: 'basic', time: 1, style: 'strike', hits: [{}] },
    { type: 'basic', time: 2, style: 'projectile', hits: [{}] },
    { type: 'harm', time: 3, kind: 'guard', hpLost: 0, absorbed: 12, damage: 12 },
    { type: 'harm', time: 4, kind: 'jailer', hpLost: 30, absorbed: 0, damage: 30 },
    { type: 'impact', time: 5.13, visualCombo: 'bloom', cardId: 'slash', hits: [{}] },
  ]);
  assert.deepEqual(beats.map(beat => beat.cue), ['deckSwing', 'steelHit', 'deckBolt', 'boltHit', 'guardClang', 'chainSlam', 'roseBurst']);
  assert.ok(beats[1].time > beats[0].time);
  assert.equal(beats[6].time, 5.13);
  assert.ok(beats[6].priority > beats[1].priority);
});

test('desktop composition and ground line survive pixel density and phone rotation', () => {
  for (const [width, height] of [[1280, 720], [1920, 1080], [2560, 1440], [844, 302], [393, 680], [568, 320]]) {
    const { tracks, top } = layoutFor(width, height, 3);
    const space = height - tracks - top;
    const frame = cameraFrame(width, space, false, 1);
    const dense = cameraFrame(width, space, false, 3);
    assert.equal(dense.w, frame.w);
    assert.equal(dense.h, frame.h);
    assert.equal(frame.pixelWidth, width);
    if (width >= 1280) assert.ok(Math.abs(frame.w - 1920) < .001);
    for (const line of [496, 452, 477]) {
      const rect = backdropFrame(frame.w, frame.h, 1942, 809, line / 809, .56);
      assert.ok(Math.abs(rect.width / rect.height - 1942 / 809) < 1e-6);
      assert.ok(Math.abs(rect.y + rect.height * line / 809 - frame.h * .56) < .01);
      assert.ok(rect.x <= .01 && rect.y <= .01 && rect.height + rect.y >= frame.h - .01);
    }
    for (let count = 1; count <= 4; count++) {
      const crew = ['captain', 'wanderer', 'diva', 'giant'].slice(0, count);
      const anchors = formation(crew, frame, false);
      assert.equal(new Set(anchors.map(({ x, y }) => x + '-' + y)).size, count);
      for (const p of anchors) assert.ok(p.x > 0 && p.x < frame.w * .46 && p.y > frame.h * .56 && p.y < frame.h);
    }
  }
});

test('marching ranks stay on the ground above the HUD while the backdrop fills the screen', () => {
  for (const [width, height, footer] of [[1280, 720, 620], [1920, 1080, 970], [2560, 1440, 1330],
    [844, 302, 216], [568, 320, 238], [393, 680, 520]]) {
    const view = cameraFrame(width, height, false);
    const { horizon, bounds, size, project } = marchFraming(view, footer);
    const rear = [.26, .495, .73].map(y => project(view, { x: .167, y }));
    const front = [.26, .495, .73].map(y => project(view, { x: .318, y }));
    assert.ok(size > 0 && bounds.top > view.h * horizon);
    assert.ok(bounds.bottom * view.scale < footer);
    for (const [row, point] of front.entries()) {
      assert.equal(point.y, rear[row].y);
      assert.ok(point.x > rear[row].x);
      assert.ok(point.y >= bounds.top && point.y <= bounds.bottom);
    }
    assert.ok(front[0].y < front[1].y && front[1].y < front[2].y);
    const art = backdropFrame(view.w, view.h, 1942, 809, 496 / 809, horizon);
    assert.ok(Math.abs(art.width / art.height - 1942 / 809) < 1e-6);
    assert.ok(art.y <= .01 && art.height + art.y >= view.h - .01);
  }
});

test('overlapping feet separate in the view and never change combat coordinates', () => {
  const enemies = Array.from({ length: 9 }, (_, id) => Object.freeze({ id, kind: 'guard', x: .68, y: .5 }));
  const positions = distribute(enemies, cameraFrame(1280, 557, false), 1.94);
  assert.equal(positions.size, 9);
  assert.equal(new Set([...positions.values()].map(p => Math.round(p.x) + '/' + Math.round(p.y))).size, 9);
});

test('melee moves to contact and recovers, ranged stays behind, basic hits never shake the camera', () => {
  const home = { x: 550, y: 650 };
  const target = { x: 1250, y: 590 };
  const cast = { type: 'cast', row: 0, column: 2, chain: 3, time: 1, endsAt: 1.3, cardId: 'slash', to: target, targetIds: [1] };
  const motion = (at, cardId = 'slash') => actorMotion(0, 'captain', home, [{ ...cast, cardId }], () => target, at, 2, false, false);
  assert.ok(motion(1.1).feet.x > home.x);
  assert.equal(motion(1.3).action, 'attack');
  assert.ok(Math.abs(motion(1.3).feet.x - target.x) < 145);
  assert.deepEqual(motion(1.68).feet, home);
  assert.ok(Math.abs(motion(1.3, 'shot').feet.x - home.x) < 50);
  assert.equal(hitStop([{ type: 'basic' }]), 0);
  assert.ok(hitStop([{ type: 'break' }]) > 0);
});

test('marching swings keep the actor’s current feet after recovery', () => {
  const start = { x: 322, y: 625 }, advanced = { x: 594, y: 629 };
  const cast = { type:'cast', row: 0, column:0, chain: 1, time: 1, endsAt: 1.13, cardId:'slash',
    from: { x: .4, y: .5 }, to: { x: .52, y: .5 } };
  assert.equal(marchingActorMotion(0, start, [], .9, true, false).action, 'run');
  assert.deepEqual(marchingActorMotion(0, start, [cast], 1.14, false, false).feet, start);
  assert.deepEqual(marchingActorMotion(0, advanced, [cast], 1.5, true, false).feet, advanced);
});

test('marching past the middle scrolls the panorama left, keeps world pivots and leaves the rail clear', () => {
  const members = x => [{ hp: 100, point: { x, y: .5 } }];
  assert.equal(followMarch(0, members(.49), .2), 0);
  const offset = followMarch(0, members(1.4), .2);
  assert.ok(offset > .5);
  assert.equal(followMarch(offset, members(.6), .2), offset);
  for (const [width, height, railRight] of [[1280, 720, 200], [844, 302, 166], [393, 680, 118]]) {
    const view = cameraFrame(width, height, false);
    const earlier = marchFraming(view, height, { offset: 0, railRight });
    const later = marchFraming(view, height, { offset, railRight });
    const p = { x: 1.4, y: .5 };
    assert.deepEqual(earlier.project(view, p), later.project(view, p));
    assert.ok((later.project(view, p).x - later.shift) * view.scale > railRight);
    const picture = progress => backdropFrame(view.w, view.h, 1942, 809, 496 / 809, earlier.horizon, progress);
    const start = picture(0), end = picture(1);
    assert.ok(start.x > end.x);
    assert.ok(end.x + end.width >= view.w);
    assert.equal(start.width, end.width);
    assert.ok(Math.abs(end.width / end.height - 1942 / 809) < 1e-6);
  }
});

test('a rearward strike flips the crew pose around the same feet', () => {
  const foot = {x:645,y:340};
  const events = [{ type:'basic', row: 0, time:5, from:{x:1.1, y:.52}, to:{x:.96, y:.52} }];
  const pose = marchingActorMotion(0, foot, events, 5.2, false, false);
  assert.deepEqual(pose.feet, foot);
  assert.equal(pose.facing, -1);
  assert.equal(pose.action, 'attack');
});
