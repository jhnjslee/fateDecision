import { CREW, type CrewId } from '../game/breakout';
import { standingSprite } from '../breakout/actors';
import { face, icon } from '../breakout/cards';
import { combinations, recipes, skillName, type RecipeId, type TimingOptions } from '../game/grid-combat/board';
import { availableStages, restCost, spare, type Campaign } from '../game/grid-combat/campaign';
import { fatigueCondition } from '../game/grid-combat/condition';
import { canEquip, cards, crewIds, enemies, positions, rank, skillIds, stages, type Position, type SkillId } from '../game/grid-combat/catalog';
import { book, button, comboLabel, gridView, inventory, timeOf, warnings } from './view';
import './prep.css';

export type PrepPanel = 'stage' | 'cards' | 'book' | 'favorites' | 'manage' | 'options' | 'party' | 'combos';
interface PrepView {
  state: Campaign; stageIndex: number; crew: CrewId; timing: TimingOptions;
  pick?: string; focused?: string; targetSlot: number | null;
  panel: PrepPanel; note: string; trial: boolean; developer: boolean; keepDrops: boolean;
  targetPosition: Position | null;
}

const pressed = (yes: boolean) => `aria-pressed="${yes}"`;
const disabled = (yes: boolean) => yes ? 'disabled' : '';
const panelNames: Record<PrepPanel, string> = {
  stage: '스테이지 정보', cards: '스킬 편성', book: '스킬 편성', favorites: '스킬 편성',
  manage: '카드 관리', options: '전투 실험 설정', party: '파티 카드판', combos: '활성 조합',
};

function settings(timing: TimingOptions, trial: boolean, keepDrops: boolean, developer: boolean) {
  const options = <T extends string | number>(current: T, variants: readonly [T, string][]) =>
    variants.map(([value, label]) => `<option value="${value}" ${current === value ? 'selected' : ''}>${label}</option>`).join('');
  return `<div class="gp-options"><div>
    <label>순환 <select data-change="cycle">${options(timing.cycle, [[9,'9초'],[18,'18초'],[27,'27초']])}</select></label>
    <label>첫 카드 <select data-change="start">${options(timing.start, [[0,'0초'],[2,'2초']])}</select></label>
    <label>사선 <select data-change="diagonal">${options(timing.diagonal, [['earliest','먼저 완성'],['main','정방향 우선']])}</select></label>
    <label>조합 <select data-change="comboMode">${options(timing.comboMode, [['extra','추가 발동'],['replace','기본 카드 대체']])}</select></label>
    <label>피의꽃 <select data-change="bloomStart">${options(timing.bloomStart, [['cooldown','쿨타임 후 시작'],['ready','첫 슬롯과 함께']])}</select></label>
    <label><input type="checkbox" data-change="stagger" ${timing.stagger ? 'checked' : ''}>선원별 0.5초 차이</label>
    <label><input type="checkbox" data-change="keepDrops" ${keepDrops ? 'checked' : ''}>패배 시 드롭 보존</label>
    ${developer ? '' : button(trial ? 'campaign' : 'trial', trial ? '본편으로' : '모의 훈련 열기')}
    ${trial ? `${button('practice-preset', '올 베기', 'data-preset="slash"')}${button('practice-preset', '피의꽃', 'data-preset="bloom"')}` : ''}
    </div></div>`;
}

function cardPanel({ state, crew, pick, targetSlot }: PrepView) {
  const selected = pick?.startsWith('card:') ? pick.slice(5) as SkillId : undefined;
  return `<details class="gp-card-search"><summary>검색·필터</summary>
    <div class="gp-card-filters"><input type="search" data-card-search placeholder="카드 검색" aria-label="카드 검색">
      <label><input type="checkbox" data-equip-filter> 장착 가능</label></div></details>
    <div class="gp-inventory">${skillIds.filter(id => state.copies[id]).map(id => {
      const usable = canEquip(id, crew), count = spare(state, id);
      return `<button type="button" class="gp-card" data-gp="card" data-card="${id}" data-rarity="${cards[id].rarity}"
        data-name="${cards[id].name}" data-usable="${usable && count > 0}"
        ${usable && count > 0 ? 'draggable="true"' : 'aria-disabled="true"'}
        ${pressed(id === selected)} title="${cards[id].description}" data-pirate-tooltip>
        ${icon(id)}<span><b>${skillName(id, state.levels[id])}</b><small>${usable ? `${count} / ${state.copies[id]}장` : '방랑자 전용'}</small></span></button>`;
    }).join('')}</div>
    ${selected ? `<p class="gp-card-detail">${cards[selected].description}</p>` : ''}`;
}

