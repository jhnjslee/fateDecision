import { standingSprite } from '../breakout/actors';
import type { DungeonCue } from '../dungeon-sound';
import { captainFrames, prisonIntro, type PrisonClip } from './prison-intro-data';
import './prison-intro.css';

export const introSaveKey = 'crimson-rose-crew.story.' + prisonIntro.id + '.v2';
const columns = 6, rows = 10;

interface IntroOptions {
  reduced: boolean;
  sound: (cue: DungeonCue) => void;
}

export function showPrisonIntro(host: HTMLElement, onFinish: (next: typeof prisonIntro.next) => void, options: IntroOptions) {
  const { beats, location } = prisonIntro;
  const { frameWidth, frameHeight, anchor } = captainFrames;
  const reduced = options.reduced || window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const foot = `--frame-x:${anchor[0] / frameWidth * -100}%;--frame-y:${(frameHeight - anchor[1]) / frameHeight * 100}%`;
  host.innerHTML = `<section class="gp-intro" aria-label="${location}" tabindex="-1" data-reduced="${reduced}">
    <h1 class="gp-intro-location">${location}</h1>
    <button class="gp-intro-skip" type="button">건너뛰기</button>
    <div class="gp-intro-field" aria-hidden="true">
      <div class="gp-intro-mark gp-intro-captain">
        <span class="gp-intro-prisoner" style="${foot}"></span>
        <span class="gp-intro-sprite gp-intro-uniform" style="${standingSprite('guard')}"></span>
      </div>
      <div class="gp-intro-mark gp-intro-guard" data-guard="patrol">
        <span class="gp-intro-sprite gp-intro-guard-idle" style="${standingSprite('guard')}"></span>
        <span class="gp-intro-sprite gp-intro-guard-fall" style="${standingSprite('guard', 3)}"></span>
      </div>
      <div class="gp-intro-bars"></div>
      <span class="gp-intro-impact"></span>
      <span class="gp-intro-loot" hidden></span>
    </div>
    <div class="gp-intro-dialog">
      <div class="gp-intro-words" aria-live="polite" aria-atomic="true"><b class="gp-intro-name">이정훈</b><p></p></div>
      <button class="gp-intro-next" type="button"><span></span><i aria-hidden="true">▸</i></button>
    </div>
  </section>`;
  const stage = host.querySelector<HTMLElement>('.gp-intro')!;
  const title = stage.querySelector<HTMLElement>('.gp-intro-location')!;
  const prisoner = stage.querySelector<HTMLElement>('.gp-intro-prisoner')!;
  const guard = stage.querySelector<HTMLElement>('.gp-intro-guard')!;
  const loot = stage.querySelector<HTMLElement>('.gp-intro-loot')!;
  const line = stage.querySelector('p')!;
  const next = stage.querySelector<HTMLButtonElement>('.gp-intro-next')!;
  const label = next.querySelector('span')!;
  const skip = stage.querySelector<HTMLButtonElement>('.gp-intro-skip')!;
  const banner = window.setTimeout(() => { title.hidden = true; }, 1900);
  let index = 0, frameTimer = 0, stepTimer = 0, closed = false;

  function picture(frame: number) {
    prisoner.dataset.frame = String(frame);
    prisoner.style.backgroundPosition = `${(frame % columns) / (columns - 1) * 100}% ${Math.floor(frame / columns) / (rows - 1) * 100}%`;
  }

  function knockDown() {
    guard.dataset.guard = 'down';
    loot.hidden = false;
    options.sound('crewHit');
  }

  function animate(name: PrisonClip, contact?: () => void) {
    window.clearTimeout(frameTimer);
    const clip = captainFrames.animations[name];
    if (reduced) {
      picture(contact ? clip.start + 3 : clip.start);
      contact?.();
      return;
    }
    let index = 0;
    function draw() {
      picture(clip.start + index);
      if (index === 3) contact?.();
      if (clip.start + index === clip.end && !clip.loop) return;
      frameTimer = window.setTimeout(() => {
        index = (index + 1) % clip.durationsMs.length;
        draw();
      }, clip.durationsMs[index]);
    }
    draw();
  }

  function render() {
    const beat = beats[index];
    stage.dataset.beat = beat.id;
    label.textContent = beat.action;
    if (beat.sound) options.sound(beat.sound);
    if (beat.id === 'gear') loot.hidden = true;
    const duration = beat.clip ? captainFrames.animations[beat.clip].durationsMs.reduce((a, b) => a + b, 0) : beat.lockMs ?? 0;
    if (beat.id === 'disguised') window.clearTimeout(frameTimer);
    else animate(beat.clip ?? 'idle_right', beat.id === 'strike' ? knockDown : undefined);

    const ready = () => {
      if (beat.id === 'strike' && guard.dataset.guard !== 'down') knockDown();
      if (beat.clip && !reduced) animate('idle_right');
      line.textContent = beat.line;
      next.disabled = false;
    };
    if (duration && !reduced) {
      next.disabled = true;
      stepTimer = window.setTimeout(ready, duration);
    } else ready();
  }

  function dispose() {
    closed = true;
    window.clearTimeout(frameTimer);
    window.clearTimeout(stepTimer);
    window.clearTimeout(banner);
  }

  function finish() {
    if (closed) return;
    dispose();
    onFinish(prisonIntro.next);
  }

  function advance() {
    if (closed || next.disabled) return;
    if (++index < beats.length) render();
    else finish();
  }

  next.addEventListener('click', advance);
  skip.addEventListener('click', finish);
  render();

  return {
    dispose,
    handleKey(event: KeyboardEvent) {
      if (event.key !== 'Enter' && event.key !== ' ') return;
      event.preventDefault();
      if (event.repeat) return;
      if (document.activeElement === skip) finish();
      else advance();
    },
    focus() { stage.focus({ preventScroll: true }); },
  };
}
