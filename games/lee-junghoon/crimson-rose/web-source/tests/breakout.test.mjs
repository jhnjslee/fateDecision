import assert from 'node:assert/strict';
import { after, test } from 'node:test';
import { createServer } from 'vite';

const vite = await createServer({
  configFile: false,
  optimizeDeps: { noDiscovery: true, include: [] },
  server: { middlewareMode: true, hmr: false, ws: false },
});
after(() => vite.close());

const {
  CARDS, CREW, ENCOUNTERS, STARTING_CARDS, STEP_SECONDS,
  createBreakoutRun, previewBoard, restoreBreakoutRun,
} = await vite.ssrLoadModule('/src/game/breakout/index.ts');

const SEED = 319;
const DEFAULT_SLOTS = [
  ['shot', 'powder', 'slash'],
  ['poison', 'remedy', 'ward'],
  ['anchor', 'cannon', 'grapeshot'],
];
const near = (actual, expected) => assert.ok(Math.abs(actual - expected) < 1e-8, `${actual} ≠ ${expected}`);
const serialize = (value) => JSON.parse(JSON.stringify(value));

function setBoard(run, rows) {
  rows.forEach((cards, row) => {
    for (let column = 0; column < 3; column++) run.removeCard(row, column);
    cards.forEach((card, column) => assert.equal(run.placeCard(card, row, column), true));
  });
}

function fight(run) {
  assert.equal(run.startBattle(), true);
  const events = run.advance(40);
  assert.notEqual(run.snapshot().phase, 'battle');
  assert.equal(events.filter(({ type }) => type === 'outcome').length, 1);
  assert.deepEqual(run.advance(1), []);
  return events;
}

function planning(wave) {
  const run = createBreakoutRun(SEED);
  for (let index = 1; index < wave; index++) {
    setBoard(run, DEFAULT_SLOTS.slice(0, run.snapshot().crew.length));
    fight(run);
    const snapshot = run.snapshot();
    assert.equal(snapshot.phase, 'reward');
    const reward = index === 1 ? 'recruit-diva' : index === 3 ? 'recruit-giant'
      : snapshot.rewards.find(({ kind }) => kind === 'upgrade').id;
    assert.equal(run.chooseReward(reward), true);
  }
  return run;
}

function bossFixture(layout) {
  const run = planning(5);
  setBoard(run, layout);
  return run;
}

test('the captain starts with four hand cards and may arrange, swap, replace, or retrieve them', () => {
  const run = createBreakoutRun(SEED);
  const initial = run.snapshot();
  assert.equal(Object.keys(CARDS).length, 13);
  assert.deepEqual(initial.crew, ['captain']);
  assert.deepEqual(initial.board, [{ crewId: 'captain', slots: [null, null, null] }]);
  assert.deepEqual(initial.hand, STARTING_CARDS);
  assert.equal(run.startBattle(), false);
  assert.equal(run.placeCard('anchor', 0, 0), false);
  assert.equal(run.placeCard('slash', -1, 0), false);
  assert.equal(run.placeCard('slash', 0, 0), true);
  assert.equal(run.placeCard('slash', 0, 1), false);
  assert.equal(run.placeCard('powder', 0, 2), true);
  assert.equal(run.snapshot().canStart, false);
  assert.equal(run.moveCard(0, 2, 0, 1), true);
  assert.equal(run.snapshot().canStart, true);
  assert.equal(run.moveCard(0, 0, 0, 1), true);
  assert.deepEqual(run.snapshot().board[0].slots, ['powder', 'slash', null]);
  assert.equal(run.placeCard('hook', 0, 1), true);
  assert.deepEqual(run.snapshot().hand, ['slash', 'shot']);
  assert.equal(run.removeCard(0, 0), true);
  assert.equal(run.placeCard('shot', 0, 2), true);
  assert.deepEqual(previewBoard(run.snapshot().board).rows[0].chain, [1, 2]);
  assert.equal(run.snapshot().canStart, true);
});

