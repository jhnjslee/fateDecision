import assert from 'node:assert/strict';
import { after, test } from 'node:test';
import { createServer } from 'vite';

const vite = await createServer({ configFile: false, optimizeDeps: { noDiscovery: true, include: [] },
  server: { middlewareMode: true, hmr: false, ws: false } });
after(() => vite.close());
const { combinations, emptyGrid, timingDefaults } = await vite.ssrLoadModule('/src/game/grid-combat/board.ts');
const { advance, createFight } = await vite.ssrLoadModule('/src/game/grid-combat/combat.ts');
const { entranceBeforeSwarm, stages } = await vite.ssrLoadModule('/src/game/grid-combat/catalog.ts');
const { availableStages, buy, collect, equipped, exchange, newCampaign, newDeveloperCampaign, place, putCrew, quickGrid, readCampaign, restCrew, restCost,
  replaceGrid, rollDrops, sell, spare, upgrade } = await vite.ssrLoadModule('/src/game/grid-combat/campaign.ts');

const { createCampaignSaves, saveBookKey } = await vite.ssrLoadModule('/src/game/grid-combat/saves.ts');
const { scene } = await vite.ssrLoadModule('/src/grid-combat/presentation.ts');
const { approachEnemy, marchParty } = await vite.ssrLoadModule('/src/game/grid-combat/march.ts');
const { saveKey } = await vite.ssrLoadModule('/src/game/grid-combat/campaign.ts');
const { actionAt, trackActions } = await vite.ssrLoadModule('/src/grid-combat/feedback.ts');

test('a crew HUD shows the real combo through a simultaneous basic attack and then expires', () => {
  const actions = new Map();
  const slash = { type: 'skill', id: 'slash', crew: 'captain', time: 4 };
  const combo = { ...slash, recipe: 'rush' };
  const basic = { ...slash, id: 'basic' };
  const otherCrew = { ...slash, crew: 'giant' };
  trackActions(actions, [slash, combo, basic, otherCrew]);
  assert.equal(actionAt(actions.get('captain'), 4.5), combo);
  assert.equal(actionAt(actions.get('giant'), 4.5), otherCrew);
  assert.equal(actionAt(actions.get('captain'), 5.6), undefined);
  trackActions(actions, [{ ...basic, time: 5.65 }]);
  assert.equal(actionAt(actions.get('captain'), 5.7).id, 'basic');
});

const rig = (board, options = {}) => createFight({
  stage: { ...entranceBeforeSwarm, duration: 105, waves: [...entranceBeforeSwarm.waves, { at: 99, groups: [['guard', 2]] }] },
  boards: { ...newCampaign().boards, captain: board }, formation: { captain: 'F2' },
  timing: timingDefaults, levels: {}, ranks: {}, mastery: {}, ...options,
});
const full = () => Array(9).fill('slash');
const flower = () => full().map((id, slot) => slot === 4 ? 'anchor' : id);
const events = fight => fight.log.filter(e => e.type === 'skill' && e.recipe).map(e => [e.recipe, e.time]);

test('all slash and bloom share slots, with one diagonal and distinct row matches', () => {
  assert.deepEqual(combinations(full()).map(c => [c.recipe, c.slot]), [['rush', 2], ['rush', 5], ['rush', 8], ['diagonal', 6]]);
  assert.deepEqual(combinations(full(), 'main').map(c => [c.recipe, c.slot]).at(-1), ['diagonal', 8]);
  assert.deepEqual(combinations(flower()).map(c => [c.recipe, c.slot]), [['rush', 2], ['rush', 8], ['bloom', 8]]);
  const mixed = emptyGrid();
  for (const i of [0, 4, 8]) mixed[i] = 'slash';
  assert.deepEqual(combinations(mixed).map(c => [c.recipe, c.slot]), [['diagonal', 8]]);
});

