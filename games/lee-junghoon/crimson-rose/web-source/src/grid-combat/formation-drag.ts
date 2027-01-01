import type { CrewId } from '../game/breakout';
import type { Position } from '../game/grid-combat/catalog';

const slotSelector = '.gp-floor-formation [data-position]';
const dragThreshold = 7;

interface Drag {
  pointer: number;
  origin: HTMLElement;
  sprite: HTMLElement;
  crew: CrewId;
  x: number;
  y: number;
  rect: DOMRect;
  ghost?: HTMLElement;
  target?: HTMLElement;
}

export function mountFormationDrag(root: HTMLElement, enabled: () => boolean, place: (crew: CrewId, position: Position) => void) {
  let drag: Drag | undefined;
  let suppressClick = false;

  function cancel(): boolean {
    if (!drag) return false;
    const current = drag;
    drag = undefined;
    if (current.ghost) suppressClick = true;
    current.ghost?.remove();
    delete current.origin.dataset.dragSource;
    if (current.target) delete current.target.dataset.dragTarget;
    delete root.dataset.formationDrag;
    if (root.hasPointerCapture(current.pointer)) root.releasePointerCapture(current.pointer);
    return true;
  }

  function slotAt(event: PointerEvent) {
    const target = document.elementFromPoint(event.clientX, event.clientY)?.closest<HTMLElement>(slotSelector);
    return target && root.contains(target) ? target : undefined;
  }

  root.addEventListener('pointerdown', event => {
    if (event.isPrimary) suppressClick = false;
    if (drag || !enabled() || !event.isPrimary || event.button !== 0) return;
    const origin = (event.target as Element).closest<HTMLElement>(slotSelector);
    const sprite = origin?.querySelector<HTMLElement>('.gp-standing');
    if (!origin?.dataset.member || !sprite) return;
    drag = { origin, sprite, crew: origin.dataset.member as CrewId, pointer: event.pointerId,
      x: event.clientX, y: event.clientY, rect: sprite.getBoundingClientRect() };
  });

  window.addEventListener('pointermove', event => {
    if (!drag || drag.pointer !== event.pointerId) return;
    if (!enabled() || !drag.origin.isConnected || !event.buttons) { cancel(); return; }
    const dx = event.clientX - drag.x, dy = event.clientY - drag.y;
    if (!drag.ghost) {
      if (Math.hypot(dx, dy) < dragThreshold) return;
      root.setPointerCapture(event.pointerId);
      const ghost = drag.sprite.cloneNode() as HTMLElement;
      ghost.className = 'gp-formation-ghost';
      ghost.setAttribute('aria-hidden', 'true');
      ghost.style.width = `${drag.rect.width}px`;
      ghost.style.height = `${drag.rect.height}px`;
      drag.origin.dataset.dragSource = 'true';
      root.dataset.formationDrag = 'true';
      document.body.append(ghost);
      drag.ghost = ghost;
    }
    drag.ghost.style.left = `${drag.rect.left + dx}px`;
    drag.ghost.style.top = `${drag.rect.top + dy}px`;
    const target = slotAt(event);
    if (target !== drag.target) {
      if (drag.target) delete drag.target.dataset.dragTarget;
      drag.target = target;
      if (target && target !== drag.origin) target.dataset.dragTarget = 'true';
    }
  });

  window.addEventListener('pointerup', event => {
    if (!drag || drag.pointer !== event.pointerId) return;
    const { crew, ghost, origin } = drag;
    const target = ghost && enabled() ? slotAt(event) : undefined;
    cancel();
    if (target && target !== origin) place(crew, target.dataset.position as Position);
  });

  root.addEventListener('click', event => {
    if (!suppressClick || !event.detail) return;
    suppressClick = false;
    event.preventDefault();
    event.stopImmediatePropagation();
  }, true);

  const cancelPointer = (event: PointerEvent) => { if (drag?.pointer === event.pointerId) cancel(); };
  window.addEventListener('pointercancel', cancelPointer);
  root.addEventListener('lostpointercapture', event => { if (event.target === root) cancelPointer(event); });
  window.addEventListener('blur', cancel);
  return cancel;
}
