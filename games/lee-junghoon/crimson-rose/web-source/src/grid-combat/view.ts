import { CREW, type CrewId } from '../game/breakout';
import { face, icon } from '../breakout/cards';
import { bloomPeriod, combinations, recipeIds, recipes, skillName, slotTime, type Grid, type Match, type RecipeId, type TimingOptions } from '../game/grid-combat/board';
import { buyPrice, equipped, maxCardLevel, previewGrid, sellPrice, spare, upgradeCost, type Campaign } from '../game/grid-combat/campaign';
import { cards, crewIds, enemies, rarityNames, skillIds, stages, type SkillId, type Stage } from '../game/grid-combat/catalog';
import type { Fight, Unit } from '../game/grid-combat/combat';
import type { SkillEvent } from './feedback';
import { displayTime } from './presentation';

export function button(action: string, label: string, attributes = '', primary = false) {
  return `<button type="button" class="pirate-button gp-button" data-gp="${action}" ${primary ? 'data-pirate-button="primary"' : ''} ${attributes}>${label}</button>`;
}
const pressed = (value: boolean) => `aria-pressed="${value}"`;
const disabled = (value: boolean) => value ? 'disabled' : '';
const next = (id: SkillId | null, state: Campaign) => id ? `${icon(id)}<b>${skillName(id, state.levels[id])}</b>` : '<b>빈칸</b>';
const comboArt = (id: RecipeId) => icon(recipes[id].art);

export function timeOf(match: Match, timing: TimingOptions, index: number, state: Campaign) {
  return match.recipe === 'bloom' ? `${timing.bloomStart === 'ready' ? '즉시' : displayTime(bloomPeriod(state.mastery.bloom ?? 0)) + '초 시작'} · ${displayTime(bloomPeriod(state.mastery.bloom ?? 0))}초마다`
    : displayTime(slotTime(timing, index, match.slot)) + '초';
}

export function comboLabel(match: Match) {
  return recipes[match.recipe].name + (match.recipe === 'rush' ? ' · ' + (Math.floor(match.cells[0] / 3) + 1) + '행'
    : match.recipe === 'diagonal' ? (match.cells[0] === 0 ? ' ↘' : ' ↙') : '');
}

function comboLines(active: readonly Match[], focused?: string) {
  if (!active.length) return '';
  const paths = active.map(match => {
    const points = match.cells.map(cell => [50 + cell % 3 * 100, 66 + Math.floor(cell / 3) * 100]);
    const bloom = match.recipe === 'bloom';
    const path = bloom ? 'M 15 14 H 285 V 287 H 15 Z' : 'M ' + points.map(point => point.join(' ')).join(' L ');
    return `<g data-combo="${match.key}" data-muted="${!!focused && focused !== match.key}">
      <path d="${path}" pathLength="100" vector-effect="non-scaling-stroke"/>
      ${bloom ? '<circle cx="150" cy="150" r="42" pathLength="100" vector-effect="non-scaling-stroke"/>' : points.map(([x, y]) => `<circle class="gp-combo-knot" cx="${x}" cy="${y}" r="4"/>`).join('')}
    </g>`;
  }).join('');
  return `<svg class="gp-combo-lines" viewBox="0 0 300 300" preserveAspectRatio="none" aria-hidden="true">${paths}</svg>`;
}

interface FloorGrid {
  target: number | null;
  trace: boolean;
}

