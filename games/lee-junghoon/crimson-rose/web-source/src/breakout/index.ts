import './breakout.css';
import './combat.css';
import './board.css';
import { detail } from './links';
import { skillName } from './cards';
import { enemyBrief } from './scout';
import { hitStop } from './motion';
import { bindViewport } from './viewport';
import { createBreakoutRun, restoreBreakoutRun, STEP_SECONDS, type BreakoutRun, type BreakoutSnapshot } from '../game/breakout';
import { createDungeonSound, type DungeonCue } from '../dungeon-sound';
import { readDungeonFeel } from '../dungeon-feel';
import { preparePirateSliders } from '../pirate-ui';
import { createStage } from './stage';
import { bindBoard } from './board-input';
import { createBattleHud } from './battle-hud';
import { battleView, emptyBook, guide, hud, planning, result, rewards, rewardSummary, tally, type RecordBook } from './view';

interface Controls {
  sound(): boolean;
  setSound(value: boolean): void;
  bgmEnabled(): boolean;
  setBgmEnabled(value: boolean): void;
  volume(): number;
  previewVolume(value: number): void;
  saveVolume(): void;
  reduced(): boolean;
  setReduced(value: boolean): void;
  language(): 'ko' | 'en';
  setLanguage(value: 'ko' | 'en'): void;
  sync(): void;
  exit(): void;
}

const key = 'crimson-rose-crew.breakout.v1';
const newSeed = () => Math.floor(Math.random() * 0x100000000);

function loadRun(): { run: BreakoutRun; book: RecordBook } | undefined {
  try {
    const saved = JSON.parse(localStorage.getItem(key) ?? 'null');
    const run = restoreBreakoutRun(saved?.checkpoint);
    if (!run || !['planning', 'reward'].includes(run.snapshot().phase)) return;
    const book = emptyBook();
    for (const name of Object.keys(book) as (keyof RecordBook)[]) {
      const value = saved.book?.[name];
      if (Number.isFinite(value) && value >= 0 && value < 1e8) book[name] = value;
    }
    return { run, book };
  } catch { return; }
}

