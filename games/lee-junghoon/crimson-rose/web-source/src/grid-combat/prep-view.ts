import { CREW, type CrewId } from '../game/breakout';
import { standingSprite } from '../breakout/actors';
import { face, icon } from '../breakout/cards';
import { combinations, recipes, skillName, slotTime, type RecipeId, type TimingOptions } from '../game/grid-combat/board';
import { availableStages, crewLevel, spare, type Campaign } from '../game/grid-combat/campaign';
import { canEquip, cards, crewIds, enemies, positions, rank, skillIds, stages, type SkillId } from '../game/grid-combat/catalog';
import { displayTime } from './presentation';
import { book, button, gridView, inventory, timeOf, warnings } from './view';
import './prep.css';

export type PrepPanel = 'stage' | 'cards' | 'book' | 'favorites' | 'manage' | 'options';
interface PrepView {
  state: Campaign; stageIndex: number; crew: CrewId; timing: TimingOptions;
  pick?: string; focused?: string; targetSlot: number | null;
  panel: PrepPanel; note: string; trial: boolean; keepDrops: boolean;
}

const roles: Record<CrewId, string> = { captain: '검사', giant: '전사', wanderer: '소환수', diva: '약사' };
const pressed = (yes: boolean) => `aria-pressed="${yes}"`;
const disabled = (yes: boolean) => yes ? 'disabled' : '';
const panelNames: Record<PrepPanel, string> = {
  stage: '스테이지 정보', cards: '스킬 편성', book: '스킬 편성', favorites: '스킬 편성',
  manage: '카드 관리', options: '전투 실험 설정',
};

