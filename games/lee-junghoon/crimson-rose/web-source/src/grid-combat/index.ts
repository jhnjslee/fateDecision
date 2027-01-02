import '../breakout/breakout.css';
import '../breakout/combat.css';
import { createStage } from '../breakout/stage';
import { createDungeonSound } from '../dungeon-sound';
import { CREW, type CrewId } from '../game/breakout';
import { combinations, recipeIds, recipes, timingDefaults, type Grid, type RecipeId, type TimingOptions } from '../game/grid-combat/board';
import {
  availableStages, buy, collect, exchange, newCampaign, newDeveloperCampaign, place, putCrew, previewGrid, quickGrid, replaceGrid, restCrew, rollDrops,
  sell, spare, upgrade,
} from '../game/grid-combat/campaign';
import { canEquip, cards, crewIds, isSkill, skillIds, stages, type Position, type SkillId } from '../game/grid-combat/catalog';
import { fightFor, readSession, restoreResult, type PendingReward } from '../game/grid-combat/session';
import { advance, attackNames, STEP, type Fight } from '../game/grid-combat/combat';
import { actionAt, combatBeats, trackActions, type BattleBeat, type SkillEvent } from './feedback';
import { displayTime, renderEvents, scene } from './presentation';
import { mountFormationDrag } from './formation-drag';
import { battleLine, button, gridView, previewChange } from './view';
import { isResultMetric, resultView, rewardView, type ResultMetric } from './result-view';
import { prep, type PrepPanel } from './prep-view';
import { showPrisonIntro } from './prison-intro';
import type { SaveSession } from '../game/grid-combat/saves';
import './grid.css';
import './battle.css';

interface Controls {
  exit(): void; sync(): void; sound(): boolean; reduced(): boolean;
}
export type BreakoutLaunch = SaveSession | 'developer';