test('the preview reports directional skill links, gaps and shared column resonance', () => {
  const board = [
    { crewId: 'captain', slots: ['shot', 'powder', 'hook'] },
    { crewId: 'wanderer', slots: ['anchor', 'water', 'lightning'] },
    { crewId: 'giant', slots: ['slash', null, 'cannon'] },
  ];
  const copy = structuredClone(board);
  const preview = previewBoard(board);
  assert.deepEqual(preview.rows.map(({ chain }) => chain), [[0, 1, 2], [0, 1, 2], [0]]);
  assert.deepEqual(preview.rows[0].links.map(({ synergy }) => synergy.id), ['fuse', 'tempered']);
  assert.equal(preview.rows[1].links[1].synergy.id, 'conduction');
  assert.deepEqual(preview.resonances[0].rows, [0, 1, 2]);
  assert.equal(preview.resonances[0].bonus, .30);
  assert.deepEqual(board, copy);
});

test('fixed steps produce the same battle and event stream at different frame cadences', () => {
  const oneFrame = createBreakoutRun(SEED);
  const manyFrames = createBreakoutRun(SEED);
  for (const run of [oneFrame, manyFrames]) {
    setBoard(run, [DEFAULT_SLOTS[0]]);
    assert.equal(run.startBattle(), true);
  }
  const expected = oneFrame.advance(40);
  const events = [];
  for (let frame = 0; frame < 2500 && manyFrames.snapshot().phase === 'battle'; frame++) {
    events.push(...manyFrames.advance(frame % 2 ? .023 : .017));
  }
  assert.deepEqual(manyFrames.snapshot(), oneFrame.snapshot());
  assert.deepEqual(events, expected);
  const opening = events.find(({ type, arrival }) => type === 'reinforcements' && arrival === 'opening');
  assert.equal(opening.enemyIds.length, 13);
  assert.ok(events.some(({ type, style }) => type === 'basic' && style === 'strike'));
  assert.ok(events.some(({ type }) => type === 'harm'));
});

test('piercing passes its last hit to the next cast and each link uses its windup', () => {
  const run = createBreakoutRun(SEED);
  setBoard(run, [DEFAULT_SLOTS[0]]);
  const events = fight(run);
  const chain = events.filter(({ type }) => type === 'cast' || type === 'impact').slice(0, 6);
  const [prime, shot, relay, powder, flourish, slash] = chain;
  assert.deepEqual(chain.map(({ type, chain: index }) => [type, index]), [
    ['cast', 1], ['impact', 1], ['cast', 2], ['impact', 2], ['cast', 3], ['impact', 3],
  ]);
  assert.ok(shot.hits.length > 1);
  assert.ok(shot.hits.some(({ defeated }) => defeated));
  assert.deepEqual(shot.handoff, { x: shot.hits.at(-1).x, y: shot.hits.at(-1).y });
  assert.deepEqual(relay.from, shot.handoff);
  assert.ok(powder.damage > 0, 'can acquire a surviving target when piercing killed the leading target');
  assert.deepEqual(powder.targetIds, powder.hits.map(({ enemyId }) => enemyId));
  assert.equal(powder.damage, powder.hits.reduce((total, hit) => total + hit.damage, 0));
  near(prime.endsAt - prime.time, .15);
  near(shot.time, prime.endsAt);
  near(powder.time - shot.time, .35);
  near(flourish.time - powder.time, .25);
  near(flourish.endsAt - flourish.time, .30);
  near(slash.time, flourish.endsAt);
  assert.ok(run.snapshot().stats.finishers > 0);
});

test('the first waves continue with patrols, and two starting cards can clear the entrance', () => {
  const run = createBreakoutRun(SEED);
  setBoard(run, [['slash', 'powder']]);
  assert.equal(run.startBattle(), true);
  let quietSince = null;
  let longestGap = 0;
  let patrols = 0;
  while (run.snapshot().phase === 'battle') {
    const events = run.advance(STEP_SECONDS);
    patrols += events.filter(({ type, arrival }) => type === 'reinforcements' && arrival === 'patrol').length;
    const { time, enemies } = run.snapshot();
    if (enemies.length > 0) {
      if (quietSince !== null) longestGap = Math.max(longestGap, time - quietSince);
      quietSince = null;
      for (const enemy of enemies) {
        assert.ok(enemy.x >= 0 && enemy.x <= 1 && enemy.y >= 0 && enemy.y <= 1);
      }
    } else if (quietSince === null) {
      quietSince = time;
    }
  }
  const end = run.snapshot();
  assert.equal(end.phase, 'reward');
  assert.equal(end.encounter.id, 'entrance');
  assert.ok(end.time >= 20 && end.time <= 28);
  assert.ok(patrols > 0);
  assert.ok(longestGap <= 1.2);
});