export function gridView(board: Grid, state: Campaign, timing: TimingOptions, offset: number, highlighted?: string, pick?: string, readonly = false, floor?: FloorGrid) {
  const active = combinations(board, timing.diagonal);
  const marker = active.find(match => match.key === highlighted) ?? active.find(match => match.recipe === 'bloom') ?? active[0];
  const visible = floor?.trace ? active.filter(match => !highlighted || match.key === highlighted) : [];
  return `<div class="gp-grid-wrap"><div class="gp-grid">${board.map((id, slot) => `
    <button type="button" data-gp="slot" data-slot="${slot}" ${readonly ? 'disabled' : id ? 'draggable="true"' : ''}
      ${pressed(pick === 'slot:' + slot || floor?.target === slot)}
      data-match="${floor ? visible.some(match => match.cells.includes(slot)) : !!marker?.cells.includes(slot)}"
      ${id ? `data-rarity="${cards[id].rarity}" title="${cards[id].description}" data-pirate-tooltip` : ''}
      aria-label="${slot + 1}번 · ${displayTime(slotTime(timing, offset, slot))}초 · ${id ? skillName(id, state.levels[id]) : '빈칸'}">
      ${floor ? id ? `<div class="gp-skill-tile">${icon(id)}<b>${skillName(id, state.levels[id])}</b></div>` : '<i>+</i>'
        : `<span class="gp-slot-time"><b>${slot + 1}</b><span>${displayTime(slotTime(timing, offset, slot))}초</span></span>
          ${id ? next(id, state) : '<i>+</i>'}`}</button>`).join('')}</div>
    ${floor ? floor.trace ? comboLines(active, highlighted) : ''
      : marker ? `<div class="gp-connect" data-shape="${marker.recipe}" data-start="${marker.cells[0]}" aria-hidden="true"></div>` : ''}</div>`;
}

export function warnings(stage: Stage) {
  return stage.waves.map((wave, index) => `<li><b>${index + 1}${wave.rear ? ' · 후방 기습' : ''}</b>
    <span>${wave.groups.map(([kind, count]) => enemies[kind].name + ' ×' + count).join(' · ')}</span></li>`).join('');
}

const clues: Record<RecipeId, string> = {
  rush: '같은 검격 세 번이 한 줄을 달립니다.',
  diagonal: '세 검격이 판의 모서리에서 마주칩니다.',
  bloom: '여덟 검격이 중심의 강타를 둘러쌀 때 붉은 꽃이 피어납니다.',
};
export function requirements(id: RecipeId) {
  const needed: Partial<Record<SkillId, number>> = {};
  for (const skill of recipes[id].patterns[0].skillIds) needed[skill] = (needed[skill] ?? 0) + 1;
  return needed;
}

export function book(state: Campaign, favorites = false) {
  const visible = favorites ? recipeIds.filter(id => state.favorite.includes(id)) : recipeIds;
  if (!visible.length) return '<p>즐겨찾기 없음</p>';
  return `<p>${recipeIds.filter(id => state.journal[id] === 3).length} / ${recipeIds.length} 발견</p>
    ${visible.map(id => {
      const known = state.journal[id] ?? 0, recipe = recipes[id];
      if (!known) return '<article class="gp-book-row"><b>???</b><span>미발견</span></article>';
      if (known < 3) return `<article class="gp-book-row"><b>${recipe.name} · ${known === 1 ? '단서' : '부분 발견'}</b>
        <span>${known === 2 && id === 'bloom' ? '외곽 여덟 칸에 베기. 중앙의 기술은 미확인.' : clues[id]}</span></article>`;
      const required = Object.entries(requirements(id)).map(([skill, count]) =>
        `${cards[skill as SkillId].name} ${state.copies[skill as SkillId] ?? 0} / ${count}장`).join(' · ');
      return `<article class="gp-book-row" data-rarity="${recipe.rarity}">
        <b>${comboArt(id)} ${recipe.name} · ${rarityNames[recipe.rarity]}</b>
        <span>${recipe.description} ${recipe.mode === 'slot' ? '마지막 칸에서 발동.' : `${displayTime(bloomPeriod(state.mastery[id] ?? 0))}초마다 발동.`}</span>
        <span>${required} · 숙련 ${state.mastery[id] ?? 0}회</span>
        <nav>${button('favorite', state.favorite.includes(id) ? '★ 해제' : '☆ 즐겨찾기', `data-recipe="${id}"`)}
          ${button('goal', state.goal === id ? '목표 해제' : '수집 목표', `data-recipe="${id}"`)}
          ${recipe.patterns.map((_, index) => button('quick', id === 'rush' ? `${index + 1}행 배치` : id === 'diagonal' ? (index ? '↘ 배치' : '↙ 배치') : '빠른 배치',
            `data-recipe="${id}" data-pattern="${index}"`)).join('')}</nav>
      </article>`;
    }).join('')}`;
}

