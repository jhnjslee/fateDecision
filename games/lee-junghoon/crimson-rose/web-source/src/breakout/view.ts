import { survivors } from './scout';
import { heroPortrait } from '../dungeon-hero-art';
import { pixelIcon } from '../dungeon-icons';
import { CARDS, CREW, ENCOUNTERS, previewBoard } from '../game/breakout';
import type { BreakoutSnapshot, CardId, CrewId, RecruitId, Reward } from '../game/breakout';
import { face, cardText, crewRole, icon, skillName, tabletop, tint } from './cards';

export interface RecordBook {
  defeated: number;
  chains: number;
  finishers: number;
  breaks: number;
  damage: number;
  time: number;
}

export function emptyBook(): RecordBook {
  return { defeated: 0, chains: 0, finishers: 0, breaks: 0, damage: 0, time: 0 };
}

export function tally(book: RecordBook, state: BreakoutSnapshot): RecordBook {
  const sum = { ...book };
  for (const key of Object.keys(sum) as (keyof RecordBook)[]) {
    sum[key] += key === 'time' ? state.time : state.stats[key];
  }
  return sum;
}

export function clock(seconds: number): string {
  return [Math.floor(seconds / 60), Math.floor(seconds % 60)].map(value => String(value).padStart(2, '0')).join(':');
}

const threats = [
  '감옥의 경비병과 탈옥수', '방패병 뒤에 숨은 궁수', '돌격병의 전열 돌파',
  '방패병과 궁수의 협공', '쇠갈고리 · 관통탄 · 닻으로 사슬 파괴',
];

export function hud(state: BreakoutSnapshot, speed: number): string {
  const { hp, maxHp, shield } = state.team;
  const battle = state.phase === 'battle';
  return `<header class="rb-hud">
    <div class="rb-location">${icon('rose')}<div><span>감옥 탈출　${state.wave} / ${ENCOUNTERS.length}</span>
      <strong>${state.encounter.name}</strong></div></div>
    <div class="rb-path" aria-label="감옥 탈출 경로">
      ${ENCOUNTERS.map((entry, n) => `<span class="rb-stop ${n + 1 < state.wave ? 'passed' : ''}" data-pirate-tooltip title="${entry.name}"
        ${n + 1 === state.wave ? 'aria-current="step"' : ''}><i>${pixelIcon(n + 1 < state.wave ? 'check' : n === 4 ? 'boss' : n % 2 ? 'chest' : 'sword')}</i></span>`).join('')}
    </div>
    <div class="rb-status">${pixelIcon('heart')}<div class="rb-life">
      <div class="rb-vitals"><span>해적단</span><b id="rb-health">${hp} / ${maxHp}</b><span id="rb-shield">${shield ? '+' + shield : ''}</span></div>
      <div class="rb-meter"><i id="rb-hp" style="width:${100 * hp / maxHp}%"></i></div>
    </div></div>
    <div class="rb-tools">
      ${battle ? `<button type="button" class="pirate-button" data-rb="speed" aria-label="전투 속도">×${speed}</button>`
    : `<button type="button" class="pirate-button" data-rb="guide" aria-label="배치 안내" data-pirate-tooltip title="배치 안내">${pixelIcon('book')}</button>`}
      <button type="button" class="pirate-button" data-rb="menu" aria-label="${battle ? '일시정지' : '메뉴'}" aria-keyshortcuts="Escape">
        ${pixelIcon(battle ? 'pause' : 'menu')}
      </button>
    </div>
  </header>`;
}

export function planning(state: BreakoutSnapshot): string {
  const threat = threats[state.wave - 1];
  return `<div class="rb-brief">
    <div class="rb-speech" id="rb-quote" hidden></div>
    <button type="button" class="rb-threat" data-rb="enemies">${pixelIcon(state.wave === 5 ? 'boss' : 'sword')}<span>${threat}</span> ›</button>
  </div>${tabletop(state)}`;
}