function bookmarks(panel: PrepPanel) {
  return `<nav class="gp-tray-tabs" aria-label="정비 메뉴">
    ${button('stage-info', '정보', pressed(panel === 'stage'))}
    ${button('cards', '스킬', pressed(panel === 'cards'))}
    ${button('book', '스킬북', pressed(['book', 'favorites'].includes(panel)))}
    ${button('summary', '요약', pressed(panel === 'party'))}
    ${button('hold', '관리', pressed(panel === 'manage'))}
    ${button('options', '설정', pressed(panel === 'options'))}
    </nav>`;
}

function stageSelect({ state, stageIndex, trial }: PrepView) {
  return `<select data-change="stage" aria-label="스테이지 선택">${stages.map((stage, i) =>
    `<option value="${i}" ${i === stageIndex ? 'selected' : ''} ${disabled(!trial && i >= availableStages(state))}>${stage.name}</option>`).join('')}</select>`;
}

function cardAction({ crew, pick, targetSlot }: PrepView) {
  const selected = pick?.startsWith('card:');
  return `<footer class="gp-tray-context"><b>${CREW[crew].name}</b>
    ${targetSlot === null ? '' : `<span>${targetSlot + 1}번 칸</span>${button('equip-target', '이 칸에 장착', disabled(!selected), true)}`}
    ${pick?.startsWith('slot:') ? button('return-card', '회수') : ''}</footer>`;
}

function panelContent(view: PrepView) {
  const { panel, state, stageIndex, crew, timing, focused, keepDrops, trial, developer } = view;
  const stage = stages[stageIndex];
  if (panel === 'manage') return inventory(state);
  if (panel === 'options') return settings(timing, trial, keepDrops, developer);
  if (panel === 'stage') {
    const kinds = [...new Set(stage.waves.flatMap(wave => wave.groups.map(([kind]) => kind)))];
    return `${developer ? `<h2>${stage.name}</h2>` : stageSelect(view)}<div class="gp-stage-chips"><b>웨이브 ${stage.waves.length}</b><span>${stage.duration}초</span></div>
      <ul class="gp-foes">${kinds.map(kind => `<li>${enemies[kind].name}</li>`).join('')}</ul>
      <ol class="gp-wave-list">${warnings(stage)}</ol>
      ${stage.id === 'entrance' ? button('prison-story', '도입 다시 보기') : ''}
      ${stage.id === 'jailer' ? '<small>철구 강타 · 전방 / 쇠사슬 휩쓸기 · 후방</small>' : ''}`;
  }
  if (panel === 'cards') return cardPanel(view);
  if (panel === 'party') {
    return `<div class="gp-summary">${crewIds.filter(id => state.formation[id]).map((id, index) =>
      `<section><h3>${CREW[id].name}</h3>${gridView(state.boards[id], state, timing, index, undefined, undefined, true)}</section>`).join('')}</div>`;
  }
  if (panel === 'combos') {
    const active = combinations(state.boards[crew], timing.diagonal);
    if (!active.length) return '<p>활성 조합 없음</p>';
    const index = Math.max(0, crewIds.filter(id => state.formation[id]).indexOf(crew));
    return `<div class="gp-tray-combos">${active.map(match => `<article data-combo="${match.key}">
      ${button('highlight', `<span class="gp-combo-swatch" aria-hidden="true"></span>${comboLabel(match)}`,
        `data-match-key="${match.key}" ${pressed(focused === match.key)}`)}
      <small>${timeOf(match, timing, index, state)}</small>
      <p>${recipes[match.recipe].description}</p></article>`).join('')}</div>`;
  }
  return `<nav class="gp-book-filter" aria-label="스킬북 보기">
    ${button('book', '전체', pressed(panel === 'book'))}
    ${button('favorites', '즐겨찾기', pressed(panel === 'favorites'))}
    </nav>${book(state, panel === 'favorites')}`;
}