test('clock starts at zero, spends time on blank slots, persists across waves and ignores mastery', () => {
  const fight = rig(flower(), { mastery: { bloom: 20 } });
  advance(fight, 48);
  assert.deepEqual(fight.log.filter(e => e.type === 'slot').slice(0, 11).map(e => [e.slot, e.time]),
    [[0,0],[1,2],[2,4],[3,6],[4,8],[5,10],[6,12],[7,14],[8,16],[0,18],[1,20]]);
  assert.equal(fight.log.find(e => e.type === 'wave' && e.time === 9)?.time, 9);
  assert.deepEqual(events(fight).filter(([id]) => id === 'bloom'), [['bloom',24],['bloom',48]]);
  const blank = rig(emptyGrid());
  advance(blank, 18);
  assert.equal(blank.log.filter(e => e.type === 'slot').length, 10);
  assert.equal(blank.log.filter(e => e.type === 'skill' && e.id !== 'basic').length, 0);
});

test('same frame processes base, horizontal, then diagonal; alternate options retain the slot timetable', () => {
  const fight = rig(full(), { timing: { ...timingDefaults, diagonal: 'main' } });
  advance(fight, 17);
  assert.deepEqual(fight.log.filter(e => e.time === 16 && e.type === 'skill' && e.id !== 'basic').map(e => e.recipe || e.id),
    ['slash','rush','diagonal']);
  const alternate = rig(full(), { timing: { ...timingDefaults, cycle: 9, start: 2, comboMode: 'replace' } });
  advance(alternate, 4);
  assert.deepEqual(alternate.log.filter(e => e.type === 'slot').map(e => e.time), [2,3,4]);
  assert.deepEqual(alternate.log.filter(e => e.time === 4 && e.type === 'skill' && e.id !== 'basic').map(e => e.recipe || e.id), ['rush']);
});

test('move one copy of anchor to 10s to interrupt the same 11.5s charge', () => {
  const results = [4, 5, 6].map(index => {
    const board = emptyGrid();
    board[0] = 'slash'; board[3] = 'powder'; board[index] = 'anchor';
    const fight = rig(board);
    advance(fight, 12.5);
    return [fight.log.find(e => e.type === 'interrupt')?.time, fight.log.some(e => e.type === 'harm' && e.kind === 'charger' && e.time === 11.5), fight.units[0].hp];
  });
  assert.deepEqual(results.map(([interrupted, damage]) => [interrupted, damage]), [[undefined,true],[10,false],[undefined,true]]);
  assert.ok(results[1][2] > results[0][2]);
});

test('targeting follows formation and offsets follow party index independently', () => {
  const state = newCampaign();
  const both = emptyGrid();
  const fight = rig(both, {
    formation: { captain:'F2', diva:'B2' }, boards: state.boards, timing: { ...timingDefaults, stagger: true },
  });
  advance(fight, 30);
  assert.ok(fight.units[0].maxHp > 150 && fight.units[1].maxHp < 116);
  assert.ok(fight.log.some(e => e.type === 'harm' && e.kind === 'guard' && e.target === 'captain'));
  assert.ok(fight.log.some(e => e.type === 'warning' && e.kind === 'archer' && e.target === 'diva'));
  assert.equal(fight.log.find(e => e.type === 'slot' && e.crew === 'diva').time, .5);
  const chunked = rig(both, { formation: { captain:'F2', diva:'B2' }, boards: state.boards, timing: { ...timingDefaults, stagger: true } });
  for (let i = 0; i < 600; i++) advance(chunked, .05);
  assert.deepEqual(chunked.log, fight.log);
});

test('a new campaign starts with empty boards and its starter cards in inventory', () => {
  const state = readCampaign(null);
  assert.ok(Object.values(state.boards).every(board => board.length === 9 && board.every(slot => slot === null)));
  assert.equal(spare(state, 'slash'), 2);
  assert.equal(spare(state, 'powder'), 1);
  assert.ok(place(state, 'captain', 0, 'slash'));
  assert.ok(place(state, 'captain', 3, 'powder'));
  assert.deepEqual(readCampaign(JSON.stringify(state)).boards.captain, state.boards.captain);
});

