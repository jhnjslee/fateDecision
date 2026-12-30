import { CREW, type CrewId } from '../game/breakout';
import { face, icon } from '../breakout/cards';
import { bloomPeriod, combinations, recipeIds, recipes, skillName, slotTime, type Grid, type Match, type RecipeId, type TimingOptions } from '../game/grid-combat/board';
import { availableStages, buyPrice, crewLevel, equipped, maxCardLevel, previewGrid, sellPrice, spare, upgradeCost, type Campaign } from '../game/grid-combat/campaign';
import { canEquip, cards, crewIds, enemies, positionStats, positions, rank, rarityNames, skillIds, stages, type SkillId, type Stage } from '../game/grid-combat/catalog';
import { unitPoint, type Fight, type Unit } from '../game/grid-combat/combat';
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

export function gridView(board: Grid, state: Campaign, timing: TimingOptions, offset: number, highlighted?: string, pick?: string, readonly = false) {
  const active = combinations(board, timing.diagonal);
  const marker = active.find(match => match.key === highlighted) ?? active.find(match => match.recipe === 'bloom') ?? active[0];
  return `<div class="gp-grid-wrap"><div class="gp-grid">${board.map((id, slot) => `
    <button type="button" data-gp="slot" data-slot="${slot}" ${readonly ? 'disabled' : id ? 'draggable="true"' : ''}
      ${pressed(pick === 'slot:' + slot)} data-match="${!!marker?.cells.includes(slot)}" ${id ? `data-rarity="${cards[id].rarity}" title="${cards[id].description}" data-pirate-tooltip` : ''}
      aria-label="${slot + 1}번 · ${displayTime(slotTime(timing, offset, slot))}초 · ${id ? skillName(id, state.levels[id]) : '빈칸'}">
      <span class="gp-slot-time"><b>${slot + 1}</b><span>${displayTime(slotTime(timing, offset, slot))}초</span></span>
      ${id ? next(id, state) : '<i>+</i>'}</button>`).join('')}</div>
    ${marker ? `<div class="gp-connect" data-shape="${marker.recipe}" data-start="${marker.cells[0]}" aria-hidden="true"></div>` : ''}</div>`;
}

export function warnings(stage: Stage) {
  return stage.waves.map((wave, index) => `<li><b>${index + 1} · ${wave.at}초</b>
    <span>${wave.groups.map(([kind, count]) => enemies[kind].name + ' ×' + count).join(' · ')}</span></li>`).join('');
}

function option<T extends string | number>(values: readonly T[], current: T, labels: readonly string[] = []) {
  return values.map((value, index) => `<option value="${value}" ${value === current ? 'selected' : ''}>${labels[index] ?? value}</option>`).join('');
}

