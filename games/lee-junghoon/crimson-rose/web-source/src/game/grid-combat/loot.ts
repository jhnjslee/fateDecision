import { cards, rarities, rarityWeights, skillIds, type SkillId } from './catalog';

export function rollCard(seed: number, draw: number): SkillId {
  let value = Math.imul(seed ^ Math.imul(draw + 1, 0x9e3779b1), 0x85ebca6b);
  value = Math.imul(value ^ (value >>> 15), 0xc2b2ae35);
  const rarityRoll = ((value ^ (value >>> 16)) >>> 0) / 0x100000000 * 100;
  let remaining = rarityRoll;
  const rarity = rarities[rarityWeights.findIndex(weight => (remaining -= weight) < 0)];
  const eligible = skillIds.filter(id => cards[id].rarity === rarity);
  const kindRoll = Math.imul(value ^ (value >>> 11), 0x27d4eb2d) >>> 0;
  return eligible[kindRoll % eligible.length];
}