test('inventory prevents overbooking across boards, preserves equipped copies and restores presets and discoveries', () => {
  const state = newCampaign();
  assert.equal(place(state, 'captain', 4, 'lightning'), false);
  assert.ok(place(state, 'captain', 0, 'slash'));
  assert.equal(place(state, 'captain', 1, 'slash'), true);
  assert.equal(place(state, 'captain', 2, 'slash'), false);
  state.gold = 300;
  assert.ok(buy(state, 'slash'));
  assert.ok(place(state, 'captain', 2, 'slash'));
  assert.equal(state.journal.rush, 3);
  assert.equal(sell(state, 'slash'), false);
  state.copies.slash = 12;
  assert.equal(upgrade(state, 'slash'), false);
  state.copies.slash++;
  assert.ok(upgrade(state, 'slash'));
  assert.equal(equipped(state, 'slash'), 3);
  assert.equal(spare(state, 'slash'), 0);
  const displaced = quickGrid(state, 'captain', 'rush', 2);
  assert.ok(displaced);
  assert.deepEqual(displaced.slice(-3), ['slash','slash','slash']);
  assert.ok(replaceGrid(state, 'captain', displaced));
  assert.equal(exchange(state, 'captain', 6, 1), true);
  state.presets.captain = full();
  const restored = readCampaign(JSON.stringify(state));
  assert.deepEqual(restored.boards.captain, state.boards.captain);
  assert.deepEqual(restored.presets.captain, state.presets.captain);
  assert.equal(restored.journal.rush, 3);
  assert.equal(restored.levels.slash, 2);
});

test('successful settlement unlocks the next area, collects exactly the previewed cards and adds the recruit', () => {
  const state = newCampaign();
  const board = ['slash','powder','shot','ward','anchor','remedy','cannon','slash',null];
  assert.ok(replaceGrid(state, 'captain', board));
  const fight = rig(board, { stage: stages[0] });
  advance(fight, 90);
  assert.equal(fight.outcome, 'win');
  const drops = rollDrops(state, 0, fight);
  assert.equal(drops.length, 3);
  assert.deepEqual(drops.slice(0, fight.drops.length), fight.log.flatMap(event => event.type === 'drop' ? [event.card] : []));
  assert.ok(collect(state, 0, fight, 'slash'));
  assert.equal(collect(state, 0, fight, 'slash'), false);
  assert.equal(availableStages(state), 2);
  assert.equal(state.unlocked.includes('diva'), true);
  assert.equal(state.copies.slash, 3 + drops.filter(id => id === 'slash').length);
  assert.ok(putCrew(state, 'diva', 'F2'));
  assert.notEqual(state.formation.captain, 'F2');
  assert.ok(state.formation.captain?.startsWith('B'));
});

test('four independent boards fit 36 owned copies and use any rank', () => {
  const state = newCampaign();
  state.unlocked = ['captain', 'diva', 'wanderer', 'giant'];
  state.copies.slash = 36;
  for (const [i, id] of state.unlocked.entries()) {
    assert.ok(putCrew(state, id, ['B1','F1','F2','F3'][i]));
    assert.ok(replaceGrid(state, id, full()));
  }
  assert.equal(equipped(state, 'slash'), 36);
  assert.equal(spare(state, 'slash'), 0);
  const fight = rig(full(), { formation: state.formation, boards: state.boards });
  advance(fight, 2);
  assert.deepEqual(fight.units.map(unit => unit.position), ['B1','F1','F2','F3']);
  assert.equal(fight.log.filter(e => e.type === 'slot').length, 8);
  assert.deepEqual(fight.units.map(unit => unit.active.length), [4,4,4,4]);
});

test('the entrance opens with a crowd and starter explosives can clear the four packs', async () => {
  const { fightFor } = await vite.ssrLoadModule('/src/game/grid-combat/session.ts');
  const state = newCampaign();
  const opening = fightFor(state, 0, timingDefaults);
  advance(opening, 0);
  assert.equal(opening.foes.length, 8);
  assert.ok(opening.foes.every(foe => foe.kind === 'guard' && foe.hp === 12));
  assert.ok(new Set(opening.foes.map(foe => foe.x)).size > 3);
  advance(opening, 3);
  const firstStrike = opening.log.find(event => event.type === 'skill' && event.id === 'basic');
  assert.ok(firstStrike.hits[0].defeated);

  assert.ok(replaceGrid(state, 'captain', ['slash','powder','cannon',null,null,null,null,null,null]));
  const fight = fightFor(state, 0, timingDefaults);
  advance(fight, fight.stage.duration);
  assert.equal(fight.outcome, 'win');
  assert.equal(fight.kills, 42);
  assert.ok(fight.log.some(event => event.type === 'skill' && event.id === 'powder'
    && event.hits.filter(hit => hit.defeated).length === 5));

  const corridor = fightFor(newCampaign(), 1, timingDefaults);
  advance(corridor, 0);
  assert.equal(corridor.foes.length, 4);
  assert.equal(corridor.foes[0].hp, 49);
});

