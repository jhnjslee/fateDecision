import { pixelIcon } from '../dungeon-icons';
import { previewBoard } from '../game/breakout/board';
import { CARDS, CREW, ELEMENT_NAMES } from '../game/breakout/catalog';
import type { BoardPreview, BoardRow, BreakoutSnapshot, CardId, CrewId, Element } from '../game/breakout/types';

export interface Slot { row: number; column: number }
export interface Pick { id: CardId; hand?: number; origin?: Slot }

export const HAND_SIZE = 4;

export const crewRole: Record<CrewId, string> = {
  captain: '선장', wanderer: '방랑자', diva: '가희', giant: '포술장',
};
export const elementColor: Record<Element, string> = {
  steel: '#bde2ff', fire: '#ffab6d', water: '#77efff', lightning: '#ffe05e', poison: '#dbadff',
};
const artwork: Record<CardId | 'rose' | 'heal' | 'loot', number> = {
  slash: 0, powder: 1, shot: 2, hook: 3, water: 4, lightning: 5, mist: 6, poison: 7,
  remedy: 8, ward: 9, anchor: 10, cannon: 11, grapeshot: 12, rose: 13, heal: 14, loot: 15,
};
export const cardText: Record<CardId, [string, string, string]> = {
  slash: ['근접', '전열을 넓게 벤다', '모은 적을 한 번에'],
  powder: ['폭발', '주변에 불을 붙인다', '강철 뒤에 범위 증가'],
  shot: ['관통', '후열까지 꿰뚫는다', '마지막 명중 위치로 연계'],
  hook: ['제압', '적을 끌어모은다', '갑옷·사슬 파괴'],
  water: ['파도', '적을 밀고 적신다', '벼락 전에 사용'],
  lightning: ['전격', '적 사이를 튄다', '젖은 적 추가 피해'],
  mist: ['둔화', '적을 적시고 늦춘다', '벼락 전에 사용'],
  poison: ['중독', '범위 안에 지속 독 피해', '화염 뒤에 범위 증가'],
  remedy: ['회복', '선원 체력 회복', '번개 뒤에 회복 증가'],
  ward: ['보호', '피해를 흡수한다', '번개 뒤에 보호 증가'],
  anchor: ['기절', '적을 멈춰 세운다', '간수장 사슬 파괴'],
  cannon: ['포격', '주변을 폭격한다', '강철 뒤에 범위 증가'],
  grapeshot: ['산탄', '넓게 흩뿌린다', '전열 무리 소탕'],
};

// Face crops from the same atlas the player sees on the field.
const focus: Record<CrewId, [number, number, number]> = {
  captain: [93, 14, 131], wanderer: [83, 314, 146], diva: [75, 621, 148], giant: [82, 946, 144],
};

export function face(id: CrewId): string {
  const [x, y, width] = focus[id];
  return `<span class="rb-face-icon" aria-hidden="true" data-crew="${id}"
    style="--crop:${1254 / width * 100}%;--cx:${x / (1254 - width) * 100}%;--cy:${y / (1254 - width) * 100}%"></span>`;
}

export function icon(id: keyof typeof artwork): string {
  const frame = artwork[id];
  return `<span class="rb-icon" aria-hidden="true" style="--ix:${(frame % 4) * 100 / 3}%;--iy:${Math.floor(frame / 4) * 100 / 3}%"></span>`;
}

export function tint(id: CardId): string {
  const color = id === 'slash' ? '#ff8291' : id === 'remedy' ? '#93f890' : elementColor[CARDS[id].element];
  return `--glint:${color};--element:${elementColor[CARDS[id].element]}`;
}

export function skillName(state: BreakoutSnapshot, id: CardId): string {
  const level = state.cardLevels[id] ?? 1;
  return CARDS[id].name + (level > 1 ? ` +${level - 1}` : '');
}

export function skillTile(state: BreakoutSnapshot, id: CardId, inactive = false): string {
  const card = CARDS[id];
  const owner = card.crewId;
  return `<span class="rb-tile" style="${tint(id)}" data-owner="${owner}">
    <span class="rb-art">${icon(id)}<span class="rb-crest">${face(owner)}</span></span>
    <span class="rb-caption"><small>${crewRole[owner]}</small><b>${skillName(state, id)}</b>
      <span class="rb-affinity">${ELEMENT_NAMES[card.element]}</span></span>
    ${inactive ? '<span class="rb-off">끊김</span>' : ''}</span>`;
}

function handCard(state: BreakoutSnapshot, id: CardId, index: number): string {
  const [role, action, hint] = cardText[id];
  return `<button type="button" class="rb-card" data-card="${id}" data-hand="${index}"
      aria-label="${skillName(state, id)} · ${crewRole[CARDS[id].crewId]} · ${role} · ${action} · ${hint}" aria-pressed="false">
    ${skillTile(state, id)}
  </button>`;
}

export function slotOf(target: HTMLElement): Slot {
  const [row, column] = target.dataset.slot!.split('-').map(Number);
  return { row, column };
}

export const sameSlot = (a?: Slot, b?: Slot) => !!a && !!b && a.row === b.row && a.column === b.column;

export function projectedBoard(board: readonly BoardRow[], pick: Pick, slot: Slot): BoardRow[] {
  const copy = board.map(row => ({ ...row, slots: row.slots.slice() }));
  const { origin, id } = pick;
  if (origin) copy[origin.row].slots[origin.column] = copy[slot.row].slots[slot.column];
  copy[slot.row].slots[slot.column] = id;
  return copy;
}

export function slotContent(state: BreakoutSnapshot, id: CardId | null, column: number, inactive: boolean): string {
  if (!id) return `<span class="rb-empty">${pixelIcon('plus')}<span>${column + 1}번</span></span>`;
  return skillTile(state, id, inactive);
}

