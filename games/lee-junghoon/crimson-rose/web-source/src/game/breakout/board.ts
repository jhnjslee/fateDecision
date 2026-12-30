import { CARDS, COLUMN_COUNT, ELEMENT_NAMES } from './catalog';
import type { BoardPreview, BoardRow, BoardRowPreview, CardId, Element, Resonance, Synergy } from './types';

const LINKS: Partial<Record<`${Element}:${Element}`, Synergy>> = {
  'steel:fire': { id: 'fuse', name: '도화선', description: '강철이 이어 준 표적을 중심으로 폭발 범위가 넓어집니다.' },
  'fire:steel': { id: 'tempered', name: '달궈진 철', description: '강철 공격이 방어를 더 많이 뚫고 쇠사슬 부수기 효과가 커집니다.' },
  'water:lightning': { id: 'conduction', name: '전도', description: '젖은 표적 주변에 최대 3명 더 번개가 옮겨 붙습니다.' },
  'lightning:water': { id: 'storm', name: '먹구름', description: '물 공격에 짧은 기절이 붙고 회복 및 보호막 효과가 커집니다.' },
  'fire:water': { id: 'steam', name: '증기', description: '넓은 증기가 적을 늦춥니다. 치유와 방벽은 주변에 증기를 피웁니다.' },
  'water:fire': { id: 'steam', name: '증기', description: '넓은 증기가 적을 늦춥니다.' },
  'fire:poison': { id: 'fumes', name: '독연기', description: '화염이 독을 넓게 퍼뜨립니다.' },
  'poison:steel': { id: 'corrosion', name: '부식', description: '다음 강철 공격에 맞은 적의 갑옷이 잠시 약해집니다.' },
};

export function getSynergy(first: CardId, second: CardId): Synergy | null {
  const found = LINKS[`${CARDS[first].element}:${CARDS[second].element}`];
  return found ? { ...found } : null;
}

function previewRow(row: BoardRow): BoardRowPreview {
  const start = row.slots.findIndex((card) => card !== null);
  const preview: BoardRowPreview = { crewId: row.crewId, startColumn: start < 0 ? null : start, chain: [], links: [] };
  if (start < 0) return preview;
  for (let column = start; column < COLUMN_COUNT; column++) {
    const card = row.slots[column];
    if (!card) break;
    preview.chain.push(column);
    if (column > start) {
      preview.links.push({ from: column - 1, to: column, synergy: getSynergy(row.slots[column - 1]!, card) });
    }
  }
  return preview;
}

export function previewBoard(board: readonly BoardRow[]): BoardPreview {
  const rows = board.map(previewRow);
  const resonances: Resonance[] = [];
  for (let column = 0; column < COLUMN_COUNT; column++) {
    const groups = new Map<Element, number[]>();
    board.forEach((row, index) => {
      const id = row.slots[column];
      if (!id || !rows[index].chain.includes(column)) return;
      const element = CARDS[id].element;
      const matches = groups.get(element) ?? [];
      matches.push(index);
      groups.set(element, matches);
    });
    for (const [element, matches] of groups) {
      if (matches.length < 2) continue;
      const bonus = matches.length === 2 ? .18 : .30;
      resonances.push({
        column,
        element,
        rows: matches,
        bonus,
        description: `${ELEMENT_NAMES[element]} 공명 · 해당 카드 위력 +${Math.round(bonus * 100)}%`,
      });
    }
  }
  return { rows, resonances, canStart: rows.some(({ chain }) => chain.length >= 2) };
}