test('recruitment grants one row and three cards; the draft offers one copy of an owned card', () => {
  const run = createBreakoutRun(SEED);
  setBoard(run, [DEFAULT_SLOTS[0]]);
  fight(run);
  const rewardState = restoreBreakoutRun(serialize(run.checkpoint()));
  assert.deepEqual(rewardState.snapshot().rewards, run.snapshot().rewards);
  assert.deepEqual(run.snapshot().rewards.map(({ crewId }) => crewId), ['wanderer', 'diva', 'giant']);
  assert.equal(run.chooseReward('recruit-diva'), true);
  assert.equal(run.chooseReward('recruit-diva'), false);
  assert.deepEqual(run.snapshot().crew, ['captain', 'diva']);
  assert.deepEqual(run.snapshot().board[1].slots, [null, null, null]);
  assert.ok(CREW.diva.cards.every((card) => run.snapshot().hand.includes(card)));
  setBoard(run, DEFAULT_SLOTS.slice(0, 2));
  fight(run);
  const offer = run.snapshot().rewards;
  assert.deepEqual(offer.map(({ kind }) => kind), ['card', 'upgrade', 'heal']);
  const { cardId, id } = offer[0];
  assert.ok(run.snapshot().crew.includes(CARDS[cardId].crewId));
  assert.equal(run.chooseReward(id), true);
  assert.equal(run.chooseReward(id), false);
  assert.equal(run.checkpoint().inventory.filter((card) => card === cardId).length, 2);
  setBoard(run, [[cardId], [cardId]]);
  assert.equal(previewBoard(run.snapshot().board).resonances[0].bonus, .18);
  assert.equal(run.placeCard(cardId, 0, 2), false);
  const invalid = run.checkpoint();
  invalid.inventory.push(cardId);
  assert.equal(restoreBreakoutRun(invalid), null);
  const unowned = run.checkpoint();
  unowned.inventory.push('anchor');
  assert.equal(restoreBreakoutRun(unowned), null);
  setBoard(run, DEFAULT_SLOTS.slice(0, 2));
  fight(run);
  assert.deepEqual(run.snapshot().rewards.map(({ crewId }) => crewId), ['wanderer', 'giant']);
});

test('combat freezes the planning board and only saves the last editable checkpoint', () => {
  const run = planning(2);
  setBoard(run, DEFAULT_SLOTS.slice(0, 2));
  const locked = run.checkpoint();
  const detached = run.snapshot();
  detached.board[0].slots[0] = null;
  assert.equal(run.snapshot().board[0].slots[0], 'shot');
  assert.equal(run.startBattle(), true);
  run.advance(10);
  assert.equal(run.snapshot().phase, 'battle');
  assert.equal(run.moveCard(0, 0, 1, 2), false);
  assert.equal(run.removeCard(0, 2), false);
  assert.equal(run.placeCard('hook', 0, 1), false);
  assert.equal(run.chooseReward('heal'), false);
  assert.deepEqual(run.checkpoint(), locked);
  const restored = restoreBreakoutRun(serialize(run.checkpoint()));
  assert.equal(restored.snapshot().phase, 'planning');
  assert.deepEqual(restored.snapshot().board, locked.board);
  assert.equal(restored.snapshot().team.hp, locked.hp);
  assert.equal(restored.snapshot().enemies.length, 0);
  assert.equal(restored.snapshot().time, 0);
  assert.equal(restored.startBattle(), true);
  restored.advance(10);
  assert.deepEqual(restored.snapshot(), run.snapshot());
  assert.equal(restoreBreakoutRun({ ...locked, version: 2 }), null);
});

test('an upgrade applies to both copies of the same card and both copies can resonate', () => {
  const upgraded = createBreakoutRun(3);
  for (const choice of ['recruit-diva', 'card-shot', 'recruit-giant']) {
    setBoard(upgraded, DEFAULT_SLOTS.slice(0, upgraded.snapshot().crew.length));
    fight(upgraded);
    assert.equal(upgraded.chooseReward(choice), true);
  }
  setBoard(upgraded, DEFAULT_SLOTS);
  fight(upgraded);
  const base = restoreBreakoutRun(serialize(upgraded.checkpoint()));
  assert.equal(upgraded.chooseReward('upgrade-shot'), true);
  assert.equal(base.chooseReward('heal'), true);
  assert.equal(upgraded.snapshot().cardLevels.shot, 2);

  function firstShots(run) {
    setBoard(run, [['shot', 'powder'], ['shot', 'poison'], ['anchor']]);
    assert.equal(run.startBattle(), true);
    return run.advance(1.35).filter(({ type, cardId }) => type === 'impact' && cardId === 'shot');
  }

  const normal = firstShots(base);
  const stronger = firstShots(upgraded);
  assert.deepEqual(stronger.map(({ row, resonance }) => [row, resonance]), [[0, .30], [1, .30]]);
  assert.ok(stronger.every(({ damage }, index) => damage > normal[index].damage));
});