test('unclaimed result survives reload and settling removes the pending reward', async () => {
  const { fightFor, readSession, restoreResult } = await vite.ssrLoadModule('/src/game/grid-combat/session.ts');
  const state = newCampaign();
  assert.ok(replaceGrid(state, 'captain', ['slash','shot','ward','powder','remedy','anchor','cannon','slash',null]));
  const pendingReward = { stage: 0, timing: timingDefaults, keepDrops: false, marching: true, continuous: true,
    conditionStats: true, entranceSwarm: true, steadyEngagement: true };
  const fight = fightFor(state, 0, timingDefaults);
  advance(fight, 100);
  const loaded = readSession(JSON.stringify({ ...state, pendingReward }));
  assert.equal(loaded.campaign.attempts, 0);
  const restored = restoreResult(loaded.campaign, loaded.pending);
  assert.deepEqual(restored.log, fight.log);
  const previous = fightFor(state, 0, timingDefaults, true, true, true, stages[0], false);
  advance(previous, 100);
  const previousSave = readSession(JSON.stringify({ ...state, pendingReward: { ...pendingReward, steadyEngagement: undefined } }));
  assert.deepEqual(restoreResult(previousSave.campaign, previousSave.pending).log, previous.log);
  const old = fightFor(state, 0, timingDefaults, true, true, true, entranceBeforeSwarm, false);
  advance(old, 100);
  const oldSave = readSession(JSON.stringify({ ...state, pendingReward: { ...pendingReward, entranceSwarm: undefined, steadyEngagement: undefined } }));
  assert.deepEqual(restoreResult(oldSave.campaign, oldSave.pending).log, old.log);
  assert.deepEqual(rollDrops(loaded.campaign, 0, restored), rollDrops(state, 0, fight));
  assert.ok(collect(loaded.campaign, 0, restored, 'slash'));
  const settled = readSession(JSON.stringify(loaded.campaign));
  assert.equal(settled.pending, undefined);
  assert.equal(settled.campaign.attempts, 1);
  assert.equal(readSession(JSON.stringify({ ...state, pendingReward: { stage: 10 } })).pending, undefined);
});

test('one card position changes the status follow-up without changing either loadout', () => {
  const first = emptyGrid();
  first[0] = 'powder';
  first[1] = 'cannon';
  const next = first.slice();
  [next[0], next[1]] = [next[1], next[0]];
  const lit = rig(first), reverse = rig(next);
  advance(lit, 2.1); advance(reverse, 2.1);
  assert.ok(lit.log.some(e => e.type === 'status' && e.text.includes('화염 폭발')));
  assert.ok(!reverse.log.some(e => e.type === 'status' && e.text.includes('화염 폭발')));
});

test('the warden alternates a front-line slam and a rear-row sweep', () => {
  const configuration = newCampaign();
  configuration.boards.captain = emptyGrid();
  configuration.formation = { captain:'F2', diva:'B2', giant:'F3' };
  const fight = rig(emptyGrid(), {
    stage: { ...stages[4], duration: 24, waves: [{ at: 0, groups: [['jailer',1]] }] },
    formation: configuration.formation, boards: configuration.boards,
  });
  advance(fight, 14);
  const warnings = fight.log.filter(e => e.type === 'warning').map(e => [e.text.split(' →')[0], e.target]);
  assert.deepEqual(warnings.slice(0,2), [['철구 강타','captain'],['쇠사슬 휩쓸기','diva']]);
  assert.deepEqual(fight.log.filter(e => e.type === 'harm' && Math.abs(e.time - 12.7) < 1e-6).map(e => e.target), ['diva','captain']);
});