function tracker(state: BreakoutSnapshot, id: CrewId, row: number): string {
  const live = previewBoard(state.board).rows[row].chain;
  return `<div class="rb-track" data-track="${row}">
    <div class="rb-player">${face(id)}<b>${CREW[id].name}</b></div>
    <div class="rb-track-combo">
      <div class="rb-play-cards">
        ${state.board[row].slots.map((item, c) => `<span class="rb-play-card" data-pulse="${row}-${c}" ${live.includes(c) ? '' : 'data-silent'}
          aria-label="${item ? skillName(state, item) : ''}" style="${item ? tint(item) : ''}">${item ? icon(item) : '─'}</span>`).join('')}
      </div>
      <div class="rb-meter"><i data-charge="${row}"></i></div>
      <div class="rb-chain-report"><b data-chain="${row}">${live.length ? '연쇄 준비' : '기본 공격'}</b><small data-combo-total="${row}"></small></div>
    </div>
  </div>`;
}

export function battleView(state: BreakoutSnapshot): string {
  return `<div class="rb-battle-hud">
      <div class="rb-tally">${pixelIcon('sword')}<b id="rb-kills">0</b> 처치
        ${pixelIcon('rest')}<b id="rb-time">${clock(state.timeLimit)}</b></div>
      <div class="rb-boss" hidden>
        <div class="rb-boss-name">${pixelIcon('boss')}<b>쇠사슬 간수장</b><span id="rb-boss-hp"></span></div>
        <div class="rb-meter"><i id="rb-boss-life"></i></div>
      </div>
      <div class="rb-danger" role="status" hidden><b id="rb-danger-title"></b><span id="rb-danger-sub"></span>
        <div class="rb-meter"><i id="rb-chain-hp"></i></div></div>
      <div class="rb-sequence" id="rb-sequence" hidden aria-live="off"></div>
    </div><div class="rb-tracks" data-count="${state.crew.length}">${state.crew.map((id, i) => tracker(state, id, i)).join('')}</div>`;
}

const voices: Record<RecruitId, [string, string]> = {
  wanderer: ['적을 적신 뒤 번개를 잇는다', '비 오는 날엔 내가 앞장서지.'],
  diva: ['독으로 깎고 노래로 버틴다', '이 노랫소리가 들리면 일어서.'],
  giant: ['닻으로 묶고 포탄으로 끝낸다', '문짝 하나쯤이야, 맡겨 두라고.'],
};

function prize(choice: Reward, state: BreakoutSnapshot): string {
  if (choice.kind === 'recruit') {
    return `<span class="rb-portrait">${heroPortrait(choice.crewId, false)}</span>
      <span class="rb-rank">${crewRole[choice.crewId]}</span><b class="rb-prize-name">${choice.title}</b>
      <span class="rb-prize-text">${voices[choice.crewId][0]}</span>
      <span class="rb-unlocks">${choice.cards.map(id => `<span>${icon(id)}<b>${CARDS[id].name}</b></span>`).join('')}</span>`;
  }
  const image = choice.kind === 'heal' ? 'heal' : choice.cardId;
  const type = choice.kind === 'heal' ? '회복' : choice.kind === 'card' ? '한 장 더' : '위력 강화';
  const effect = choice.kind === 'card' ? cardText[choice.cardId][1] + ' · 같은 카드 두 장 배치 가능'
    : choice.kind === 'upgrade' ? `${skillName(state, choice.cardId)} 모두 기본 위력 +20%` : choice.description;
  return `<span class="rb-prize-art">${icon(image)}</span><span class="rb-rank">${type}</span>
    <b class="rb-prize-name">${choice.title}</b><span class="rb-prize-text">${effect}</span>`;
}

export function rewardSummary(reward: Reward): string {
  return reward.kind === 'recruit' ? `“${voices[reward.crewId][1]}”　${reward.title} 합류 · 배치 한 줄과 카드 세 장`
    : reward.kind === 'card' ? CARDS[reward.cardId].description : reward.description;
}

