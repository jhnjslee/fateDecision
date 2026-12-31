import { CREW } from '../game/breakout';
import { face, icon } from '../breakout/cards';
import { equipped, type Campaign } from '../game/grid-combat/campaign';
import { cards, rarityNames, skillIds, type SkillId } from '../game/grid-combat/catalog';
import type { Fight } from '../game/grid-combat/combat';
import { displayTime } from './presentation';
import { button, requirements, skillTitle } from './view';
import './result.css';

const metrics = {
  damage: '가한 피해',
  bossDamage: '보스 피해',
  healing: '회복시킨 체력',
  received: '받은 피해',
  blocked: '보호막 흡수',
} as const;
export type ResultMetric = keyof typeof metrics;
export const isResultMetric = (value?: string): value is ResultMetric => !!value && Object.hasOwn(metrics, value);
const metricKeys = Object.keys(metrics) as ResultMetric[];
const amount = new Intl.NumberFormat('ko-KR');

function dropSummary(drops: readonly SkillId[]) {
  return skillIds.flatMap(id => {
    const count = drops.filter(drop => drop === id).length;
    return count ? [cards[id].name + ' ×' + count] : [];
  }).join(' · ');
}

export function rewardView(fight: Fight, state: Campaign, drops: readonly SkillId[], selected: SkillId | null, trial: boolean) {
  const goal = state.goal ? requirements(state.goal) : {};
  return `<section class="gp-reward-screen" data-area="${fight.stage.area}">
    <header><small>${fight.stage.name} · ${trial ? '모의 훈련' : '승리'}</small>
      <h1 data-post-heading tabindex="-1">카드 한 장 선택</h1></header>
    <div class="gp-reward-draft" role="group" aria-label="보상 카드">
      ${fight.stage.rewards.map(id => {
        const card = cards[id], chosen = id === selected, count = state.copies[id] ?? 0;
        const auto = drops.filter(drop => drop === id).length;
        return `<button type="button" class="gp-prize-card" data-gp="reward" data-card="${id}" data-rarity="${card.rarity}" aria-pressed="${chosen}">
          <span class="gp-prize-art">${icon(id)}<span class="gp-prize-rank">${rarityNames[card.rarity]}</span>
            ${chosen ? '<span class="gp-prize-check" aria-hidden="true">✓</span>' : ''}
          </span>
          <strong class="gp-prize-name">${card.name}</strong>
          <span class="gp-prize-description">${card.description}</span>
          <small class="gp-prize-count">${count ? `보유 ${count}장 · 장착 ${equipped(state, id)}장` : '새 카드'}
            ${goal[id] ? `<span>수집 목표 ${Math.min(goal[id]!, count + 1 + auto)} / ${goal[id]}장</span>` : ''}
          </small>
        </button>`;
      }).join('')}
    </div>
    ${drops.length && !trial ? `<p class="gp-reward-drops">자동 수집 · ${dropSummary(drops)}</p>` : ''}
    <footer>${button('confirm-reward', '선택 확정', selected ? '' : 'disabled', true)}</footer>
    </section>`;
}

function comparisonChart(fight: Fight, metric: ResultMetric) {
  const values = fight.units.map(unit => unit[metric]);
  const peak = Math.max(0, ...values);
  const magnitude = 10 ** Math.floor(Math.log10(Math.max(1, peak / 4)));
  const step = Math.max(1, Math.ceil(peak / (4 * magnitude)) * magnitude);
  const max = step * 4;
  const bossAppeared = fight.stage.waves.slice(0, fight.wave).some(wave => wave.groups.some(([kind]) => kind === 'jailer'));
  const empty = metric === 'bossDamage' && !bossAppeared ? '보스가 등장하지 않았습니다.' : '';
  return `<figure class="gp-stat-figure" id="gp-report-chart" data-metric="${metric}">
    <figcaption><b>${metrics[metric]}</b><span>합계 ${amount.format(values.reduce((sum, value) => sum + value, 0))}</span></figcaption>
    ${empty ? `<p class="gp-stat-empty">${empty}</p>` : ''}
    <ol class="gp-stat-rows">
      ${fight.units.map((unit, index) => {
        const value = values[index];
        return `<li class="gp-stat-row" data-crew="${unit.id}">
          <span class="gp-stat-crew">${face(unit.id)}<b>${CREW[unit.id].name}</b></span>
          <div class="gp-stat-track" aria-hidden="true"><span style="--share:${value / max * 100}%"></span></div>
          <data value="${value}">${amount.format(value)}</data></li>`;
      }).join('')}
    </ol>
    ${peak ? `<div class="gp-stat-scale" aria-hidden="true"><span></span><div>${[0, 1, 2, 3, 4].map(mark => `<span>${amount.format(mark * step)}</span>`).join('')}</div></div>` : ''}
    </figure>`;
}

export function resultView(fight: Fight, trial: boolean, metric: ResultMetric, retainedDrops: readonly SkillId[]) {
  const won = fight.outcome === 'win';
  return `<section class="gp-report" data-outcome="${won ? 'win' : 'loss'}">
    <header class="gp-report-header">
      <div><small>${fight.stage.name}${trial ? ' · 모의 훈련' : ''}</small>
        <h1 data-post-heading tabindex="-1">${won ? '승리' : '패배'} <span>전투 분석</span></h1></div>
      ${button('settle', '정비로 돌아가기', '', true)}
    </header>
    <div class="gp-result">
      <section class="gp-compare" aria-label="선원별 전투 수치">
        <nav class="gp-stat-tabs" aria-label="비교 지표">
          ${metricKeys.map(key => button('metric', metrics[key],
            `data-metric="${key}" aria-controls="gp-report-chart" aria-pressed="${metric === key}"`)).join('')}
        </nav>
        ${comparisonChart(fight, metric)}
      </section>
      <aside class="gp-report-record">
        <h2>전투 기록</h2>
        <dl class="gp-report-totals">
          <div><dt>웨이브</dt><dd>${fight.wave} / ${fight.stage.waves.length}</dd></div>
          <div><dt>전투 시간</dt><dd>${displayTime(fight.time)}초</dd></div>
          <div><dt>처치</dt><dd>${fight.kills}</dd></div>
        </dl>
        ${fight.reason === 'timeout' ? '<p>시간 초과</p>' : fight.reason === 'down' ? '<p>전원 전투 불능</p>' : ''}
        ${retainedDrops.length ? `<p>회수한 카드 · ${dropSummary(retainedDrops)}</p>` : ''}
        ${fight.units.map(unit => `<details><summary>${CREW[unit.id].name} 기술별 기록</summary>
          <ul>${Object.entries(unit.skills).map(([id, stats]) =>
            `<li>${skillTitle(id)} · ${stats.uses}회${stats.damage ? ` · 피해 ${amount.format(stats.damage)}` : ''}
              ${stats.healing ? ` · 치유 ${amount.format(stats.healing)}` : ''}${stats.shield ? ` · 부여한 보호막 ${amount.format(stats.shield)}` : ''}</li>`).join('')}</ul></details>`).join('')}
        <details><summary>주요 행동 기록</summary><ul class="gp-log">
          ${fight.log.filter(event => event.text).map(event => `<li><time>${displayTime(event.time)}초</time> ${event.text}</li>`).join('')}
        </ul></details>
      </aside>
    </div>
  </section>`;
}