test('the front line advances and its following crew keep the ground gained through attacks and waves', () => {
  const state = newCampaign();
  const input = rig(emptyGrid(), {
    stage: { ...stages[0], waves: [{ at: 0, groups: [['guard',1]] }, { at: 8, groups: [['guard',1]] }] },
    formation: { captain:'F2', diva:'B2' }, boards: state.boards,
  });
  const last = input.units.map(unit => unit.x);
  const initial = last.slice();
  for (let i = 0; i < 180 && !input.outcome; i++) {
    advance(input, .05);
    input.units.forEach((unit, n) => {
      assert.ok(unit.x >= last[n]);
      last[n] = unit.x;
    });
    assert.ok(input.units[0].x - input.units[1].x >= .1299);
  }
  assert.equal(input.wave, 2);
  assert.ok(last.every((x, i) => x - initial[i] > .23));
  assert.ok(input.log.some(event => event.type === 'skill' && event.id === 'basic' && event.crew === 'captain'));
});

test('the pre-movement storage format replays an unclaimed reward with the old positions', async () => {
  const { fightFor, readSession, restoreResult } = await vite.ssrLoadModule('/src/game/grid-combat/session.ts');
  const state = newCampaign();
  const pendingReward = { stage: 0, timing: timingDefaults, keepDrops: false };
  const old = fightFor(state, 0, timingDefaults, false, false, false, entranceBeforeSwarm);
  advance(old, 100);
  const loaded = readSession(JSON.stringify({ ...state, pendingReward }));
  const restored = restoreResult(loaded.campaign, loaded.pending);
  assert.deepEqual(restored.log, old.log);
  assert.equal(restored.units[0].x, .318);
});

test('fatigue affects starting HP, power and armor and is charged once across a reload', async () => {
  const { fightFor, readSession, restoreResult } = await vite.ssrLoadModule('/src/game/grid-combat/session.ts');
  const state = newCampaign();
  state.unlocked.push('diva');
  state.fatigue = { captain: 90, diva: 55 };
  const pendingReward = { stage: 0, timing: timingDefaults, keepDrops: false, marching: true, continuous: true,
    conditionStats: true, entranceSwarm: true, steadyEngagement: true };
  const before = fightFor(state, 0, timingDefaults);
  const previousRules = fightFor(state, 0, timingDefaults, true, true, false, entranceBeforeSwarm, false);
  assert.equal(before.units[0].power, previousRules.units[0].power * .88);
  assert.equal(before.units[0].armor, previousRules.units[0].armor * .90);
  assert.equal(before.units[0].hp, 148);
  assert.equal(before.units[0].maxHp, 180);
  assert.deepEqual(state.fatigue, { captain: 90, diva: 55 });
  advance(before, 100);
  assert.equal(before.outcome, 'loss');

  const loaded = readSession(JSON.stringify({ ...state, pendingReward }));
  const restored = restoreResult(loaded.campaign, loaded.pending);
  assert.deepEqual(restored.log, before.log);
  const oldSave = readSession(JSON.stringify({ ...state, pendingReward: { ...pendingReward, conditionStats: undefined, entranceSwarm: undefined, steadyEngagement: undefined } }));
  advance(previousRules, 100);
  assert.deepEqual(restoreResult(oldSave.campaign, oldSave.pending).log, previousRules.log);
  assert.ok(collect(loaded.campaign, 0, restored, null));
  assert.deepEqual(loaded.campaign.fatigue, { captain: 100, diva: 20 });
  assert.equal(collect(loaded.campaign, 0, restored, null), false);
  assert.equal(loaded.campaign.fatigue.diva, 20);
});

test('fatigue bands change at 30 and 70 and do not shift the card schedule', async () => {
  const { fightFor } = await vite.ssrLoadModule('/src/game/grid-combat/session.ts');
  const state = newCampaign();
  replaceGrid(state, 'captain', Array(9).fill('slash'));
  const unitAt = fatigue => {
    state.fatigue.captain = fatigue;
    return fightFor(state, 0, timingDefaults).units[0];
  };
  const low = unitAt(29), medium = unitAt(30), high = unitAt(70);
  assert.equal(medium.power, low.power * .95);
  assert.equal(unitAt(69).power, medium.power);
  assert.equal(high.power, low.power * .88);
  assert.equal(low.nextAt, high.nextAt);
  assert.equal(low.basicAt, high.basicAt);
  assert.ok(low.hp >= medium.hp && medium.hp > high.hp);
});