export function rewards(state: BreakoutSnapshot): string {
  const recruit = state.rewards[0].kind === 'recruit';
  return `<section class="rb-overlay rb-rewards" aria-labelledby="rb-reward-title">
    <div class="rb-callout"><span>${state.encounter.name} 돌파　·　${state.stats.defeated}명 처치　·　${state.stats.finishers}회 마무리</span>
      <h2 class="pirate-title" id="rb-reward-title">${recruit ? '함께 탈출할 동료' : '전리품 선택'}</h2>
    </div>
    <div class="rb-choices" data-recruit="${recruit}" data-count="${state.rewards.length}">
      ${state.rewards.map((choice, n) => `<button type="button" class="rb-prize" data-prize="${n}" aria-pressed="${!n}">
          ${prize(choice, state)}<span class="rb-tick">${pixelIcon('check')}</span>
        </button>`).join('')}
    </div>
    <div class="rb-choice-caption" role="status" id="rb-prize-note">${rewardSummary(state.rewards[0])}</div>
    <button class="pirate-button rb-start" data-pirate-button="primary" type="button" data-rb="confirm">
      ${pixelIcon(recruit ? 'crew' : 'chest')}<b>${recruit ? '동료 합류' : '보상 받기'}</b>
    </button>
  </section>`;
}

export function result(state: BreakoutSnapshot, record: RecordBook): string {
  const victory = state.phase === 'victory';
  const timedOut = state.lastBattle?.reason === 'timeout';
  const advice = timedOut && state.enemies.length && !state.enemies.some(e => e.kind === 'jailer') ? survivors(state)
    : state.wave === 5 ? '쇠갈고리와 관통탄을 엇갈려 발동해 철구를 끊어 보세요.'
    : state.wave === 1 ? '쇠갈고리로 모은 뒤 화약통으로 한꺼번에 태워 보세요.'
      : '동료의 줄을 채우고 같은 속성끼리 세로로 맞춰 보세요.';
  return `<section class="rb-overlay rb-result" aria-labelledby="rb-result-title">
    <div class="pirate-panel rb-ledger">
      <div class="rb-emblem">${icon(victory ? 'rose' : 'hook')}</div>
      <h2 id="rb-result-title">${victory ? '감옥 탈출 성공' : '탈출 실패'}</h2>
      <div class="rb-epilogue">${victory ? '부서진 성문 너머, 붉은 돛이 바람을 받는다.' :
        `${state.encounter.name} · ${timedOut ? '제한 시간 종료' : '해적단 체력 소진'}`}</div>
      <div class="rb-record">
        ${[['처치', record.defeated], ['연쇄', record.chains], ['마무리', record.finishers], ['사슬 파괴', record.breaks], ['전투 시간', clock(record.time)]]
          .map(([label, value]) => `<span>${label}<b>${value}</b></span>`).join('')}
      </div>
      <div class="rb-final-crew">${state.board.map(row => `<div>${heroPortrait(row.crewId, true)}
        <b>${CREW[row.crewId].name}</b>${row.slots.map(id => id ? icon(id) : '<span>─</span>').join('')}</div>`).join('')}</div>
      <div class="rb-final-tip">${victory ? `총 피해 ${record.damage.toLocaleString()}　·　남은 체력 ${state.team.hp} / ${state.team.maxHp}` : advice}</div>
      <div class="rb-actions"><button type="button" class="pirate-button" data-rb="title">타이틀로</button>
        <button type="button" class="pirate-button rb-start" data-pirate-button="primary" data-rb="retry"><b>다시 도전</b></button></div>
    </div>
  </section>`;
}

export function cardChain(ids: CardId[]): string {
  return ids.map(id => `<span style="${tint(id)}">${CARDS[id].name}</span>`).join('<i>→</i>');
}

export const guide = `<div class="rb-guide">
  <b>옆으로 이어 놓기</b>
  <div>${cardChain(['shot', 'powder', 'hook'])}</div>
  <span>선원마다 왼쪽 첫 카드부터 반복합니다. 빈칸을 만나면 멈추고, 세 장을 이으면 마지막 타격이 강해집니다.</span>
  <b>표적 물려주기</b>
  <span>관통탄이 후열까지 닿으면 다음 공격도 그곳에서 시작합니다. 화약통 앞에 강철을 놓아 폭발을 넓히세요.</span>
  <b>세로로 공명하기</b>
  <span>동료의 카드도 서로 바꿀 수 있습니다. 같은 열에 같은 속성이 두 장이면 +18%, 세 장이면 +30%입니다. 끊긴 카드는 제외됩니다.</span>
  <b>카드 옮기기</b>
  <span>카드를 고른 뒤 칸을 누르거나 끌어 놓으세요. 두 칸을 차례로 누르면 교환합니다. ‘손패로’는 한 장, ‘회수’는 전부 돌려놓습니다.</span>
</div>`;