export function linkContent(data: BoardPreview, row: number, to: number): string {
  const link = data.rows[row].links.find(edge => edge.to === to);
  return `<span class="rb-wire ${link ? 'wired' : ''} ${link?.synergy ? 'synergy' : ''}"></span>
    ${link?.synergy ? `<span class="rb-combo">${link.synergy.name}</span>` : ''}`;
}

function bench(state: BreakoutSnapshot, preview: BoardPreview, row: number): string {
  const crew = state.board[row].crewId;
  const chain = preview.rows[row].chain;
  return `<div class="rb-row" data-row="${row}">
    <div class="rb-mate" data-owner="${crew}">${face(crew)}<div><small>${crewRole[crew]}</small><b>${CREW[crew].name}</b></div></div>
    ${state.board[row].slots.map((id, column) => {
      const key = `${row}-${column}`;
      const resonance = preview.resonances.find(group => group.column === column && group.rows.includes(row));
      const inactive = !!id && !chain.includes(column);
      return `${column ? `<span class="rb-join" data-link="${key}">${linkContent(preview, row, column)}</span>` : ''}
        <button type="button" class="rb-slot" data-slot="${key}" data-filled="${!!id}" data-muted="${inactive}"
          aria-label="${CREW[crew].name} ${column + 1}번 칸 ${id ? skillName(state, id) : '비어 있음'}${inactive ? ' · 끊김' : ''}">
          <span class="rb-socket">${slotContent(state, id, column, inactive)}</span>
          <span class="rb-resonate" ${resonance ? '' : 'hidden'}>${resonance ? `+${Math.round(resonance.bonus * 100)}%` : ''}</span>
        </button>`;
    }).join('')}
  </div>`;
}

export function tips(state: BreakoutSnapshot, data: BoardPreview): string {
  if (state.board.some((row, r) => row.slots.some((id, c) => id && !data.rows[r].chain.includes(c))))
    return '빈칸 뒤는 발동하지 않아요.';
  if (!data.canStart) return '카드 두 장을 같은 줄에 붙이세요.';
  if (data.rows.some(row => !row.chain.length)) return '비어 있는 선원 줄에 기술을 놓으세요.';
  if (data.rows.some(row => row.chain.length < 3)) return '세 번째 기술은 마무리 공격';
  if (state.wave === 5) return '철구를 들면 쇠갈고리 · 관통탄 · 닻으로 사슬 파괴';
  if (state.wave === 1) return '순서에 따라 다음 표적이 달라집니다.';
  return data.resonances.length ? '세로 공명　' + data.resonances.map(entry => `${entry.column + 1}열 +${Math.round(entry.bonus * 100)}%`).join(' · ')
    : '같은 속성을 세로로 맞추면 공명합니다.';
}

function handView(state: BreakoutSnapshot): string {
  // Keep a new recruit’s three abilities together, even when the captain has spare cards.
  const hand = state.hand.map((id, index) => ({ id, index }));
  if (hand.length > HAND_SIZE) {
    const latest = state.crew[state.crew.length - 1];
    hand.sort((a, b) => Number(CARDS[b.id].crewId === latest) - Number(CARDS[a.id].crewId === latest));
  }
  return hand.map(({ id, index }) => handCard(state, id, index)).join('');
}

export function tabletop(state: BreakoutSnapshot): string {
  const outline = previewBoard(state.board);
  const pages = Math.ceil(state.hand.length / HAND_SIZE);
  return `<div class="rb-table" data-rows="${state.board.length}">
    <section class="rb-board" aria-label="선원 배치">
      <div class="rb-table-head">${pixelIcon('link')}<b>연쇄 보드</b>
        <span class="rb-legend">→ 연쇄　<i>↕ 공명</i></span>
        <button class="rb-clear pirate-button" type="button" data-rb="clear" ${state.board.every(row => row.slots.every(id => !id)) ? 'disabled' : ''}><span>회수</span></button>
      </div>
      <div class="rb-rows">${state.board.map((_, row) => bench(state, outline, row)).join('')}
        <svg class="rb-rails" aria-hidden="true"></svg>
      </div>
    </section>
    <section class="rb-hand" aria-label="손패" data-size="${state.hand.length}">
      <div class="rb-table-head">${pixelIcon('bag')}<b>손패</b><span class="rb-badge">${state.hand.length}</span>
        ${pages > 1 ? `<div class="rb-pager">
          <button class="pirate-button" data-rb="prev" type="button" aria-label="이전 손패">◀</button>
          <span id="rb-page" role="status">1 / ${pages}</span>
          <button class="pirate-button" data-rb="next" type="button" aria-label="다음 손패">▶</button>
        </div>` : '<span class="rb-rule">모든 선원 사용</span>'}
        <button class="pirate-button rb-take" type="button" data-rb="take" hidden><span>손패로</span></button>
      </div>
      <div class="rb-fan">${handView(state)}</div>
      <div class="rb-reading" id="rb-reading"></div>
    </section>
    <div class="rb-orders">
      <div class="rb-advice"><span id="rb-forecast" role="status"></span><span id="rb-advice" aria-live="polite">${tips(state, outline)}</span></div>
      <button type="button" class="pirate-button rb-details" data-rb="detail" hidden aria-label="기술 상세">${pixelIcon('book')}</button>
      <button type="button" data-rb="start" class="pirate-button rb-start" data-pirate-button="primary" ${state.canStart ? '' : 'disabled'}>
        ${pixelIcon('sword')}<b>${state.wave === 5 ? '보스 도전' : '전투 시작'}</b>
      </button>
    </div>
  </div>`;
}