test('rest spends gold only on a tired unlocked crew member and leaves other crew unchanged', () => {
  const state = newCampaign();
  state.fatigue.captain = 20;
  assert.equal(restCrew(state, 'diva'), false);
  assert.equal(state.gold, 12);
  assert.equal(restCrew(state, 'captain'), true);
  assert.equal(state.fatigue.captain, 0);
  assert.equal(state.gold, 12 - restCost);
  assert.equal(restCrew(state, 'captain'), false);
  state.gold = 0;
  state.fatigue.captain = 20;
  assert.equal(restCrew(state, 'captain'), false);
  assert.equal(state.fatigue.captain, 20);
  const { fatigue, ...oldSave } = state;
  assert.equal(readCampaign(JSON.stringify(oldSave)).fatigue.captain, 0);
});

test('the developer campaign opens all stages, recipes and cards on a separate state', () => {
  const dev = newDeveloperCampaign();
  const normal = newCampaign();
  assert.equal(availableStages(dev), stages.length);
  assert.deepEqual(dev.unlocked, ['captain', 'diva', 'wanderer', 'giant']);
  assert.ok(Object.values(dev.copies).every(count => count >= 36));
  assert.ok(Object.values(dev.journal).every(level => level === 3));
  assert.ok(replaceGrid(dev, 'captain', full()));
  assert.equal(availableStages(normal), 1);
  assert.equal(normal.copies.slash, 2);
  assert.equal(normal.journal.bloom, undefined);
});

test('clearing a wave spawns the next pack on the same step while the card clock stays fixed', () => {
  const stage = { ...stages[0], waves: [{ at: 0, groups: [['guard', 1]] }, { at: 40, groups: [['guard', 2]] }] };
  const fight = rig(emptyGrid(), { stage, continuous: true, steadyEngagement: true });
  advance(fight, 0);
  fight.foes[0].hp = 1;
  fight.units[0].x = .63;
  fight.foes[0].x = .68;
  let last = 0;
  for (let i = 0; i < 120; i++) {
    advance(fight, .05);
    assert.ok(fight.units[0].x >= last);
    assert.ok(fight.foes.length || fight.outcome);
    last = fight.units[0].x;
  }
  const firstKill = fight.log.find(event => event.type === 'skill' && event.hits.some(hit => hit.defeated));
  const nextWave = fight.log.filter(event => event.type === 'wave').at(1);
  assert.equal(nextWave.time, firstKill.time);
  assert.ok(nextWave.time < 40);
  assert.deepEqual(fight.log.filter(event => event.type === 'slot').slice(0, 3).map(event => event.time), [0, 2, 4]);
  assert.ok(fight.units[0].x > .81);
});

test('a guard waits behind its row and fills the gap without sliding when the guard ahead falls', () => {
  const fight = rig(emptyGrid(), { stage: stages[0], continuous: true, steadyEngagement: true });
  advance(fight, 0);
  const [unit] = fight.units;
  const [lead, queued] = fight.foes;
  Object.assign(unit, { x: .5, y: .495, lane: .495 });
  Object.assign(lead, { x: .591, y: .495, lane: .495 });
  Object.assign(queued, { x: .677, y: .495, lane: .495 });

  queued.walking = approachEnemy(queued, unit, [lead, queued], .05);
  assert.equal(queued.walking, false);
  assert.equal(scene(fight, 0).state.enemies[1].action, 'ready');
  assert.ok(Math.abs(queued.x - .677) < 1e-8);

  lead.hp = 0;
  queued.walking = approachEnemy(queued, unit, [lead, queued], .05);
  assert.equal(queued.walking, true);
  assert.equal(scene(fight, 0).state.enemies[1].action, 'advance');
  assert.ok(Math.abs(queued.x - .669) < 1e-8);
  assert.equal(queued.y, .495);
});

test('small changes in enemy distance keep the same chase target and formation depth', () => {
  const fight = rig(emptyGrid(), { stage: stages[0], continuous: true, steadyEngagement: true });
  advance(fight, 0);
  const [unit] = fight.units;
  const [first, second] = fight.foes;
  unit.chasing = undefined;
  Object.assign(first, { x: .435, y: unit.lane + .12 });
  Object.assign(second, { x: .445, y: unit.lane - .12 });
  marchParty([unit], [first, second], 1, .05, true, true);
  assert.equal(unit.chasing, first.id);
  first.x += .018;
  marchParty([unit], [first, second], 1, .05, true, true);
  assert.equal(unit.chasing, first.id);
  assert.equal(unit.y, unit.lane);
  first.hp = 0;
  marchParty([unit], [first, second], 1, .05, true, true);
  assert.equal(unit.chasing, second.id);
});

