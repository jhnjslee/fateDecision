import { standingSprite } from '../breakout/actors';
import { prisonIntro } from './prison-intro-data';
import './prison-intro.css';

export const introSaveKey = 'crimson-rose-crew.story.' + prisonIntro.id + '.v1';

export function showPrisonIntro(
  host: HTMLElement,
  onFinish: (next: typeof prisonIntro.next) => void,
) {
  const { actors, beats, location, present } = prisonIntro;
  host.innerHTML = `<section class="gp-prep-scene gp-intro" data-area="prison" aria-label="${location}">
    <h1 class="gp-intro-location">${location}</h1>
    <button class="gp-intro-skip" type="button">건너뛰기</button>
    <div class="gp-intro-cast" aria-hidden="true">${Object.entries(actors).map(([id, actor]) =>
      `<div class="gp-intro-mark" data-actor="${id}" ${present.some(member => member === id) ? '' : 'hidden'}>
        <span class="gp-intro-sprite" style="${standingSprite(actor.sprite)}"></span>
      </div>`).join('')}</div>
    <div class="gp-intro-dialog" hidden>
      <div class="gp-intro-words" aria-live="polite" aria-atomic="true">
        <b class="gp-intro-name"></b><p></p>
      </div>
      <button class="gp-intro-next" type="button" aria-label="다음 대사">다음 <span aria-hidden="true">▸</span></button>
    </div>
  </section>`;
  const stage = host.querySelector<HTMLElement>('.gp-intro')!;
  const title = stage.querySelector<HTMLElement>('.gp-intro-location')!;
  const dialogue = stage.querySelector<HTMLElement>('.gp-intro-dialog')!;
  const speaker = stage.querySelector<HTMLElement>('.gp-intro-name')!;
  const line = stage.querySelector('p')!;
  const skip = stage.querySelector<HTMLButtonElement>('.gp-intro-skip')!;
  let index = -1;
  let closed = false;
  const open = window.setTimeout(advance, 1500);
  const banner = window.setTimeout(() => { title.hidden = true; }, 2600);

  function advance() {
    if (closed) return;
    window.clearTimeout(open);
    if (++index >= beats.length) {
      finish();
      return;
    }
    const beat = beats[index];
    if ('enter' in beat) stage.querySelector<HTMLElement>(`[data-actor="${beat.enter}"]`)!.hidden = false;
    stage.dataset.speaker = beat.speaker;
    speaker.textContent = actors[beat.speaker].name;
    line.textContent = beat.line;
    dialogue.hidden = false;
  }

  function dispose() {
    closed = true;
    window.clearTimeout(open);
    window.clearTimeout(banner);
  }

  function finish() {
    if (closed) return;
    dispose();
    onFinish(prisonIntro.next);
  }

  stage.addEventListener('click', event => {
    if ((event.target as Element).closest('.gp-intro-skip') === skip) finish();
    else advance();
  });

  return {
    dispose,
    handleKey(event: KeyboardEvent) {
      if (event.key !== 'Enter' && event.key !== ' ') return;
      event.preventDefault();
      if (event.repeat) return;
      if (document.activeElement === skip) finish();
      else advance();
    },
    focus() { stage.tabIndex = -1; stage.focus({ preventScroll: true }); },
  };
}