export function previewChange(state: Campaign, crew: CrewId, board: Grid, timing: TimingOptions) {
  const check = previewGrid(state, crew, board);
  const old = combinations(state.boards[crew], timing.diagonal);
  const updated = combinations(board, timing.diagonal);
  const gained = updated.filter(match => !old.some(existing => existing.key === match.key)).map(c => recipes[c.recipe].name);
  const lost = old.filter(match => !updated.some(existing => existing.key === match.key)).map(c => recipes[c.recipe].name);
  const index = Math.max(0, crewIds.filter(id => state.formation[id]).indexOf(crew));
  return `<p>${CREW[crew].name}</p>${gridView(board, state, timing, index, undefined, undefined, true)}
    <p>${board.flatMap((id, index) => state.boards[crew][index] === id ? [] :
      [`${index + 1}번 ${state.boards[crew][index] ? cards[state.boards[crew][index]!].name : '빈칸'} → ${id ? cards[id].name : '빈칸'}`]).join(' · ') || '변경 없음'}</p>
    <p>${[...gained.map(name => '+ ' + name), ...lost.map(name => '− ' + name)].join(' · ')}</p>
    ${Object.keys(check.missing).length ? `<p>부족 · ${Object.entries(check.missing).map(([id, quantity]) => `${cards[id as SkillId].name} ${quantity}장`).join(' · ')}</p>` : ''}
    ${!check.permitted ? '<p>이 선원이 사용할 수 없는 카드가 포함되어 있습니다.</p>' : ''}
    ${button('apply', '배치 적용', disabled(!check.allowed), true)}`;
}

export function inventory(state: Campaign) {
  const goal = state.goal ? requirements(state.goal) : {};
  return `<p>금화 ${state.gold} · 강화 비용은 장착하지 않은 같은 카드 ${upgradeCost}장</p>
    ${skillIds.map(id => `<article class="gp-book-row gp-stock" data-rarity="${cards[id].rarity}">
      <b>${icon(id)} ${skillName(id, state.levels[id])} · ${rarityNames[cards[id].rarity]}</b>
      <span>보유 ${state.copies[id] ?? 0} · 장착 ${equipped(state, id)} · 여분 ${spare(state, id)}
      ${goal[id] ? ` · 목표 ${Math.max(0, goal[id]! - (state.copies[id] ?? 0))}장 부족` : ''}</span>
      <nav>${button('buy', `구매 ${buyPrice(id)}`, `data-card="${id}" ${disabled(state.gold < buyPrice(id))}`)}
        ${button('sell', `판매 +${sellPrice(id)}`, `data-card="${id}" ${disabled(spare(state, id) < 1)}`)}
        ${button('upgrade', '종류 강화', `data-card="${id}" ${disabled(spare(state, id) < upgradeCost || (state.levels[id] ?? 1) >= maxCardLevel)}`)}</nav>
    </article>`).join('')}`;
}

export function battleLine(unit: Unit, fight: Fight, action?: SkillEvent) {
  const grid = fight.boards[unit.id], nextSlot = unit.nextSlot % 9, skill = grid[nextSlot];
  const start = slotTime(fight.timing, unit.index, 0);
  const cycle = Math.max(0, fight.time - start) % fight.timing.cycle / fight.timing.cycle;
  const remaining = Math.max(0, unit.nextAt - fight.time).toFixed(1);
  const bloom = unit.bloomAt === null ? '' : Math.max(0, unit.bloomAt - fight.time).toFixed(1) + '초';
  return `${face(unit.id)}<span class="gp-fighter-info">
    <span class="gp-vitals"><b>${CREW[unit.id].name}</b><small title="체력 ${unit.hp}/${unit.maxHp}">${unit.hp}<span class="gp-max-hp">/${unit.maxHp}</span></small></span>
    <progress class="gp-health" value="${unit.hp}" max="${unit.maxHp}" aria-label="체력"></progress>
    <span class="gp-action">
      <span>${action ? icon(action.effect) : ''}<b>${unit.hp ? action ? skillTitle(action.recipe ?? action.id) : '대기' : '전투 불능'}</b></span>
      ${unit.hp && unit.shield ? `<small title="보호막">+${unit.shield}</small>` : ''}
    </span>
    <span class="gp-next">${unit.hp ? `
      <small title="다음 ${nextSlot + 1}번 칸 · ${skill ? cards[skill].name : '빈칸'}">${nextSlot + 1} · ${remaining}초</small>
      ${bloom ? `<small class="gp-bloom" title="피의꽃" aria-label="피의꽃 ${bloom}">${comboArt('bloom')} ${bloom}</small>` : `<small>${skill ? cards[skill].name : '빈칸'}</small>`}` : ''}</span>
    <progress class="gp-cycle" value="${cycle}" max="1" aria-label="카드판 순환 진행률"></progress>
    </span>`;
}