test('forward movement holds clear of a boss even when tracking another foe', () => {
  const stage = { ...stages.at(-1), waves: [{ at: 0, groups: [['jailer', 1], ['guard', 1]] }] };
  const fight = rig(emptyGrid(), { stage, continuous: true, steadyEngagement: true });
  advance(fight, 0);
  const [unit] = fight.units;
  const [boss, guard] = fight.foes;
  Object.assign(boss, { x: unit.x + .16, y: unit.lane + .20 });
  Object.assign(guard, { x: unit.x + .19, y: unit.lane });
  unit.chasing = guard.id;
  const x = unit.x;
  marchParty([unit], [boss, guard], 1, .05, true, true);
  assert.equal(unit.chasing, guard.id);
  assert.equal(unit.x, x);
  assert.equal(unit.walking, false);
});

test('a rear reinforcement enters behind the crew, pursues to the right and is struck while facing left', () => {
  const stage = { ...stages[2], waves: [
    { at: 0, groups: [['guard', 1]] },
    { at: 50, groups: [['guard', 2]], rear: 'guard' },
  ] };
  const fight = rig(emptyGrid(), { stage, continuous: true, steadyEngagement: true });
  advance(fight, 0);
  fight.foes[0].hp = 1;
  fight.foes[0].x = .4;
  while (fight.wave < 2 && fight.time < 5) advance(fight, .05);
  const unit = fight.units[0];
  const flanker = fight.foes.find(foe => foe.x < unit.x);
  assert.ok(flanker);
  const entry = flanker.x;
  advance(fight, .1);
  assert.ok(flanker.x > entry);
  assert.equal(flanker.facing, 1);
  assert.equal(unit.facing, -1);
  for (let i = 0; i < 80 && (unit.skills.basic?.uses ?? 0) < 2; i++) advance(fight, .05);
  assert.ok(fight.log.some(event => event.type === 'skill' && event.hits.some(hit => hit.enemyId === flanker.id)));
});

test('previous marching saves with a pending result keep their original timed waves', async () => {
  const { fightFor, readSession, restoreResult } = await vite.ssrLoadModule('/src/game/grid-combat/session.ts');
  const state = newCampaign();
  replaceGrid(state, 'captain', ['slash','shot','ward','powder','remedy','anchor','cannon','slash',null]);
  const old = fightFor(state, 0, timingDefaults, true, false, false, entranceBeforeSwarm);
  advance(old, 100);
  const pendingReward = { stage: 0, timing: timingDefaults, keepDrops: false, marching: true };
  const loaded = readSession(JSON.stringify({ ...state, pendingReward }));
  assert.deepEqual(restoreResult(loaded.campaign, loaded.pending).log, old.log);
});

test('the report counts actual boss HP lost from direct and periodic hits, and effective healing for the caster', () => {
  const stage = { ...stages.at(-1), waves: [{ at: 0, groups: [['jailer', 1], ['guard', 1]] }] };
  const boards = newCampaign().boards;
  boards.captain = ['slash', 'slash', 'slash', null, null, null, null, null, null];
  boards.diva = ['remedy', 'remedy', 'remedy', 'remedy', null, null, null, null, null];
  const fight = rig(boards.captain, { stage, boards, formation: { captain: 'F2', diva: 'B2' },
    fatigue: { captain: 50 } });
  advance(fight, 0);
  const [captain, diva] = fight.units;
  assert.equal(diva.healing, 18);
  assert.equal(captain.healing, 0);
  assert.ok(captain.bossDamage > 0);
  const earlyDamage = captain.bossDamage;
  advance(fight, 1.1);
  assert.ok(fight.log.some(event => event.type === 'tick' && event.status === 'bleed'));
  assert.ok(captain.bossDamage > earlyDamage);
  const boss = fight.foes.find(foe => foe.kind === 'jailer');
  const teamBossDamage = () => fight.units.reduce((total, unit) => total + unit.bossDamage, 0);
  assert.equal(teamBossDamage(), boss.maxHp - boss.hp);
  boss.hp = 1;
  const before = teamBossDamage();
  advance(fight, 3);
  assert.equal(teamBossDamage() - before, 1);
  assert.ok(fight.units.every(unit => unit.damage >= unit.bossDamage));
});