test('the same seed and card inventory give different boss outcomes when two cards swap order', () => {
  const ready = bossFixture([['hook', 'powder', 'shot'], DEFAULT_SLOTS[1], ['anchor']]);
  assert.deepEqual(ENCOUNTERS.map(({ area }) => area), ['prison', 'prison', 'courtyard', 'gate', 'gate']);
  const alternative = restoreBreakoutRun(serialize(ready.checkpoint()));
  assert.equal(alternative.moveCard(0, 0, 0, 1), true);
  const winningEvents = fight(ready);
  const losingEvents = fight(alternative);
  const victor = ready.snapshot();
  const fallen = alternative.snapshot();
  assert.equal(victor.phase, 'victory');
  assert.equal(victor.lastBattle.reason, 'cleared');
  assert.ok(victor.time >= 25 && victor.time <= 38);
  assert.ok(victor.stats.healed > 0 && victor.stats.absorbed > 0);
  assert.equal(fallen.phase, 'defeat');
  assert.equal(fallen.lastBattle.reason, 'timeout');
  assert.ok(fallen.enemies.length > 0);
  assert.equal(fallen.time, 38);
  assert.ok(victor.stats.defeated > fallen.stats.defeated);
  const warnings = winningEvents.filter(({ type }) => type === 'telegraph');
  assert.ok(warnings.length >= 2 && warnings.length <= 4);
  assert.ok(winningEvents.some(({ type, time, enemyId }) => type === 'break' && warnings.some((warning) => (
    warning.enemyId === enemyId && warning.time <= time && time < warning.endsAt
  ))));
  assert.ok(winningEvents.some(({ type, arrival, time }) => type === 'reinforcements' && arrival === 'reinforcement' && time >= 23));
  assert.ok(losingEvents.some(({ type, kind }) => type === 'harm' && kind === 'jailer'));
  assert.equal(restoreBreakoutRun(serialize(ready.checkpoint())).snapshot().phase, 'victory');
  assert.equal(restoreBreakoutRun(serialize(alternative.checkpoint())).snapshot().phase, 'defeat');
  assert.equal(createBreakoutRun(SEED).snapshot().wave, 1);
});

test('a gap cannot grant resonance to another row until the connection is restored', () => {
  const board = [
    { crewId: 'captain', slots: ['powder', null, 'hook'] },
    { crewId: 'giant', slots: ['anchor', 'cannon', 'grapeshot'] },
  ];
  assert.deepEqual(previewBoard(board).resonances, []);
  board[0].slots[1] = 'shot';
  assert.deepEqual(previewBoard(board).resonances.map(m => [m.column, m.bonus]), [[2, .18]]);
});

test('first aid converts excess recovery to a one-fight shield and restores v1 saves', () => {
  const run = planning(2);
  setBoard(run, DEFAULT_SLOTS.slice(0, 2));
  fight(run);
  const reward = run.snapshot();
  const aid = reward.rewards.find(choice => choice.kind === 'heal');
  assert.ok(aid.shield > 0);
  assert.equal(run.chooseReward(aid.id), true);
  const save = serialize(run.checkpoint());
  assert.equal(save.shield, aid.shield);
  assert.equal(restoreBreakoutRun({ ...save, shield: 999 }), null);
  const legacy = { ...save };
  delete legacy.shield;
  assert.equal(restoreBreakoutRun(legacy).snapshot().team.shield, 0);
  const restored = restoreBreakoutRun(save);
  assert.equal(restored.startBattle(), true);
  assert.equal(restored.snapshot().team.shield, aid.shield);
  restored.advance(40);
  assert.equal(restored.snapshot().team.shield, 0);
  assert.equal(createBreakoutRun(SEED).snapshot().team.shield, 0);
});