export function prep(view: PrepView) {
  const { state, stageIndex, crew, timing, panel, pick, targetSlot, targetPosition, focused, note, developer } = view;
  const stage = stages[stageIndex], party = Object.values(state.formation);
  const position = state.formation[crew];
  const index = Math.max(0, crewIds.filter(id => state.formation[id]).indexOf(crew));
  const board = state.boards[crew];
  const active = combinations(board, timing.diagonal);
  const tracing = panel === 'combos';
  return `<section class="gp-prep-scene gp-refit" data-area="${stage.area}" data-placement="${!!targetPosition}">
    <div class="gp-scene-nav">
      ${button('title', '‹', 'aria-label="제목 화면으로" title="제목 화면으로"')}
      ${developer ? stageSelect(view) : ''}
    </div>
    <div class="gp-scene-main">
      <div class="gp-floorboards">
        <section class="gp-floor-formation" aria-label="선원 진형">
          <h2>선원 진형</h2>
          <div class="gp-positions">${positions.map(pos => {
            const member = crewIds.find(id => state.formation[id] === pos);
            const label = `${rank(pos) === 'front' ? '전열' : '후열'} ${pos[1]}행 · ${member ? CREW[member].name : '빈 자리'}`;
            return `<button type="button" data-gp="position" data-position="${pos}" data-occupied="${!!member}" ${member ? `data-member="${member}"` : ''}
              data-current="${!targetPosition && !!member && member === crew}" ${pressed(targetPosition === pos)}
              aria-label="${label}">
              ${member ? `<span class="gp-standing" style="${standingSprite(member)}"></span>` : ''}
              </button>`;
          }).join('')}</div>
        </section>
        <section class="gp-editor gp-floor-editor" aria-label="선택한 동료의 카드판">
          <div class="gp-board-header"><h2>${CREW[crew].name}</h2>
            ${button('combos', active.length ? '조합 ' + active.length : '조합', pressed(tracing))}</div>
          ${gridView(board, state, timing, index, focused, pick, false, { target: targetSlot, trace: tracing })}
          <p class="gp-slot-preview" role="status"></p>
        </section>
      </div>
      <aside class="gp-tray" data-panel="${panel}" aria-label="${panelNames[panel]}">
        ${bookmarks(panel)}
        <div class="gp-tray-body">${panelContent(view)}</div>
        ${panel === 'cards' ? cardAction(view) : ''}
      </aside>
    </div>
    <footer class="gp-scene-footer">
      <div class="gp-crew-strip">
        <b class="gp-crew-heading">동료</b>
        <div class="gp-crew-tabs" role="group" aria-label="동료">
          ${state.unlocked.map(id => {
            const condition = fatigueCondition(state.fatigue[id] ?? 0);
            const conditionIcon = `<i class="gp-condition" data-band="${condition.band}" aria-hidden="true"></i>`;
            return button('crew', `${face(id)}<b>${CREW[id].name}</b>${conditionIcon}`,
              `data-crew="${id}" data-seated="${!!state.formation[id]}" ${pressed(!targetPosition && id === crew)}
                aria-label="${CREW[id].name} · ${condition.label}" title="${condition.label}"`);
          }).join('')}
        </div>
      </div>
      <div class="gp-scene-message">
        <span class="gp-note" role="status">${targetPosition ? '배치할 동료를 선택하세요' : note}</span>
        ${targetPosition ? button('cancel-position', '취소') : ''}
      </div>
      <div class="gp-scene-actions">
        ${panel === 'cards' ? button('unseat', '해제', disabled(!position || !!targetPosition)) : ''}
        ${state.fatigue[crew] ? button('rest', '휴식 ' + restCost,
          `title="금화 ${restCost} · ${CREW[crew].name}의 피로를 모두 회복" data-pirate-tooltip ${disabled(state.gold < restCost || !!targetPosition)}`) : ''}
        ${button('fight', '전투 시작', disabled(!party.length), true)}
      </div>
    </footer></section>`;
}
