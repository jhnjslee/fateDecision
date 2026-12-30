import { CARDS, CREW, ELEMENT_NAMES, getSynergy, previewBoard } from '../game/breakout';
import type { BoardPreview, BreakoutSnapshot, CardId } from '../game/breakout';
import { cardText, crewRole, icon, skillName, type Pick, type Slot } from './cards';

export function rails(root: HTMLElement, info: BoardPreview) {
  const svg = root.querySelector<SVGElement>('.rb-rails');
  if (!svg) return;
  const rect = svg.getBoundingClientRect();
  const paths: string[] = [];
  for (const { rows, column } of info.resonances) {
    // Run down the outer edge, keeping card art and labels unobscured.
    const points = rows.map(index => {
      const box = root.querySelector<HTMLElement>(`[data-slot="${index}-${column}"]`)!.getBoundingClientRect();
      return { x: Math.round(box.left - rect.left), y: Math.round(box.top - rect.top + box.height / 2) };
    });
    const x = points[0].x - (rect.width < 450 ? 4 : 8);
    const anchors = points.map(p => `<path d="M ${x} ${p.y} H ${p.x + 2}"/><rect x="${x - 2.5}" y="${p.y - 2.5}"
      width="5" height="5" transform="rotate(45 ${x} ${p.y})"/>`);
    paths.push(`<path d="M ${x} ${points[0].y} V ${points[points.length - 1].y}"/>` + anchors.join(''));
  }
  svg.innerHTML = paths.join('');
}

function features(board: BoardPreview) {
  const result = new Map<string, string>();
  board.rows.forEach((row, index) => {
    for (const edge of row.links) {
      if (edge.synergy) result.set([index, edge.to, edge.synergy.id].join('-'), edge.synergy.name);
    }
    if (row.chain.length >= 2) result.set(index + '-chain', '연쇄');
    if (row.chain.length === 3) result.set(index + '-end', '마무리');
  });
  for (const group of board.resonances) {
    result.set('column' + group.column + group.element + group.bonus + ':' + group.rows.join(','), `${group.column + 1}열 공명 ${Math.round(group.bonus * 100)}%`);
  }
  return result;
}

export function compare(state: BreakoutSnapshot, info: BoardPreview, slot: Slot, id: CardId) {
  const was = features(previewBoard(state.board)), next = features(info);
  const gained = [...next].filter(([key]) => !was.has(key)).map(([, value]) => value);
  const lost = [...was].filter(([key]) => !next.has(key)).map(([, value]) => value);
  const row = info.rows[slot.row];
  const target = state.board[slot.row].slots[slot.column];
  const change = target ? `${CARDS[target].name} → ${CARDS[id].name}` : `${CREW[row.crewId].name} · ${CARDS[id].name}`;
  const delta = [...gained.map(label => '+ ' + label), ...lost.map(label => '− ' + label)].join('　');
  return { change, delta };
}

export function reading(state: BreakoutSnapshot, info: BoardPreview, active?: Pick, over?: Slot) {
  if (active) {
    const card = CARDS[active.id];
    const to = over ?? active.origin;
    const caster = to ? CREW[info.rows[to.row].crewId].name : '모든 선원 사용';
    return `<div class="rb-reading-head"><b>${skillName(state, active.id)}</b><small>${crewRole[card.crewId]} → ${caster}</small></div>
      <span>${cardText[active.id][1]} · ${cardText[active.id][2]}</span>`;
  }
  if (state.wave === 5) {
    const live = info.rows.flatMap((row, r) => row.chain.map(c => state.board[r].slots[c]));
    const breakers: CardId[] = ['hook', 'shot', 'anchor'];
    const cards = breakers.filter(id => state.crew.includes(CARDS[id].crewId));
    return `<div class="rb-breakers"><b>사슬 파괴</b>${cards.map(id =>
      `<span data-ready="${live.includes(id)}">${icon(id)}${live.includes(id) ? '✓' : '–'}</span>`).join('')}</div>`;
  }
  const empty = info.rows.find(row => !row.chain.length);
  if (empty) return `<b>${CREW[empty.crewId].name} · ${crewRole[empty.crewId]}</b><span>모든 선원의 기술을 배치할 수 있습니다.</span>`;
  return info.resonances.length
    ? `<b>세로 공명</b><span>${info.resonances.map(entry => `${entry.column + 1}열 · ${ELEMENT_NAMES[entry.element]} +${Math.round(entry.bonus * 100)}%`).join('　')}</span>`
    : '<b>기술 교환</b><span>두 칸을 차례로 눌러 교환합니다.</span>';
}

export function detail(state: BreakoutSnapshot, id: CardId) {
  const card = CARDS[id];
  const source = CREW[card.crewId];
  const owned = state.crew.flatMap(crew => CREW[crew].cards);
  const links = new Map<string, string>();
  for (const other of owned) {
    for (const [from, to] of [[other, id], [id, other]]) {
      const effect = getSynergy(from, to);
      if (!effect || links.has(effect.id)) continue;
      links.set(effect.id, `<div><b>${CARDS[from].name} → ${CARDS[to].name} · ${effect.name}</b>
        <span>${effect.description}</span></div>`);
    }
  }
  return `<div class="rb-guide rb-detail">
    <div>${icon(id)}<b>${crewRole[card.crewId]} ${source.name} · ${ELEMENT_NAMES[card.element]} · ${cardText[id][0]}</b></div>
    <span>${card.description}</span>
    <span>${cardText[id][2]} · 모든 선원 사용</span>
    ${[...links.values()].join('')}
  </div>`;
}