export function prep(state: Campaign, stageIndex: number, crew: CrewId, timing: TimingOptions, pick: string | undefined,
  focused: string | undefined, filter: SkillId[], note: string, trial: boolean, keepDrops: boolean) {
  const stage = stages[stageIndex], offset = Math.max(0, crewIds.filter(id => state.formation[id]).indexOf(crew));
  const position = state.formation[crew];
  const combos = combinations(state.boards[crew], timing.diagonal);
  const party = Object.values(state.formation);
  const modifier = position ? positionStats[rank(position)] : null;
  return `<header class="gp-header"><div><small>붉은장미해적단 v0.3</small><h1>출전 준비</h1></div><nav>
    ${button('book', '스킬북')}${button('summary', '파티 요약')}${button('hold', '카드 관리')}
    ${button('title', '타이틀로')}</nav></header>
  <div class="gp-prep">
    <section class="gp-panel gp-formation">
      <label>스테이지 <select data-change="stage">${stages.map((s, index) =>
        `<option value="${index}" ${index === stageIndex ? 'selected' : ''} ${disabled(!trial && index >= availableStages(state))}>${s.name}</option>`).join('')}</select></label>
      <div class="gp-field" data-area="${stage.area}">
        <div class="gp-positions"><span>후방</span><span>전방</span>
        ${positions.map(pos => {
          const member = crewIds.find(id => state.formation[id] === pos);
          return `<button type="button" data-gp="position" data-position="${pos}" ${pressed(member === crew)}
            aria-label="${pos}${member ? ` ${CREW[member].name}` : ' 빈 자리'}">
            ${member ? `${face(member)}<b>${CREW[member].name}</b>` : `<b>${pos}</b><span>＋</span>`}
          </button>`;
        }).join('')}</div>
      </div>
      <div class="gp-controls">${button('unseat', '출전 해제', disabled(!position))}
        <span>${party.length} / 4 출전</span>${trial ? '<b>모의 훈련</b>' : ''}</div>
      <p class="gp-mod">${modifier ? `${position} · 체력 ${Math.round(modifier.hp*100)}% · 방어 ${Math.round(modifier.armor*100)}% · 피해 ${Math.round(modifier.damage*100)}% · 치유 ${Math.round(modifier.heal*100)}%` : '대기 중 · 빈 위치 또는 교체할 슬롯 선택'}</p>
      <details class="gp-waves"><summary>웨이브 예고 · ${stage.waves.length}회</summary><ol>${warnings(stage)}</ol>${stage.id === 'jailer' ? '<p>간수장 · 전방 철구 강타와 후방 쇠사슬 휩쓸기가 번갈아 옵니다.</p>' : ''}</details>
    </section>
    <section class="gp-panel gp-editor">
      <div class="gp-crew-tabs">${state.unlocked.map(id => button('crew', `${face(id)}${CREW[id].name}`, `data-crew="${id}" ${pressed(id === crew)}`)).join('')}</div>
      <div class="gp-controls"><h2>${CREW[crew].name} Lv.${crewLevel(state, crew)}</h2>
        <span>${timing.cycle}초 순환 · 첫 발동 ${displayTime(slotTime(timing, offset, 0))}초</span>
        ${button('return-card', '카드 회수', disabled(!pick?.startsWith('slot:')))}</div>
      <div class="gp-editor-body">
        ${gridView(state.boards[crew], state, timing, offset, focused, pick)}
        <aside class="gp-match-list"><b>활성 조합 ${combos.length}</b>
          ${combos.map(match => button('highlight', `${comboArt(match.recipe)}<span><b>${recipes[match.recipe].name}</b>
            <small>${timeOf(match, timing, offset, state)}</small></span>`, `data-match-key="${match.key}" ${pressed(focused === match.key)}`)).join('') || '<small>스킬북에서 단서를 확인하세요.</small>'}
          <p class="gp-slot-preview" role="status"></p>
          <details class="gp-presets"><summary>카드판 프리셋</summary>${button('preset-save', '현재 카드판 저장')}
            ${button('preset-load', '저장한 배치 불러오기', disabled(!state.presets[crew]))}</details>
        </aside>
      </div>
    </section>
    <section class="gp-panel gp-hand">
      <div class="gp-controls"><h2>보유 카드</h2><label>검색 <input type="search" data-card-search placeholder="카드 이름"></label>
        <label><input type="checkbox" data-equip-filter> 사용 가능</label></div>
      <div class="gp-inventory">${filter.filter(id => state.copies[id]).map(id => {
        const usable = canEquip(id, crew), count = spare(state, id);
        return `<button type="button" class="gp-card" data-gp="card" data-card="${id}" data-rarity="${cards[id].rarity}" data-name="${cards[id].name}"
          data-usable="${usable && count > 0}" ${usable && count > 0 ? 'draggable="true"' : 'aria-disabled="true"'}
          ${pressed(pick === 'card:' + id)} title="${cards[id].description}" data-pirate-tooltip>
          ${icon(id)}<b>${skillName(id, state.levels[id])}</b><small>${usable ? `여분 ${count} / ${state.copies[id]}` : '방랑자 전용'}</small></button>`;
      }).join('')}</div>
    </section>
  </div>
  <footer class="gp-footer">
    <details class="gp-options"><summary>전투 실험 설정</summary><div>
      <label>순환 <select data-change="cycle">${option([9, 18, 27], timing.cycle, ['9초', '18초', '27초'])}</select></label>
      <label>첫 카드 <select data-change="start">${option([0, 2], timing.start, ['0초', '2초'])}</select></label>
      <label>사선 <select data-change="diagonal">${option(['earliest', 'main'], timing.diagonal, ['먼저 완성', '정방향 우선'])}</select></label>
      <label>조합 <select data-change="comboMode">${option(['extra', 'replace'], timing.comboMode, ['추가 발동', '기본 카드 대체'])}</select></label>
      <label>피의꽃 <select data-change="bloomStart">${option(['cooldown', 'ready'], timing.bloomStart, ['쿨타임 후 시작', '첫 슬롯과 함께'])}</select></label>
      <label><input type="checkbox" data-change="stagger" ${timing.stagger ? 'checked' : ''}> 선원별 0.5초 차이</label>
      <label><input type="checkbox" data-change="keepDrops" ${keepDrops ? 'checked' : ''}> 패배 시 드롭 보존</label>
      ${button(trial ? 'campaign' : 'trial', trial ? '본편으로' : '모의 훈련 열기')}
    </div></details>
    <span class="gp-note" role="status">${note}</span>
    ${button('fight', '전투 시작', disabled(!party.length), true)}
  </footer>`;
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

export function book(state: Campaign) {
  return `<p>${recipeIds.filter(id => state.journal[id] === 3).length} / ${recipeIds.length} 발견</p>
    ${recipeIds.map(id => {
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

export function battleLine(unit: Unit, fight: Fight) {
  const grid = fight.boards[unit.id], nextSlot = unit.nextSlot % 9, skill = grid[nextSlot];
  const start = slotTime(fight.timing, unit.index, 0);
  const cycle = Math.max(0, fight.time - start) % fight.timing.cycle / fight.timing.cycle;
  return `${face(unit.id)}<span><b>${CREW[unit.id].name} · ${unit.hp} / ${unit.maxHp}</b>
    <small>${unit.hp ? unit.last || '발동 대기' : '전투 불능'}${unit.shield ? ` · 보호막 ${unit.shield}` : ''}</small>
    ${unit.hp ? `<small>다음 ${nextSlot + 1}번 ${skill ? cards[skill].name : '빈칸'} · ${Math.max(0, unit.nextAt - fight.time).toFixed(1)}초</small>` : ''}
    ${unit.bloomAt !== null && unit.hp ? `<small class="gp-bloom">피의꽃 ${Math.max(0, unit.bloomAt-fight.time).toFixed(1)}초</small>` : ''}
    <progress value="${cycle}" max="1" aria-label="카드판 순환 진행률"></progress>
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
