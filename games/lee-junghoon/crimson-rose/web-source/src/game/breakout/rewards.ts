import { CARDS, CREW, MAX_CARD_COPIES, MAX_CARD_LEVEL, RECRUIT_IDS } from './catalog';
import { maximumHp } from './checkpoint';
import { seededRandom, shieldCapacity } from './combat-state';
import type { BreakoutCheckpoint, CardId, Reward } from './types';

const COUNTERS: readonly CardId[] = ['hook', 'shot', 'anchor'];

function pick<T>(options: readonly T[], roll: () => number): T | undefined {
  return options[Math.floor(roll() * options.length)];
}

export function restHealFor(state: BreakoutCheckpoint): number {
  if (state.phase !== 'reward') return 0;
  const maxHp = maximumHp(state.board.length);
  return Math.min(maxHp - state.hp, Math.round(maxHp * .20));
}

function firstAid(state: BreakoutCheckpoint): Extract<Reward, { kind: 'heal' }> {
  const maxHp = maximumHp(state.board.length);
  const amount = Math.round(maxHp * (state.wave === 4 ? .44 : .38));
  const healed = Math.min(amount, maxHp - state.hp - restHealFor(state));
  const shield = Math.min(shieldCapacity(maxHp), amount - healed);
  const benefits: string[] = [];
  if (healed) benefits.push(`추가 체력 ${healed} 회복`);
  if (shield) benefits.push(`다음 전투 보호막 +${shield}`);
  return { id: 'heal', kind: 'heal', title: '응급 치료', description: benefits.join(' · '), amount, healed, shield };
}

export function rewardsFor(state: BreakoutCheckpoint): Reward[] {
  if (state.phase !== 'reward') return [];
  if (state.wave === 1 || state.wave === 3) {
    return RECRUIT_IDS.filter((id) => !state.board.some((row) => row.crewId === id)).map((crewId) => {
      const { cards, role, name } = CREW[crewId];
      return {
        id: `recruit-${crewId}`, kind: 'recruit', crewId, title: name,
        cards: cards.slice(), description: `${role}. 배치 행 1개와 ${cards.map((card) => CARDS[card].name).join('·')}를 얻습니다.`,
      };
    });
  }

  const roll = seededRandom(Math.imul(state.seed, 0x85ebca77) ^ Math.imul(state.wave, 0x165667b1));
  const owned = [...new Set(state.inventory)];
  const front = new Set(state.board.flatMap(({ slots }) => slots.filter((id): id is CardId => id !== null)));
  const spareable = owned.filter((card) => state.inventory.filter((ownedCard) => card === ownedCard).length < MAX_CARD_COPIES);
  const bossCounters = spareable.filter((card) => COUNTERS.includes(card));
  const spare = pick(state.wave === 4 && bossCounters.length ? bossCounters : spareable, roll);

  const upgradable = owned.filter((card) => (state.cardLevels[card] ?? 1) < MAX_CARD_LEVEL);
  const equipped = upgradable.filter((card) => front.has(card));
  const counters = upgradable.filter((card) => COUNTERS.includes(card));
  const upgrade = pick(
    counters.length && state.wave === 4 ? counters : equipped.length ? equipped : upgradable,
    roll,
  );
  const choices: Reward[] = [];
  if (spare) {
    choices.push({
      id: `card-${spare}`, kind: 'card', cardId: spare, title: `${CARDS[spare].name} 한 장 추가`,
      description: '보유 카드의 여분 한 장을 얻어 다른 칸에도 배치할 수 있습니다.',
    });
  }
  if (upgrade) {
    choices.push({
      id: `upgrade-${upgrade}`, kind: 'upgrade', cardId: upgrade, title: `${CARDS[upgrade].name} 강화`,
      description: '이 종류의 모든 카드 위력을 기본값 기준으로 20% 높입니다.',
    });
  }
  choices.push(firstAid(state));
  return choices;
}