export function mountBreakout(root: HTMLElement, controls: Controls) {
  const layout = bindViewport(root);
  const sound = createDungeonSound();
  const cue = (name: DungeonCue) => { if (controls.sound()) sound.play(name); };
  const prefersReduced = window.matchMedia('(prefers-reduced-motion: reduce)');
  const reduced = () => controls.reduced() || prefersReduced.matches;
  let run = createBreakoutRun(newSeed());
  let book = emptyBook();
  let state = run.snapshot();
  let active = false, speed = 1, prize = 0, lastTime = 0, elapsed = 0, frame = 0;
  let stage: ReturnType<typeof createStage> | undefined;
  let tracker: ReturnType<typeof createBattleHud> | undefined;
  let finishAfter = 0, lastPaint = -1, freezeUntil = 0;
  let held: ReturnType<BreakoutRun['advance']> = [];
  let renderTime = 0;
  let saveAvailable = true;
  root.innerHTML = `<canvas class="rb-stage" aria-label="감옥 탈출 자동 전투"></canvas>
    <div class="rb-screen"></div><dialog class="pirate-dialog rb-menu" aria-labelledby="rb-dialog-title"></dialog>`;
  const screen = root.querySelector<HTMLElement>('.rb-screen')!;
  const canvas = root.querySelector<HTMLCanvasElement>('canvas')!;
  const dialog = root.querySelector<HTMLDialogElement>('dialog')!;
  const board = bindBoard(root, { run: () => run, cue, changed: () => { save(); render(); } });

  function sync() {
    sound.environment(active && !document.hidden && !dialog.open && controls.sound() && state.phase !== 'defeat');
    controls.sync();
  }

  function save() {
    try {
      if (state.phase === 'defeat' || state.phase === 'victory') localStorage.removeItem(key);
      else localStorage.setItem(key, JSON.stringify({ checkpoint: run.checkpoint(), book }));
      saveAvailable = true;
    } catch { saveAvailable = false; }
  }

  function render() {
    const phaseBefore = root.dataset.phase;
    state = run.snapshot();
    const phase = state.phase;
    lastPaint = -1;
    layout(state.crew.length);
    root.dataset.phase = phase;
    root.dataset.wave = String(state.wave);
    root.dataset.reduced = String(reduced());
    root.style.setProperty('--crew-count', String(state.crew.length));
    const scene = phase === 'planning' ? planning(state) : phase === 'battle' ? battleView(state)
      : phase === 'reward' ? rewards(state) : result(state, book);
    screen.innerHTML = (phase === 'planning' || phase === 'battle' ? hud(state, speed) : '') + scene;
    if (phase !== phaseBefore) {
      // DOM replacements should not retain a focused button from a previous scene.
      root.focus({ preventScroll: true });
      board.resetPage();
      held = []; freezeUntil = renderTime = 0;
      if (phase === 'planning' || phase === 'battle') stage?.clear();
    }
    tracker = phase === 'battle' ? createBattleHud(screen, state, cue) : undefined;
    if (phase === 'planning') board.preview();
    if (phase === 'reward') prize = 0;
    sync();
  }

  function loop(now: number) {
    if (!active) return;
    frame = requestAnimationFrame(loop);
    const dt = lastTime ? Math.min(.2, (now - lastTime) / 1000) : 0;
    lastTime = now;
    if (document.hidden || dialog.open) return;
    elapsed += dt;
    if (finishAfter) {
      if (elapsed >= finishAfter) { finishAfter = 0; render(); }
      else stage!.draw(state, [], elapsed, dt, reduced(), elapsed - lastPaint);
      return;
    }
    if (state.phase === 'battle') {
      const events = run.advance(dt * speed);
      state = run.snapshot();
      tracker?.refresh(state, events);
      // Fill the fractional 50 ms tick for motion only. Game time always belongs to the simulation.
      renderTime = Math.max(state.time, Math.min(state.time + STEP_SECONDS, renderTime + dt * speed));
      // Pause the painted frame only. Even at ×2 the simulation, event stream
      // and boss clock keep advancing, and no impacts are lost during the hold.
      if (elapsed < freezeUntil && state.phase === 'battle' && !events.some(e => e.type === 'telegraph')) {
        held.push(...events);
        return;
      }
      stage!.draw(state, held.length ? held.concat(events) : events, elapsed, dt, reduced(), renderTime - state.time);
      held = [];
      if (!reduced() && elapsed > freezeUntil + .42) {
        const stop = hitStop(events);
        if (stop) freezeUntil = elapsed + stop;
      }
      if (state.phase !== 'battle') {
        lastPaint = elapsed;
        book = tally(book, state);
        save();
        cue(state.phase === 'defeat' ? 'loss' : 'waveEnd');
        finishAfter = elapsed + (reduced() ? .18 : .58);
      }
    } else if (elapsed - lastPaint >= 1 / (reduced() ? 10 : 28)) {
      lastPaint = elapsed;
      if (state.phase === 'planning') stage!.draw(state, [], elapsed, dt, reduced());
      else stage!.tableau(state, elapsed, reduced());
    }
  }

  function closeMenu() {
    if (dialog.open) {
      controls.saveVolume();
      dialog.close();
      lastTime = 0;
      sync();
    }
  }

  function menu(kind: 'menu' | 'guide' | 'restart' | 'detail' | 'enemies') {
    const card = board.selected()?.id;
    if (kind !== 'detail') board.cancel();
    if (state.phase === 'planning' && !dialog.open) board.preview();
    const title = kind === 'detail' && card ? skillName(state, card) : kind === 'enemies' ? state.encounter.name : kind === 'guide' ? '배치 안내' : kind === 'restart' ? '처음부터 다시 시작할까요?' : state.phase === 'battle' ? '일시정지' : '메뉴';
    const checked = (value: boolean) => value ? 'checked' : '';
    const settings = `<div class="pirate-parchment rb-settings">
      <label>효과음<input type="checkbox" data-pref="sound" class="pirate-checkbox" ${checked(controls.sound())}></label>
      <label>배경음악<input type="checkbox" data-pref="bgm" class="pirate-checkbox" ${checked(controls.bgmEnabled())}></label>
      <label>배경음악 음량<input type="range" data-pref="volume" min="0" max="100" value="${controls.volume()}"></label>
      <label>전투 효과 줄이기<input type="checkbox" data-pref="reduced" class="pirate-checkbox" ${checked(controls.reduced())}></label>
      <label>언어<select data-pref="language"><option value="ko">한국어</option><option value="en">English</option></select></label>
    </div><div class="rb-save">${!saveAvailable ? '브라우저 저장 불가 · 이 탭에서만 진행됩니다.' :
      state.phase === 'battle' ? '나가면 전투 직전 배치부터 이어집니다.' : '배치와 보상은 자동 저장됩니다.'}</div>`;
    dialog.innerHTML = `<div class="rb-menu-head"><h2 class="pirate-title" id="rb-dialog-title">${title}</h2>
      <button type="button" class="pirate-button" data-pirate-button="close" data-rb="resume" aria-label="닫기"></button></div>
      ${kind === 'enemies' ? enemyBrief(state) : kind === 'detail' && card ? detail(state, card) : kind === 'guide' ? guide : kind === 'restart' ? '<div class="rb-save">이번 탈출의 동료와 카드가 초기화됩니다.</div>' : settings}
      <div class="rb-actions">${kind === 'menu' ? '<button class="pirate-button" data-rb="title">타이틀로</button><button class="pirate-button" data-rb="restart">다시 시작</button>' : ''}
      ${kind === 'restart' ? '<button class="pirate-button" data-rb="menu">취소</button><button class="pirate-button" data-pirate-button="primary" data-rb="retry">다시 도전</button>'
      : `<button class="pirate-button" data-pirate-button="primary" data-rb="resume" autofocus>${kind === 'guide' ? '확인' : state.phase === 'battle' ? '전투 계속' : '돌아가기'}</button>`}
      </div>`;
    const select = dialog.querySelector('select');
    if (select) select.value = controls.language();
    preparePirateSliders(dialog);
    if (!dialog.open) dialog.showModal();
    dialog.querySelector<HTMLElement>('[autofocus], [data-rb=menu]')?.focus();
    sync();
  }

  function retry() {
    closeMenu(); board.cancel();
    stage?.clear();
    speed = 1; elapsed = lastTime = finishAfter = prize = 0;
    book = emptyBook(); run = createBreakoutRun(newSeed());
    render(); save(); cue('deck');
  }

  function choose(index: number) {
    if (!state.rewards[index]) return;
    prize = index;
    for (const target of screen.querySelectorAll<HTMLElement>('[data-prize]')) {
      target.setAttribute('aria-pressed', String(Number(target.dataset.prize) === index));
    }
    screen.querySelector('#rb-prize-note')!.textContent = rewardSummary(state.rewards[index]);
    cue('tap');
  }

  function activate(node: HTMLButtonElement) {
    if (finishAfter || node.disabled) return;
    const action = node.dataset.rb;
    if (node.dataset.prize) { choose(Number(node.dataset.prize)); return; }
    switch (action) {
      case 'start':
        if (!run.startBattle()) return;
        board.cancel(); lastTime = 0;
        cue('ready'); render(); return;
      case 'speed':
        speed = speed === 1 ? 2 : 1;
        node.textContent = '×' + speed;
        cue('tap'); return;
      case 'menu': case 'guide': case 'detail': case 'enemies': case 'restart': menu(action); return;
      case 'resume': closeMenu(); return;
      case 'retry': retry(); return;
      case 'title': closeMenu(); controls.exit(); return;
      case 'confirm': {
        const choice = state.rewards[prize];
        if (!choice || !run.chooseReward(choice.id)) return;
        render(); save();
        cue(choice.kind === 'recruit' ? 'reveal' : 'treasure');
        if (choice.kind === 'recruit') {
          const quote = screen.querySelector<HTMLElement>('#rb-quote')!;
          quote.hidden = false;
          quote.textContent = `${choice.title} 합류`;
          quote.animate([{ opacity: 1 }, { opacity: 0 }], { delay: 1600, duration: 300, fill: 'forwards' });
          screen.querySelector('.rb-row:last-child')?.classList.add('rb-joined');
        }
        return;
      }
      default: board.click(node);
    }
  }

  root.addEventListener('click', event => {
    const node = (event.target as Element).closest<HTMLButtonElement>('button');
    if (active && node) activate(node);
  });
  dialog.addEventListener('cancel', e => { e.preventDefault(); closeMenu(); });
  dialog.addEventListener('input', e => {
    const node = e.target as HTMLInputElement;
    if (node.dataset.pref === 'volume') controls.previewVolume(node.valueAsNumber);
  });
  dialog.addEventListener('change', e => {
    const node = e.target as HTMLInputElement;
    switch (node.dataset.pref) {
      case 'volume': controls.saveVolume(); break;
      case 'bgm': controls.setBgmEnabled(node.checked); break;
      case 'sound': controls.setSound(node.checked); break;
      case 'language': controls.setLanguage(node.value === 'en' ? 'en' : 'ko'); break;
      case 'reduced': controls.setReduced(node.checked); root.dataset.reduced = String(node.checked); break;
    }
    cue('tap');
  });
  document.addEventListener('visibilitychange', () => {
    if (!active) return;
    lastTime = 0;
    if (document.hidden && !dialog.open && state.phase === 'battle') menu('menu');
    sync();
  });
  return {
    canResume: () => !!loadRun(),
    show() {
      if (active) return;
      const saved = loadRun();
      run = saved?.run ?? createBreakoutRun(newSeed());
      book = saved?.book ?? emptyBook();
      stage ??= createStage(canvas);
      stage.clear();
      active = true; speed = 1; elapsed = lastTime = finishAfter = 0;
      sound.update(readDungeonFeel());
      render(); cue('deck');
      frame = requestAnimationFrame(loop);
    },
    hide() {
      active = false;
      cancelAnimationFrame(frame);
      closeMenu(); board.cancel(); stage?.clear();
      root.removeAttribute('data-phase');
      screen.replaceChildren();
      tracker = undefined;
      sound.environment(false);
    },
    music() {
      const track = state.phase !== 'battle' ? 'menu' : state.wave === 5 ? 'guardCaptain' : 'battle';
      return { track: track as 'menu' | 'battle' | 'guardCaptain', paused: dialog.open || !active };
    },
    handleKey(event: KeyboardEvent) {
      if (event.repeat || finishAfter || dialog.open) return;
      if (event.key === 'Escape') {
        event.preventDefault();
        if (board.selected()) { board.cancel(); board.preview(); }
        else if (state.phase === 'planning' || state.phase === 'battle' || state.phase === 'reward') menu('menu');
        else controls.exit();
      } else if (state.phase === 'planning' && (event.key === 'ArrowLeft' || event.key === 'ArrowRight')) {
        if (state.hand.length > 4) { event.preventDefault(); board.turnPage(event.key === 'ArrowLeft' ? -1 : 1); }
      } else if (state.phase === 'planning' && (event.key === 'Delete' || event.key === 'Backspace')) {
        event.preventDefault(); board.take();
      } else if (state.phase === 'reward' && /^[1-3]$/.test(event.key)) {
        event.preventDefault(); choose(Number(event.key) - 1);
      } else if (state.phase === 'battle' && event.code === 'Space' && !(event.target instanceof HTMLButtonElement)) {
        event.preventDefault(); menu('menu');
      }
    },
  };
}