export function mountGridCombat(root: HTMLElement, controls: Controls) {
  const sound = createDungeonSound();
  const cue = (key: Parameters<typeof sound.play>[0]) => { if (controls.sound()) sound.play(key); };
  let campaign = newCampaign(), data = campaign, timing = { ...timingDefaults };
  let phase: 'intro' | 'prep' | 'fight' | 'reward' | 'result' = 'prep';
  let intro: ReturnType<typeof showPrisonIntro> | undefined;
  let introSeen = false;
  let saveSession: SaveSession | undefined;
  let active = false, trial = false, developer = false, keepDrops = false, paused = false;
  let fight: Fight | undefined, renderer: ReturnType<typeof createStage> | undefined;
  let speed = 1, raf = 0, last = 0, stageIndex = 0;
  let finishAge = 0;
  let pendingBeats: BattleBeat[] = [];
  let crew: CrewId = 'captain', pick: string | undefined, focused: string | undefined;
  let note = '', selectedReward: SkillId | null = null, draft: Grid | undefined;
  let pendingReward: PendingReward | undefined;
  let reportMetric: ResultMetric = 'damage';
  let search = '', onlyAvailable = false, shownAt = -1;
  let panel: PrepPanel = 'stage', targetSlot: number | null = null, targetPosition: Position | null = null;
  const skillActions = new Map<CrewId, SkillEvent>();
  let combo: SkillEvent | undefined;
  let interrupt: { text: string; until: number } | undefined;
  let dropText = '', dropUntil = -1;
  root.innerHTML = `<div class="gp-content"></div><dialog class="pirate-dialog gp-dialog" aria-labelledby="gp-dialog-title"></dialog>`;
  const content = root.querySelector<HTMLElement>('.gp-content')!;
  const dialog = root.querySelector<HTMLDialogElement>('.gp-dialog')!;
  const cancelFormationDrag = mountFormationDrag(root, () => active && phase === 'prep' && !dialog.open, (member, position) => {
    crew = member;
    pick = focused = undefined;
    targetPosition = targetSlot = null;
    remember(() => putCrew(data, member, position));
    content.querySelector<HTMLElement>(`[data-position="${position}"]`)?.focus({ preventScroll: true });
  });

  function save() {
    if (trial || !saveSession) return;
    try { saveSession.write({ ...campaign, pendingReward }, introSeen); }
    catch { note = '이 브라우저에서는 진행을 저장할 수 없습니다.'; }
  }

  function filters() {
    const searchInput = root.querySelector<HTMLInputElement>('[data-card-search]');
    if (!searchInput) return;
    searchInput.value = search;
    root.querySelector<HTMLInputElement>('[data-equip-filter]')!.checked = onlyAvailable;
    for (const card of root.querySelectorAll<HTMLElement>('.gp-card')) {
      card.hidden = !!(search && !card.dataset.name?.includes(search)) || (onlyAvailable && card.dataset.usable !== 'true');
    }
  }

  function refresh() {
    cancelFormationDrag();
    const phaseBefore = root.dataset.phase;
    root.dataset.phase = phase;
    if (phase === 'prep') {
      const scrollTop = root.scrollTop;
      const prior = content.querySelector<HTMLElement>('.gp-tray');
      const scroll = prior?.dataset.panel === panel ? prior.querySelector('.gp-tray-body')?.scrollTop : undefined;
      const searchOpen = prior?.querySelector<HTMLDetailsElement>('.gp-card-search')?.open;
      content.innerHTML = prep({ state: data, stageIndex, crew, timing, pick, focused, targetSlot, targetPosition, panel, note, trial, developer, keepDrops });
      if (scroll) content.querySelector('.gp-tray-body')!.scrollTop = scroll;
      const searchDetails = content.querySelector<HTMLDetailsElement>('.gp-card-search');
      if (searchDetails && (searchOpen || search || onlyAvailable)) searchDetails.open = true;
      filters();
      drawPreview();
      if (phaseBefore === phase) root.scrollTop = scrollTop;
    } else if (phase === 'reward' && fight) {
      const drops = trial ? [] : rollDrops(data, stageIndex, fight, keepDrops);
      content.innerHTML = rewardView(fight, data, drops, selectedReward, trial);
    } else if (phase === 'result' && fight) {
      const retainedDrops = fight.outcome === 'loss' && !trial ? rollDrops(data, stageIndex, fight, keepDrops) : [];
      content.innerHTML = resultView(fight, trial, reportMetric, retainedDrops);
    }
    if (phaseBefore !== phase) {
      root.scrollTop = 0;
      content.querySelector<HTMLElement>('[data-post-heading]')?.focus({ preventScroll: true });
    }
  }

  function modal(title: string, html: string) {
    dialog.innerHTML = `<header><h2 id="gp-dialog-title">${title}</h2>${button('close', '닫기')}</header><div class="gp-dialog-body">${html}</div>`;
    if (!dialog.open) dialog.showModal();
  }

  function remember(change: () => boolean) {
    const discoveries = recipeIds.filter(id => data.journal[id] === 3);
    if (change()) {
      const found = recipeIds.filter(id => data.journal[id] === 3 && !discoveries.includes(id));
      note = found.length ? `발견 · ${found.map(id => recipes[id].name).join(' · ')} · 스킬북 등록` : '';
      focused = found.length ? combinations(data.boards[crew], timing.diagonal).find(match => match.recipe === found[0])?.key : undefined;
      cue(found.length ? 'reveal' : 'equip');
      pick = undefined; targetSlot = null; save(); refresh();
    } else {
      note = '남은 카드 수량과 사용 조건을 확인하세요.';
      refresh();
    }
  }

  function drawPreview() {
    const old = content.querySelector('.gp-slot-preview');
    if (old) old.textContent = '';
    content.querySelectorAll('.gp-target,.gp-preview-cell').forEach(el => el.classList.remove('gp-target', 'gp-preview-cell'));
    if (!pick) return;
    const canPut = pick.startsWith('card:') || pick.startsWith('slot:');
    if (canPut) content.querySelectorAll('[data-slot]').forEach(el => el.classList.add('gp-target'));
  }

  function dropOn(slot: number) {
    if (phase !== 'prep') return;
    const id = pick?.slice(5);
    if (pick?.startsWith('card:') && isSkill(id)) {
      remember(() => place(data, crew, slot, id));
    } else if (pick?.startsWith('slot:')) {
      const from = Number(id);
      if (from === slot) { pick = undefined; targetSlot = null; refresh(); }
      else remember(() => exchange(data, crew, from, slot));
    } else {
      panel = 'cards';
      targetSlot = slot;
      if (data.boards[crew][slot]) pick = 'slot:' + slot;
      refresh();
    }
  }

  function changeToTrial(value: boolean) {
    trial = value;
    stageIndex = 0; crew = 'captain'; pick = focused = undefined; note = '';
    panel = value ? 'options' : 'stage'; targetSlot = targetPosition = null;
    data = value ? newCampaign() : campaign;
    if (value) {
      data.unlocked = [...crewIds];
      data.copies = Object.fromEntries(skillIds.map(id => [id, id === 'slash' ? 36 : 12]));
      data.gold = 180;
      note = '훈련 카드와 보상은 본편에 저장되지 않습니다.';
      panel = 'options';
    }
    refresh();
  }

  function battle() {
    if (phase !== 'prep' || !Object.values(data.formation).length) return;
    cancelFormationDrag();
    fight = fightFor(data, stageIndex, timing);
    phase = 'fight'; root.dataset.phase = phase;
    paused = false; speed = 1; last = 0; shownAt = -1;
    finishAge = 0; pendingBeats = [];
    selectedReward = null; reportMetric = 'damage'; skillActions.clear();
    combo = interrupt = undefined; dropUntil = -1;
    content.innerHTML = `<section class="gp-fight">
      <aside class="gp-battle-rail" aria-label="스테이지와 선원">
        <div class="gp-stage-name"><small id="gp-wave"></small><h1>${fight.stage.name}</h1></div>
        <div class="gp-fighters">${fight.units.map(unit => `<button type="button" class="gp-fighter" data-gp="inspect" data-crew="${unit.id}" aria-label="${CREW[unit.id].name} 카드판 보기"></button>`).join('')}</div>
      </aside>
      <header class="gp-header"><span id="gp-clock"></span><nav aria-label="전투 조작">${button('speed', '×1', 'aria-label="배속 1배"')}
          ${button('pause', 'Ⅱ', 'aria-label="일시정지" title="일시정지" aria-pressed="false"')}</nav></header>
      <div class="gp-arena"><canvas aria-label="자동 전투 전장"></canvas>
        <div class="gp-notices">
          <div class="gp-signal" id="gp-boss"></div>
          <div class="gp-signal" id="gp-warning"></div>
          <div class="gp-signal" id="gp-interrupt"></div>
          <div class="gp-signal" id="gp-combo"></div>
          <div class="gp-signal" id="gp-drop"></div>
        </div></div>
    </section>`;
    const arena = createStage(content.querySelector('canvas')!, content.querySelector<HTMLElement>('.gp-battle-rail')!);
    renderer = arena;
    renderHud(fight);
    root.scrollTop = 0; controls.sync(); cue('ready');
    void arena.ready(fight.stage.area).catch(() => {}).then(() => {
      if (active && phase === 'fight' && renderer === arena) raf = requestAnimationFrame(frame);
    });
  }

  function renderHud(f: Fight) {
    content.querySelector('#gp-wave')!.textContent = `웨이브 ${f.wave} / ${f.stage.waves.length}`;
    content.querySelector('#gp-clock')!.textContent = `${f.time.toFixed(1)}초 · ${f.kills} 처치`;
    const warning = f.foes.filter(foe => foe.warning).sort((a, b) => a.warning!.until - b.warning!.until)[0];
    const tell = warning?.warning;
    content.querySelector('#gp-warning')!.textContent = tell ? `${attackNames[tell.pattern]} → ${CREW[tell.target].name} · ${(tell.until - f.time).toFixed(1)}초` : '';
    const lastCombo = actionAt(combo, f.time);
    content.querySelector('#gp-combo')!.textContent = lastCombo ? '조합 · ' + lastCombo.text : '';
    content.querySelector('#gp-interrupt')!.textContent = interrupt && f.time < interrupt.until ? interrupt.text : '';
    content.querySelector('#gp-drop')!.textContent = f.time < dropUntil ? dropText : '';
    const boss = f.foes.find(foe => foe.kind === 'jailer');
    content.querySelector('#gp-boss')!.textContent = boss ? `간수장 ${boss.hp} / ${boss.maxHp}` : '';
    for (const unit of f.units) {
      const el = content.querySelector<HTMLElement>(`.gp-fighter[data-crew="${unit.id}"]`)!;
      const action = unit.hp ? actionAt(skillActions.get(unit.id), f.time) : undefined;
      el.innerHTML = battleLine(unit, f, action);
      el.dataset.action = action?.recipe ? 'combo' : action && action.id !== 'basic' ? 'skill' : '';
      el.dataset.down = String(!unit.hp);
      el.dataset.slot = unit.slot === null ? '' : String(unit.slot + 1);
    }
  }

  function frame(now: number) {
    if (!active || phase !== 'fight' || !fight || !renderer) return;
    const dt = last ? Math.min(.12, (now - last) / 1000) : 0;
    last = now;
    const wasFinished = !!fight.outcome;
    const playing = !document.hidden && (wasFinished || !paused && !dialog.open);
    const events = playing ? advance(fight, dt * speed) : [];
    if (wasFinished && playing) finishAge += dt;
    trackActions(skillActions, events);
    for (const event of events) {
      if (event.type === 'skill' && event.recipe) combo = event;
      else if (event.type === 'interrupt') { interrupt = { text: event.text, until: event.time + 1.6 }; cue('guardClang'); }
      else if (event.type === 'drop') { dropText = event.text; dropUntil = fight.time + 1.3; cue('treasure'); }
      else if (event.type === 'down') cue('fall');
    }
    const visuals = renderEvents(fight, events);
    const reduced = controls.reduced();
    const tail = Math.min(STEP, Math.max(0, fight.carry)) + finishAge;
    if (!controls.sound()) pendingBeats = [];
    else if (playing) {
      const presentedAt = fight.time + tail;
      pendingBeats.push(...combatBeats(visuals));
      const ready = pendingBeats.filter(beat => beat.time <= presentedAt).sort((a, b) => b.priority - a.priority);
      pendingBeats = pendingBeats.filter(beat => beat.time > presentedAt);
      for (const beat of ready.slice(0, 3)) cue(beat.cue);
    }
    const { state, party } = scene(fight, stageIndex);
    renderer.draw(state, visuals, fight.time + finishAge, playing ? dt : 0, reduced, tail, party);
    if (events.length || fight.time - shownAt >= .1 || shownAt < 0) {
      shownAt = fight.time; renderHud(fight);
    }
    if (fight.outcome && !wasFinished && !trial) {
      pendingReward = { stage: stageIndex, timing: { ...timing }, keepDrops, marching: true, continuous: true,
        conditionStats: fight.conditionStats, steadyEngagement: fight.steadyEngagement, entranceSwarm: stageIndex === 0 };
      save();
    }
    if (fight.outcome && finishAge >= (reduced ? .30 : .60)) {
      dialog.close(); renderer.dispose(); renderer = undefined;
      phase = fight.outcome === 'win' ? 'reward' : 'result';
      pendingBeats = [];
      cue(fight.outcome === 'win' ? 'waveEnd' : 'loss');
      controls.sync();
      refresh();
    } else raf = requestAnimationFrame(frame);
  }

  function leaveBattle() {
    if (phase !== 'fight' || fight?.outcome) return;
    cancelAnimationFrame(raf);
    renderer?.dispose(); renderer = undefined;
    dialog.close(); fight = undefined; phase = 'prep'; paused = false; pendingBeats = [];
    controls.sync(); refresh();
  }

  function openPrisonIntro(recordCompletion: boolean) {
    phase = 'intro';
    root.dataset.phase = phase;
    root.scrollTop = 0;
    intro = showPrisonIntro(content, next => {
      if (recordCompletion) {
        introSeen = true;
        save();
      }
      intro = undefined;
      phase = next;
      refresh();
      root.focus({ preventScroll: true });
      controls.sync();
    }, { reduced: controls.reduced(), sound: cue });
    intro.focus();
    controls.sync();
  }

  function setPaused(value: boolean) {
    paused = value;
    const toggle = content.querySelector<HTMLButtonElement>('[data-gp="pause"]');
    if (!toggle) return;
    toggle.textContent = paused ? '▶' : 'Ⅱ';
    toggle.title = paused ? '전투 계속' : '일시정지';
    toggle.setAttribute('aria-label', toggle.title);
    toggle.setAttribute('aria-pressed', String(paused));
    controls.sync();
  }

  function action(node: HTMLButtonElement) {
    const name = node.dataset.gp, id = node.dataset.card, recipe = node.dataset.recipe as RecipeId;
    if (name === 'close') { dialog.close(); controls.sync(); return; }
    if (name === 'title') { controls.exit(); return; }
    if (phase === 'fight') {
      if (fight?.outcome) return;
      if (name === 'speed') {
        speed = speed === 1 ? 2 : 1;
        node.textContent = '×' + speed;
        node.setAttribute('aria-label', `배속 ${speed}배`);
      }
      if (name === 'pause') setPaused(!paused);
      if (name === 'inspect' && fight) {
        const unit = fight.units.find(unit => unit.id === node.dataset.crew);
        if (unit) modal(CREW[unit.id].name, gridView(fight.boards[unit.id], data, fight.timing, unit.index, undefined, undefined, true));
        controls.sync();
      }
      if (name === 'retreat') leaveBattle();
      return;
    }
    if (phase === 'reward' && fight) {
      if (name === 'reward' && isSkill(id) && fight.stage.rewards.includes(id)) {
        selectedReward = id; refresh();
      } else if (name === 'confirm-reward' && selectedReward) {
        if (pendingReward) {
          pendingReward = { ...pendingReward, choice: selectedReward };
          save();
        }
        phase = 'result';
        cue('treasure'); refresh();
      }
      return;
    }
    if (phase === 'result' && fight) {
      if (name === 'metric' && isResultMetric(node.dataset.metric)) {
        reportMetric = node.dataset.metric; refresh();
      }
      if (name === 'settle') {
        if (!trial && !collect(data, stageIndex, fight, selectedReward, keepDrops)) return;
        if (!trial && fight.outcome === 'win') {
          note = stages[stageIndex].recruit ? `정비 완료 · ${CREW[stages[stageIndex].recruit!].name} 출전 가능` : '정비 완료';
        }
        if (!trial && fight.outcome === 'win' && stageIndex + 1 < availableStages(data)) stageIndex++;
        pendingReward = undefined;
        save(); fight = undefined; selectedReward = null; panel = 'stage'; targetSlot = null; phase = 'prep'; refresh();
      }
      return;
    }
    if (name !== 'crew' && name !== 'position') targetPosition = null;
    switch (name) {
      case 'prison-story':
        if (stageIndex === 0) openPrisonIntro(!trial);
        break;
      case 'stage-info': panel = 'stage'; pick = undefined; targetSlot = null; refresh(); break;
      case 'cards': panel = 'cards'; refresh(); break;
      case 'favorites': panel = 'favorites'; refresh(); break;
      case 'options': panel = 'options'; refresh(); break;
      case 'crew': {
        crew = node.dataset.crew as CrewId; panel = 'cards'; pick = focused = undefined; targetSlot = null;
        const destination = targetPosition;
        targetPosition = null;
        if (destination) remember(() => putCrew(data, crew, destination));
        else refresh();
        break;
      }
      case 'position': {
        const position = node.dataset.position as Position;
        targetPosition = targetPosition === position ? null : position;
        pick = focused = undefined;
        targetSlot = null;
        refresh();
        break;
      }
      case 'cancel-position': refresh(); break;
      case 'unseat': remember(() => putCrew(data, crew, null)); break;
      case 'rest':
        if (restCrew(data, crew)) {
          note = CREW[crew].name + ' · 피로 회복';
          save(); refresh();
        }
        break;
      case 'card':
        if (isSkill(id) && canEquip(id, crew) && spare(data, id) > 0) {
          pick = pick === 'card:' + id ? undefined : 'card:' + id;
          note = ''; refresh();
        }
        break;
      case 'slot': dropOn(Number(node.dataset.slot)); break;
      case 'equip-target': if (targetSlot !== null && pick?.startsWith('card:')) dropOn(targetSlot); break;
      case 'return-card': if (pick?.startsWith('slot:')) remember(() => place(data, crew, Number(pick!.slice(5)), null)); break;
      case 'combos':
        panel = panel === 'combos' ? 'cards' : 'combos'; focused = pick = undefined; targetSlot = null; refresh(); break;
      case 'highlight': focused = focused === node.dataset.matchKey ? undefined : node.dataset.matchKey; refresh(); break;
      case 'book': panel = 'book'; refresh(); break;
      case 'hold': panel = 'manage'; refresh(); break;
      case 'summary': panel = 'party'; refresh(); break;
      case 'favorite':
        data.favorite = data.favorite.includes(recipe) ? data.favorite.filter(id => id !== recipe) : [...data.favorite, recipe];
        save(); refresh(); break;
      case 'goal': data.goal = data.goal === recipe ? null : recipe; save(); refresh(); break;
      case 'quick':
        draft = quickGrid(data, crew, recipe, Number(node.dataset.pattern));
        if (draft) modal('빠른 배치 미리보기', previewChange(data, crew, draft, timing));
        break;
      case 'apply':
        if (draft) { dialog.close(); remember(() => replaceGrid(data, crew, draft!)); draft = undefined; }
        break;
      case 'preset-save':
        data.presets[crew] = data.boards[crew].slice(); save(); note = '카드판 저장 완료'; refresh(); break;
      case 'preset-load':
        draft = data.presets[crew]?.slice();
        if (draft) modal('프리셋 미리보기', previewChange(data, crew, draft, timing));
        break;
      case 'buy': case 'sell': case 'upgrade':
        if (isSkill(id) && ({ buy, sell, upgrade }[name])(data, id)) {
          cue('treasure'); save(); refresh();
        }
        break;
      case 'trial': changeToTrial(true); break;
      case 'campaign': changeToTrial(false); break;
      case 'practice-preset': {
        if (!trial) break;
        const board = Array<SkillId>(9).fill('slash');
        if (node.dataset.preset === 'bloom') board[4] = 'anchor';
        remember(() => replaceGrid(data, crew, board)); break;
      }
      case 'fight': battle(); break;
    }
  }

  root.addEventListener('click', event => {
    const target = (event.target as Element).closest<HTMLButtonElement>('button[data-gp]');
    if (!active || phase === 'intro' || !target || target.disabled) return;
    const before = dialog.open;
    const selector = `[data-gp="${target.dataset.gp}"]` +
      Object.entries(target.dataset).filter(([key]) => ['crew', 'slot', 'position', 'card', 'matchKey', 'metric'].includes(key))
        .map(([key, value]) => `[data-${key === 'matchKey' ? 'match-key' : key}="${value}"]`).join('');
    action(target);
    if (!before && !dialog.open && !target.isConnected && (phase === 'prep' || phase === 'reward' || phase === 'result')) root.querySelector<HTMLElement>(selector)?.focus({ preventScroll: true });
  });
  root.addEventListener('input', event => {
    if (!(event.target instanceof HTMLInputElement)) return;
    if (event.target.hasAttribute('data-card-search')) search = event.target.value;
    else if (event.target.hasAttribute('data-equip-filter')) onlyAvailable = event.target.checked;
    else return;
    filters();
  });
  root.addEventListener('change', event => {
    const input = event.target as HTMLInputElement | HTMLSelectElement;
    switch (input.dataset.change) {
      case 'stage': {
        const selected = Number(input.value);
        if (!Number.isInteger(selected) || selected < 0 || selected >= (trial ? stages.length : availableStages(data))) return;
        stageIndex = selected; panel = 'stage'; pick = focused = undefined; targetSlot = targetPosition = null;
        break;
      }
      case 'cycle': timing.cycle = Number(input.value) as TimingOptions['cycle']; break;
      case 'start': timing.start = Number(input.value) as TimingOptions['start']; break;
      case 'diagonal': timing.diagonal = input.value as TimingOptions['diagonal']; break;
      case 'comboMode': timing.comboMode = input.value as TimingOptions['comboMode']; break;
      case 'bloomStart': timing.bloomStart = input.value as TimingOptions['bloomStart']; break;
      case 'stagger': timing.stagger = (input as HTMLInputElement).checked; break;
      case 'keepDrops': keepDrops = (input as HTMLInputElement).checked; break;
      default: return;
    }
    refresh();
  });
  root.addEventListener('dragstart', event => {
    const node = (event.target as Element).closest<HTMLElement>('[draggable=true]');
    if (!node || phase !== 'prep') return;
    pick = node.dataset.card ? 'card:' + node.dataset.card : 'slot:' + node.dataset.slot;
    event.dataTransfer?.setData('text/plain', pick);
    drawPreview();
  });
  function showPlacement(slot: number) {
    if (!pick || phase !== 'prep') return;
    const original = data.boards[crew];
    const board = original.slice();
    const id = pick.slice(5);
    if (pick.startsWith('card:') && isSkill(id)) board[slot] = id;
    else if (pick.startsWith('slot:')) {
      const source = Number(id);
      [board[source], board[slot]] = [board[slot], board[source]];
    }
    const proposed = previewGrid(data, crew, board);
    const list = combinations(original, timing.diagonal);
    const changed = combinations(board, timing.diagonal);
    const out = [
      ...changed.filter(match => !list.some(old => old.key === match.key)).map(match => '+ ' + recipes[match.recipe].name),
      ...list.filter(match => !changed.some(current => current.key === match.key)).map(match => '− ' + recipes[match.recipe].name),
    ];
    const preview = content.querySelector<HTMLElement>('.gp-slot-preview')!;
    preview.textContent = proposed.allowed ? out.join(' · ') || `${slot + 1}번 · ${board[slot] ? cards[board[slot]!].name : '빈칸'}` : '배치할 수 없습니다.';
    content.querySelectorAll('[data-slot]').forEach(element => element.classList.toggle('gp-preview-cell',
      proposed.allowed && changed.some(match => match.cells.includes(slot) && match.cells.includes(Number((element as HTMLElement).dataset.slot)))));
  }
  root.addEventListener('pointerover', event => {
    const target = (event.target as Element).closest<HTMLElement>('.gp-editor [data-slot]');
    if (target) showPlacement(Number(target.dataset.slot));
  });
  root.addEventListener('focusin', event => {
    const target = (event.target as Element).closest<HTMLElement>('.gp-editor [data-slot]');
    if (target) showPlacement(Number(target.dataset.slot));
  });
  root.addEventListener('dragover', event => {
    const target = (event.target as Element).closest<HTMLElement>('.gp-editor [data-slot]');
    if (!pick || !target) return;
    event.preventDefault();
    showPlacement(Number(target.dataset.slot));
  });
  root.addEventListener('drop', event => {
    const button = (event.target as Element).closest<HTMLElement>('[data-slot]');
    if (!button || !pick) return;
    event.preventDefault(); dropOn(Number(button.dataset.slot));
  });
  root.addEventListener('dragend', () => { if (pick) { pick = undefined; drawPreview(); } });
  root.addEventListener('contextmenu', event => {
    const button = (event.target as Element).closest<HTMLElement>('[data-slot]');
    if (!button || phase !== 'prep' || dialog.open) return;
    event.preventDefault(); remember(() => place(data, crew, Number(button.dataset.slot), null));
  });
  dialog.addEventListener('close', () => { draft = undefined; controls.sync(); });
  document.addEventListener('visibilitychange', () => {
    if (active && phase === 'fight' && document.hidden && !fight?.outcome) {
      setPaused(true);
    }
  });

  return {
    show(launch: BreakoutLaunch) {
      if (active) return;
      active = true;
      developer = launch === 'developer';
      saveSession = launch === 'developer' ? undefined : launch;
      introSeen = saveSession?.introSeen ?? false;
      const saved = readSession(saveSession ? JSON.stringify(saveSession.progress) : null);
      campaign = saved.campaign;
      pendingReward = saved.pending;
      data = campaign; timing = { ...timingDefaults }; phase = 'prep'; trial = false; keepDrops = false;
      paused = false; note = ''; crew = 'captain'; selectedReward = null; reportMetric = 'damage';
      panel = 'stage'; targetSlot = targetPosition = null;
      stageIndex = Math.min(campaign.cleared, stages.length - 1);
      if (developer) {
        trial = true;
        stageIndex = 0;
        pendingReward = undefined;
        data = newDeveloperCampaign();
        refresh(); root.focus({ preventScroll: true }); controls.sync();
        return;
      }
      if (pendingReward) {
        fight = restoreResult(campaign, pendingReward);
        if (fight) {
          selectedReward = fight.outcome === 'win' ? pendingReward.choice ?? null : null;
          phase = fight.outcome === 'win' && !selectedReward ? 'reward' : 'result';
          stageIndex = pendingReward.stage; timing = pendingReward.timing; keepDrops = pendingReward.keepDrops;
        } else {
          pendingReward = undefined;
        }
      }
      if (!introSeen && phase === 'prep' && campaign.cleared === 0) {
        openPrisonIntro(true);
        return;
      }
      refresh(); root.focus({ preventScroll: true }); controls.sync();
    },
    hide() {
      cancelFormationDrag();
      intro?.dispose(); intro = undefined;
      active = false; cancelAnimationFrame(raf); renderer?.dispose(); renderer = undefined; fight = undefined;
      saveSession = undefined;
      pendingBeats = [];
      dialog.close(); pick = focused = undefined;
    },
    music() {
      return { track: (phase === 'fight' ? stages[stageIndex].id === 'jailer' ? 'guardCaptain' : 'battle' : 'menu') as 'guardCaptain' | 'battle' | 'menu',
        paused: paused || dialog.open };
    },
    handleKey(event: KeyboardEvent) {
      if (phase === 'intro') {
        if (event.key === 'Escape' && !event.repeat) {
          event.preventDefault();
          controls.exit();
        } else intro?.handleKey(event);
        return;
      }
      if (event.key !== 'Escape' || dialog.open || event.repeat) return;
      event.preventDefault();
      if (cancelFormationDrag()) return;
      if (phase === 'fight') {
        if (fight?.outcome) return;
        modal('전투 일시정지', `${button('close', '전투 계속', '', true)} ${button('retreat', '정비로 돌아가기')}`); controls.sync();
      } else if (targetPosition) { targetPosition = null; refresh(); }
      else if (pick) { pick = undefined; refresh(); }
      else if (phase === 'prep' && panel !== 'stage') { panel = 'stage'; targetSlot = null; refresh(); }
      else if (phase === 'prep') controls.exit();
    },
  };
}