const skillTitle = (id: string) => id === 'basic' ? '기본 공격'
  : Object.hasOwn(recipes, id) ? recipes[id as RecipeId].name : cards[id as SkillId]?.name ?? id;

export function resultView(fight: Fight, state: Campaign, stage: number, drops: SkillId[], trial: boolean, selected: SkillId | null) {
  const won = fight.outcome === 'win';
  const goal = state.goal ? requirements(state.goal) : {};
  return `<header class="gp-header"><div><small>${fight.stage.name}${trial ? ' · 모의 훈련' : ''}</small>
    <h1>${won ? '승리' : '패배'}</h1></div>${button('settle', won && !trial ? '보상 받고 정비' : '배치로 돌아가기',
      disabled(won && !trial && !selected), true)}</header>
    <div class="gp-result">
      <section class="gp-panel"><h2>전투 기록</h2>
        <p>${fight.wave} / ${fight.stage.waves.length} 웨이브 · ${displayTime(fight.time)}초 · ${fight.kills} 처치
        ${fight.reason === 'timeout' ? ' · 시간 초과' : fight.reason === 'down' ? ' · 전원 전투 불능' : ''}</p>
        ${fight.units.map(unit => `<details><summary>${CREW[unit.id].name} · 피해 ${unit.damage} · 치유 ${unit.healing} · 받은 피해 ${unit.received} · 흡수 ${unit.blocked}</summary>
          <ul>${Object.entries(unit.skills).map(([id, stats]) =>
            `<li>${skillTitle(id)} · ${stats.uses}회 · 피해 ${stats.damage}${stats.healing ? ` · 치유 ${stats.healing}` : ''}${stats.shield ? ` · 보호막 ${stats.shield}` : ''}</li>`).join('')}</ul></details>`).join('')}
        <details open><summary>주요 행동 기록</summary><ul class="gp-log">
        ${fight.log.filter(event => event.text).map(event => `<li><time>${displayTime(event.time)}초</time> ${event.text}</li>`).join('')}</ul></details>
      </section>
      <section class="gp-panel"><h2>전리품</h2>
        <p>${trial ? '훈련 보상은 본편에 반영되지 않습니다.' : drops.length ? '자동 수집 · ' +
          skillIds.filter(id => drops.includes(id)).map(id => `${cards[id].name} ×${drops.filter(drop => drop === id).length}`).join(' · ')
          : '획득 카드 없음'}</p>
        ${won && !trial ? `<h3>카드 한 장 선택</h3><div class="gp-loot">
          ${stages[stage].rewards.map(id => `<button type="button" data-gp="reward" data-card="${id}" data-rarity="${cards[id].rarity}" ${pressed(id === selected)}>
            ${icon(id)}<b>${cards[id].name}</b><span>${rarityNames[cards[id].rarity]} · ${state.copies[id] ? `보유 ${state.copies[id]} / 장착 ${equipped(state,id)}` : '새 카드'}</span>
            ${goal[id] ? `<small>수집 목표 · ${Math.min(goal[id]!, (state.copies[id] ?? 0) + 1 + drops.filter(drop => drop === id).length)} / ${goal[id]}장</small>` : ''}</button>`).join('')}</div>` : ''}
      </section>
    </div>`;
}