function settings(timing: TimingOptions, trial: boolean, keepDrops: boolean) {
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
    ${button(trial ? 'campaign' : 'trial', trial ? '본편으로' : '모의 훈련 열기')}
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

function skillTabs(panel: PrepPanel) {
  if (!['cards', 'book', 'favorites'].includes(panel)) return '';
  return `<nav class="gp-tray-tabs" aria-label="스킬 메뉴">
    ${button('cards', '보유 카드', pressed(panel === 'cards'))}
    ${button('book', '스킬북', pressed(panel === 'book'))}
    ${button('favorites', '즐겨찾기', pressed(panel === 'favorites'))}
    </nav>`;
}

function cardAction({ crew, pick, targetSlot }: PrepView) {
  const selected = pick?.startsWith('card:');
  return `<footer class="gp-tray-context"><b>${CREW[crew].name}</b>
    ${targetSlot === null ? '' : `<span>${targetSlot + 1}번 칸</span>${button('equip-target', '이 칸에 장착', disabled(!selected), true)}`}
    ${pick?.startsWith('slot:') ? button('return-card', '회수') : ''}</footer>`;
}

function panelContent(view: PrepView) {
  const { panel, state, stageIndex, crew, timing, focused, keepDrops, trial } = view;
  const stage = stages[stageIndex];
  if (panel === 'manage') return inventory(state);
  if (panel === 'options') return settings(timing, trial, keepDrops);
  if (panel === 'stage') {
    const kinds = [...new Set(stage.waves.flatMap(wave => wave.groups.map(([kind]) => kind)))];
    return `<div class="gp-stage-chips"><b>웨이브 ${stage.waves.length}</b><span>${stage.duration}초</span></div>
      <ul class="gp-foes">${kinds.map(kind => `<li>${enemies[kind].name}</li>`).join('')}</ul>
      <ol class="gp-wave-list">${warnings(stage)}</ol>
      ${stage.id === 'jailer' ? '<small>철구 강타 · 전방 / 쇠사슬 휩쓸기 · 후방</small>' : ''}`;
  }
  if (panel === 'cards') return cardPanel(view);
  const active = combinations(state.boards[crew], timing.diagonal);
  const index = Math.max(0, crewIds.filter(id => state.formation[id]).indexOf(crew));
  const combos = panel === 'book' && active.length ? `<div class="gp-tray-combos">${active.map(match =>
    button('highlight', `${icon(recipes[match.recipe].art)}${recipes[match.recipe].name} · ${timeOf(match, timing, index, state)}`,
      `data-match-key="${match.key}" ${pressed(focused === match.key)}`)).join('')}</div>` : '';
  return combos + book(state, panel === 'favorites');
}

export function prep(view: PrepView) {
  const { state, stageIndex, crew, timing, panel, pick, targetSlot, focused, note, trial } = view;
  const stage = stages[stageIndex], party = Object.values(state.formation);
  const position = state.formation[crew], modifier = position ? rank(position) : null;
  const index = Math.max(0, crewIds.filter(id => state.formation[id]).indexOf(crew));
  const board = state.boards[crew];
  const active = combinations(board, timing.diagonal);
  return `<section class="gp-prep-scene" data-area="${stage.area}">
    <header class="gp-scene-header">
      <div><small>${stageIndex + 1}/${stages.length} · ${trial ? '모의 훈련' : '정비'}</small>
        <h1><select data-change="stage" aria-label="스테이지 선택">${stages.map((stage, i) =>
          `<option value="${i}" ${i === stageIndex ? 'selected' : ''} ${disabled(!trial && i >= availableStages(state))}>${stage.name}</option>`).join('')}</select></h1>
      </div>
      <nav aria-label="정비 메뉴">
        ${button('stage-info', '정보', pressed(panel === 'stage'))}
        ${button('summary', '▤', 'title="파티 요약" aria-label="파티 요약" data-pirate-tooltip')}
        ${button('hold', '◇', `title="카드 관리" aria-label="카드 관리" data-pirate-tooltip ${pressed(panel === 'manage')}`)}
        ${button('options', '⚙', `title="전투 실험 설정" aria-label="전투 실험 설정" data-pirate-tooltip ${pressed(panel === 'options')}`)}
        ${button('title', '‹', 'title="타이틀로" aria-label="타이틀로" data-pirate-tooltip')}
      </nav>
    </header>
    <div class="gp-scene-main">
      <div class="gp-floorboards">
        <section class="gp-floor-formation" aria-label="선원 진형">
          <h2>선원 진형</h2>
          <div class="gp-formation-labels"><span>후열</span><span>전열</span></div>
          <div class="gp-positions">${positions.map(pos => {
            const member = crewIds.find(id => state.formation[id] === pos);
            const label = `${rank(pos) === 'front' ? '전열' : '후열'} ${pos[1]}행 · ${member ? CREW[member].name : '빈 자리'}`;
            return `<button type="button" data-gp="position" data-position="${pos}" data-occupied="${!!member}" ${pressed(member === crew)}
              aria-label="${label}" title="${label}">
              ${member ? `<span class="gp-standing" style="${standingSprite(member)}"></span>` : '<span class="gp-empty-mark" aria-hidden="true">◇</span>'}
              </button>`;
          }).join('')}</div>
        </section>
        <section class="gp-editor gp-floor-editor" aria-label="선택한 선원의 카드판">
          <div class="gp-board-header"><h2>${CREW[crew].name} <small>Lv.${crewLevel(state, crew)}</small></h2>
            <div class="gp-match-list"><b hidden>활성 조합 ${active.length}</b>${button('book', '조합 ' + active.length)}</div></div>
          <div class="gp-floor-card-layout">
            ${gridView(board, state, timing, index, focused, pick ?? (targetSlot !== null ? 'slot:' + targetSlot : undefined))}
            <ol class="gp-row-rail" aria-label="행별 장착 수">
              ${[0, 3, 6].map((first, row) => {
                const count = board.slice(first, first + 3).filter(Boolean).length;
                const start = displayTime(slotTime(timing, index, first));
                const end = displayTime(slotTime(timing, index, first + 2));
                const detail = `${row + 1}행 · ${start}–${end}초 · ${count} / 3장`;
                return `<li title="${detail}" aria-label="${detail}"><span>${count}/3</span></li>`;
              }).join('')}
            </ol>
          </div>
          <p class="gp-slot-preview" role="status"></p>
        </section>
      </div>
      <aside class="gp-tray" data-panel="${panel}" aria-label="${panelNames[panel]}">
        <header><h2>${panelNames[panel]}</h2>${panel === 'stage' ? '' : button('stage-info', '×', 'title="스테이지 정보로" aria-label="스테이지 정보로"')}</header>
        ${skillTabs(panel)}
        <div class="gp-tray-body">${panelContent(view)}</div>
        ${panel === 'cards' ? cardAction(view) : ''}
      </aside>
    </div>
    <footer class="gp-scene-footer">
      <div class="gp-crew-tabs">
        ${button('crew-menu', '선원', pressed(panel === 'cards' && targetSlot === null))}
        ${button('cards', '스킬', pressed(['cards','book','favorites'].includes(panel)))}
        ${state.unlocked.map(id => button('crew', `${face(id)}<span><b>${CREW[id].name}</b><small>${roles[id]}</small></span>`,
          `data-crew="${id}" data-seated="${!!state.formation[id]}" ${pressed(id === crew && panel !== 'stage')}`)).join('')}
      </div>
      <span class="gp-note" role="status">${note}</span>
      <div class="gp-scene-actions">
        ${panel === 'cards' ? `<span class="gp-seated">${modifier === 'front' ? '전방' : modifier === 'back' ? '후방' : '대기'}</span>${button('unseat','해제', disabled(!position))}` : ''}
        ${button('fight', '전투 시작', disabled(!party.length), true)}
      </div>
    </footer></section>`;
}