test('a confirmed reward choice survives reload and is still granted only once at settlement', async () => {
  const { fightFor, readSession, restoreResult } = await vite.ssrLoadModule('/src/game/grid-combat/session.ts');
  const state = newCampaign();
  replaceGrid(state, 'captain', ['slash','shot','ward','powder','remedy','anchor','cannon','slash',null]);
  const snapshot = { stage: 0, timing: timingDefaults, keepDrops: false, marching: true, continuous: true,
    conditionStats: true, entranceSwarm: true, steadyEngagement: true };
  const pending = choice => readSession(JSON.stringify({ ...state, pendingReward: { ...snapshot, choice } }));
  assert.equal(pending(undefined).pending.choice, undefined);
  assert.equal(pending('lightning').pending.choice, undefined);
  const saved = pending('shot');
  assert.equal(saved.pending.choice, 'shot');
  assert.equal(saved.campaign.copies.shot, state.copies.shot);
  const fight = restoreResult(saved.campaign, saved.pending);
  const cardsBefore = saved.campaign.copies.shot;
  const automatic = rollDrops(saved.campaign, 0, fight).filter(id => id === 'shot').length;
  assert.ok(collect(saved.campaign, 0, fight, saved.pending.choice));
  assert.equal(saved.campaign.copies.shot, cardsBefore + automatic + 1);
  assert.equal(collect(saved.campaign, 0, fight, saved.pending.choice), false);
});

const storageFor = (initial = []) => {
  const entries = new Map(initial);
  return { getItem: key => entries.get(key) ?? null, setItem: (key, value) => entries.set(key, value) };
};

test('legacy campaign and pending reward migrate once without changing the old keys', () => {
  const campaign = newCampaign();
  campaign.boards.captain[3] = 'powder';
  const legacy = JSON.stringify({ ...campaign, pendingReward: {
    stage: 0, timing: timingDefaults, keepDrops: true, entranceSwarm: true,
  } });
  const oldStory = 'crimson-rose-crew.story.prison-entrance.v2';
  const storage = storageFor([[saveKey, legacy], [oldStory, '1']]);
  const saves = createCampaignSaves(storage);
  const first = saves.list();
  const migrated = first.slots[0];
  assert.equal(saves.recent(first), 0);
  assert.equal(migrated.introSeen, true);
  assert.equal(migrated.progress.boards.captain[3], 'powder');
  assert.equal(migrated.progress.pendingReward.entranceSwarm, true);
  assert.equal(storage.getItem(saveKey), legacy);
  assert.equal(storage.getItem(oldStory), '1');
  assert.ok(storage.getItem(saveBookKey));
  saves.remove(0, migrated.id);
  assert.equal(createCampaignSaves(storage).list().slots[0], null);
  assert.equal(createCampaignSaves(storageFor([[oldStory, '1']])).open(0).introSeen, true);
});

test('new slots start clean, backups stay separate, and replaced slots reject stale writes', () => {
  const saves = createCampaignSaves(storageFor());
  assert.equal(saves.recent(saves.list()), undefined);
  saves.create(0);
  const first = saves.open(0);
  first.progress.boards.captain[0] = 'slash';
  first.write(first.progress, true);
  saves.create(1);
  const second = saves.open(1);
  assert.equal(second.introSeen, false);
  assert.deepEqual(second.progress.boards.captain, emptyGrid());
  assert.equal(saves.recent(saves.list()), 1);

  const backup = saves.export(0);
  assert.throws(() => saves.import(1, backup), /이미 사용 중인 슬롯/);
  assert.throws(() => saves.import(2, '{}'), /세이브 파일/);
  assert.equal(saves.list().slots[2], null);
  saves.import(2, backup);
  assert.equal(saves.list().slots[2].introSeen, true);
  assert.equal(saves.open(2).progress.boards.captain[0], 'slash');
  const id = saves.list().slots[0].id;
  saves.remove(0, id);
  saves.create(0);
  assert.throws(() => first.write(first.progress, true), /다른 기록/);
  assert.throws(() => saves.remove(0, id), /다른 기록/);
  assert.deepEqual(saves.open(0).progress.boards.captain, emptyGrid());
});
