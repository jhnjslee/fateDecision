import { compare, rails, reading } from './links';
import { CARDS, CREW, ELEMENT_NAMES, previewBoard, type BreakoutRun, type BreakoutSnapshot } from '../game/breakout';
import { HAND_SIZE, cardText, icon, linkContent, projectedBoard, sameSlot, skillName, slotContent, slotOf, tips, type Pick, type Slot } from './cards';
import type { DungeonCue } from '../dungeon-sound';

interface Options {
  run(): BreakoutRun;
  cue(name: DungeonCue): void;
  changed(): void;
}

export function bindBoard(root: HTMLElement, options: Options) {
  let pick: Pick | undefined;
  let current: Slot | undefined;
  let drag: { id: number; x: number; y: number; item: Pick; ghost?: HTMLElement } | undefined;
  let suppressClick = false;
  let page = 0;
  let redraw = 0;
  const scheduleRails = (view: ReturnType<typeof previewBoard>) => {
    cancelAnimationFrame(redraw);
    redraw = requestAnimationFrame(() => { if (inPlan()) rails(root, view); });
  };
  new ResizeObserver(() => {
    if (inPlan()) scheduleRails(previewBoard(options.run().snapshot().board));
  }).observe(root);
  let hovered: HTMLElement | null = null;
  const inPlan = () => root.dataset.phase === 'planning' && !root.hidden && !root.querySelector('dialog[open]');
  const button = (e: EventTarget | null) => e instanceof Element ? e.closest<HTMLElement>('[data-card], [data-slot]') : null;
  const get = <T extends HTMLElement = HTMLElement>(selector: string) => root.querySelector<T>(selector)!;

  function itemOf(node: HTMLElement, state: BreakoutSnapshot): Pick | undefined {
    if (node.dataset.hand !== undefined) {
      const hand = Number(node.dataset.hand);
      return { id: state.hand[hand], hand };
    }
    const origin = slotOf(node);
    const id = state.board[origin.row].slots[origin.column];
    if (id) return { id, origin };
  }

  function turnPage(delta: number) {
    if (!inPlan()) return;
    const pages = Math.ceil(options.run().snapshot().hand.length / HAND_SIZE);
    if (pages <= 1) return;
    page = (page + delta + pages) % pages;
    if (!pick?.origin) pick = undefined;
    options.cue('tap');
    preview();
  }

  function preview(over?: Slot, inspect?: Pick) {
    if (!inPlan()) return;
    current = over;
    const state = options.run().snapshot();
    const active = pick ?? inspect;
    const projected = pick && over && !sameSlot(over, pick.origin) ? projectedBoard(state.board, pick, over) : state.board;
    const info = previewBoard(projected);
    const links = info.rows.flatMap(row => row.links.map(edge => edge.synergy).filter(s => s !== null));
    scheduleRails(info);
    get('#rb-reading').innerHTML = reading(state, info, active, over);
    get('[data-rb=detail]').hidden = !pick;
    const hand = get('.rb-hand');
    hand.dataset.return = String(!!pick?.origin);
    get('[data-rb=take]').hidden = !pick?.origin;
    const pages = Math.ceil(state.hand.length / HAND_SIZE);
    page = Math.min(page, Math.max(pages - 1, 0));
    if (pages > 1) get('#rb-page').textContent = (page + 1) + ' / ' + pages;
    root.querySelectorAll<HTMLElement>('[data-hand]').forEach((card, i) => {
      card.hidden = Math.floor(i / HAND_SIZE) !== page;
      card.setAttribute('aria-pressed', String(pick?.hand === Number(card.dataset.hand)));
    });
    let advice = tips(state, info);
    let forecast = links.length ? [...new Set(links.map(link => link.name))].join(' · ')
      : state.canStart ? '연쇄 준비 완료' : '';
    if (active) {
      const card = CARDS[active.id];
      advice = cardText[active.id][1] + ' · ' + cardText[active.id][2];
      const place = active.origin;
      const step = place ? info.rows[place.row].chain.indexOf(place.column) : -1;
      const status = pick ? '모든 선원 사용' : place ? ['시작', '연계', '마무리'][step] ?? '끊김' : cardText[active.id][0];
      forecast = `${CREW[card.crewId].name} · ${card.name} · ${ELEMENT_NAMES[card.element]} · ${status}`;
    }
    const hits = new Set<string>();
    if (pick && over && projected !== state.board) {
      const { row: r, column: c } = over;
      const row = info.rows[r];
      const chain = row.chain;
      const near = row.links.filter(link => link.from === c || link.to === c);
      for (const edge of near) hits.add(`${r}-${edge.to === c ? edge.from : edge.to}`);
      const resonance = info.resonances.find(entry => entry.column === c && entry.rows.includes(r));
      resonance?.rows.forEach(index => hits.add(`${index}-${c}`));
      const match = near.find(edge => edge.synergy)?.synergy;
      const diff = compare(state, info, over, pick.id);
      forecast = diff.change;
      const step = chain.indexOf(c);
      advice = !chain.includes(c) ? '빈칸 뒤는 발동하지 않아요.'
        : diff.delta || match?.name || resonance?.description || ['시작', '연계', '마무리'][step];
    }
    for (const node of root.querySelectorAll<HTMLElement>('[data-slot]')) {
      const slot = slotOf(node);
      const { row, column } = slot;
      const id = projected[row].slots[column];
      const original = state.board[row].slots[column];
      const ghost = projected !== state.board && (sameSlot(slot, pick?.origin) || sameSlot(slot, over));
      const idle = !!id && !info.rows[row].chain.includes(column);
      const origin = sameSlot(slot, pick?.origin);
      const possible = !!pick && !origin;
      const bonus = info.resonances.find(entry => entry.column === column && entry.rows.includes(row));
      const potential = !over && active && !origin ? previewBoard(projectedBoard(state.board, active, slot)) : null;
      const vertical = potential?.resonances.some(entry => entry.column === column && entry.rows.includes(row));
      const suggest = potential?.rows[row].links.some(edge => (edge.from === column || edge.to === column) && edge.synergy);
      node.classList.toggle('rb-can-resonate', !!vertical);
      node.classList.toggle('rb-origin', origin);
      node.classList.toggle('rb-valid', possible);
      node.classList.toggle('rb-target', possible && sameSlot(over, slot));
      node.classList.toggle('rb-lit', hits.has(node.dataset.slot!) || !!suggest);
      node.classList.toggle('rb-prompt', !active && !original && !info.rows[row].chain.length && column === 0);
      node.dataset.muted = String(idle);
      node.dataset.resonance = String(!!bonus);
      node.setAttribute('aria-pressed', String(origin));
      node.dataset.filled = String(!!id);
      const step = info.rows[row].chain.indexOf(column);
      const label = id ? `${skillName(state, id)} · ${['시작', '연계', '마무리'][step] ?? '끊김'}` : '비어 있음';
      node.setAttribute('aria-label', `${CREW[info.rows[row].crewId].name} ${column + 1}번 칸 ${label}`);
      const stamp = [id, idle, ghost].join('.');
      if (node.dataset.view !== stamp) {
        node.querySelector('.rb-socket')!.innerHTML = slotContent(state, id, column, idle);
        node.dataset.view = stamp;
      }
      const mark = node.querySelector<HTMLElement>('.rb-resonate')!;
      mark.hidden = !bonus;
      if (bonus) mark.textContent = '+' + Math.round(bonus.bonus * 100) + '%';
      if (column) get(`[data-link="${row}-${column}"]`).innerHTML = linkContent(info, row, column);
    }
    get('#rb-advice').textContent = advice;
    get('#rb-forecast').textContent = forecast;
  }

  function select(value?: Pick) {
    pick = value;
    if (value) options.cue('grab');
    preview();
  }

  function cancel() {
    drag?.ghost?.remove();
    drag = undefined;
    hovered = null;
    pick = current = undefined;
  }

  function changed(kind: DungeonCue) {
    cancel(); options.cue(kind); options.changed();
  }

  function take() {
    const source = pick?.origin;
    if (source && options.run().removeCard(source.row, source.column)) changed('undo');
  }

  function put(slot: Slot) {
    if (!pick) return;
    const { row, column } = slot;
    const from = pick.origin;
    if (sameSlot(slot, from)) { select(); return; }
    const run = options.run();
    const placed = from ? run.moveCard(from.row, from.column, row, column) : run.placeCard(pick.id, row, column);
    if (placed) {
      const info = previewBoard(run.snapshot().board);
      const match = info.rows[row].links.some(link => link.synergy && (link.from === column || link.to === column));
      changed(match ? 'fuse' : 'equip');
      const destination = get(`[data-slot="${row}-${column}"]`);
      destination.classList.add('rb-land');
      if (document.activeElement === document.body) destination.focus({ preventScroll: true });
      preview();
    }
  }

  function click(node: HTMLElement) {
    if (!inPlan()) return;
    const state = options.run().snapshot();
    if (node.dataset.rb === 'prev' || node.dataset.rb === 'next') return turnPage(node.dataset.rb === 'prev' ? -1 : 1);
    if (node.dataset.rb === 'clear') {
      page = 0;
      for (const [r, row] of state.board.entries()) row.slots.forEach((id, c) => { if (id) options.run().removeCard(r, c); });
      changed('undo');
    } else if (node.dataset.rb === 'take') take();
    else if (node.hasAttribute('data-slot') && pick) put(slotOf(node));
    else if (node.matches('[data-card],[data-slot]')) {
      const item = itemOf(node, state);
      if (item) select(pick && !pick.origin && item.hand === pick.hand ? undefined : item);
      else {
        get('#rb-advice').textContent = '손패에서 사용할 카드를 먼저 고르세요.';
        options.cue('tap');
      }
    } else if (pick) select();
  }

  root.addEventListener('click', e => {
    if (suppressClick && e.detail > 0) {
      suppressClick = false;
      e.preventDefault();
      e.stopImmediatePropagation();
    }
  }, true);

  root.addEventListener('pointerdown', e => {
    suppressClick = false;
    if (!inPlan() || e.button !== 0 || !e.isPrimary) return;
    const node = button(e.target);
    if (!node) return;
    const item = itemOf(node, options.run().snapshot());
    if (!item) return;
    drag = { id: e.pointerId, x: e.clientX, y: e.clientY, item };
  });
  root.addEventListener('pointermove', e => {
    if (!drag || drag.id !== e.pointerId || !inPlan()) return;
    if (!drag.ghost) {
      if (Math.hypot(e.clientX - drag.x, e.clientY - drag.y) < 8) return;
      root.setPointerCapture(e.pointerId);
      select(drag.item);
      const ghost = document.createElement('div');
      ghost.className = 'rb-ghost';
      ghost.innerHTML = icon(drag.item.id);
      root.append(ghost);
      drag.ghost = ghost;
    }
    drag.ghost.style.left = e.clientX + 'px';
    drag.ghost.style.top = e.clientY + 'px';
    const target = button(document.elementFromPoint(e.clientX, e.clientY));
    const hover = target?.dataset.slot ? slotOf(target) : undefined;
    if ((hover || current) && !sameSlot(hover, current)) preview(hover);
  });
  window.addEventListener('pointerup', e => {
    if (drag?.id !== e.pointerId) return;
    const moved = !!drag.ghost;
    drag.ghost?.remove();
    drag = undefined;
    if (!moved) return;
    suppressClick = true;
    const node = document.elementFromPoint(e.clientX, e.clientY);
    const slot = node?.closest<HTMLElement>('[data-slot]');
    if (slot) put(slotOf(slot));
    else if (pick?.origin && node?.closest('.rb-hand')) take();
    else select();
  });
  function abandon() { if (drag) { cancel(); if (inPlan()) preview(); } }
  window.addEventListener('blur', abandon);
  root.addEventListener('pointercancel', abandon);
  for (const event of ['pointermove', 'focusin']) root.addEventListener(event, e => {
    if (drag || !inPlan() || (e instanceof PointerEvent && e.pointerType === 'touch')) return;
    const target = button(e.target);
    if (!target && e instanceof FocusEvent) { preview(); return; }
    if (!target || (e instanceof FocusEvent && !target.matches(':focus-visible'))) return;
    if (e instanceof PointerEvent && hovered === target) return;
    hovered = target;
    if (pick) preview(target.dataset.slot ? slotOf(target) : undefined);
    else if (!pick) preview(undefined, itemOf(target, options.run().snapshot()));
  });
  root.addEventListener('pointerout', e => {
    if (drag || !inPlan() || e.pointerType === 'touch') return;
    if (button(e.target) && !button(e.relatedTarget)) { hovered = null; preview(); }
  });
  root.addEventListener('contextmenu', e => {
    const slot = button(e.target);
    if (!inPlan() || !slot) return;
    e.preventDefault();
    if (slot.dataset.slot) { pick = itemOf(slot, options.run().snapshot()); take(); }
  });
  return { click, cancel, preview, take, turnPage, resetPage: () => { page = 0; }, selected: () => pick };
}
