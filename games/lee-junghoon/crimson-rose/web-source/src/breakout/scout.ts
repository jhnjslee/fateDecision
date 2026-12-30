import type { BreakoutSnapshot, EnemyKind } from '../game/breakout';
import { reinforcements } from '../game/breakout/combat';

const intel: Record<EnemyKind, [string, string]> = {
  guard: ['경비병', '근접'],
  prisoner: ['탈옥수', '근접'],
  archer: ['궁수', '후열 사격'],
  shield: ['방패병', '갑옷'],
  charger: ['돌격병', '전열 돌파'],
  jailer: ['쇠사슬 간수장', '철구 강타'],
};

export function survivors(state: BreakoutSnapshot): string {
  const { enemies } = state;
  const ranged = enemies.filter(e => e.kind === 'archer').length;
  return ranged === enemies.length && ranged
    ? `궁수 ${ranged}명 생존 · 관통탄으로 후열을 노리세요.`
    : `적 ${enemies.length}명 생존 · 쇠갈고리로 모은 뒤 폭발을 이으세요.`;
}

export function enemyBrief(state: BreakoutSnapshot): string {
  const [opening, ...packs] = reinforcements(state.wave);
  const later = [...new Set(packs.flatMap(pack => pack.groups.map(group => group.kind)))]
    .filter(kind => !opening.groups.some(group => group.kind === kind));
  return `<div class="rb-guide rb-detail">
    <b>첫 교전 · 제한 시간 ${state.timeLimit}초</b>
    <div class="rb-scout">${opening.groups.map(({ kind, count }) =>
      `<div><b>${intel[kind][0]} ×${count}</b><span>${intel[kind][1]}</span></div>`).join('')}</div>
    <span>증원 ${packs.length}회 예정 · 마지막 ${packs[packs.length - 1].at}초</span>
    ${later.length ? `<span>추가 합류 · ${later.map(kind => intel[kind][0]).join(' · ')}</span>` : ''}
    ${state.wave === 5 ? '<b>철구를 들어 올릴 때 사슬을 끊으세요.</b><span>쇠갈고리 · 관통탄 · 닻으로 강타를 막으면 간수장이 4.2초간 무방비 상태가 됩니다.</span>' : ''}
  </div>`;
}
