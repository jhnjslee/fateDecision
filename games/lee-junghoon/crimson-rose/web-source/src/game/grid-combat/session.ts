import { timingDefaults, type TimingOptions } from './board';
import { availableStages, crewLevel, lootSeed, readCampaign, type Campaign } from './campaign';
import { crewIds, entranceBeforeSwarm, isSkill, stages, type SkillId, type Stage } from './catalog';
import { advance, createFight, type Fight } from './combat';

export interface PendingReward {
  stage: number;
  timing: TimingOptions;
  keepDrops: boolean;
  marching?: boolean;
  continuous?: boolean;
  conditionStats?: boolean;
  entranceSwarm?: boolean;
  steadyEngagement?: boolean;
  choice?: SkillId;
}

export function fightFor(state: Campaign, stage: number, timing: TimingOptions, marching = true, continuous = marching,
  conditionStats = true, stageBalance: Stage = stages[stage], steadyEngagement = continuous): Fight {
  return createFight({
    stage: stageBalance, marching, continuous, conditionStats, steadyEngagement, lootSeed: lootSeed(state, stage), boards: state.boards,
    formation: state.formation, timing, levels: state.levels, mastery: state.mastery, fatigue: state.fatigue,
    ranks: Object.fromEntries(crewIds.map(id => [id, crewLevel(state, id)])),
  });
}

export function readSession(raw: string | null) {
  const campaign = readCampaign(raw);
  let pending: PendingReward | undefined;
  try {
    const saved = JSON.parse(raw ?? 'null')?.pendingReward;
    if (!saved || !Number.isInteger(saved.stage) || saved.stage < 0 || saved.stage >= availableStages(campaign))
      return { campaign };
    const timing = { ...timingDefaults };
    const options = saved.timing;
    if (options?.cycle === 9 || options?.cycle === 18 || options?.cycle === 27) timing.cycle = options.cycle;
    if (options?.start === 2) timing.start = 2;
    if (options?.stagger === true) timing.stagger = true;
    if (options?.diagonal === 'main') timing.diagonal = 'main';
    if (options?.comboMode === 'replace') timing.comboMode = 'replace';
    if (options?.bloomStart === 'ready') timing.bloomStart = 'ready';
    const choice = isSkill(saved.choice) && stages[saved.stage].rewards.includes(saved.choice) ? saved.choice : undefined;
    pending = { stage: saved.stage, timing, keepDrops: saved.keepDrops === true,
      marching: saved.marching === true, continuous: saved.continuous === true,
      conditionStats: saved.conditionStats === true, entranceSwarm: saved.entranceSwarm === true, steadyEngagement: saved.steadyEngagement === true, choice };
  } catch {
    return { campaign };
  }
  return { campaign, pending };
}

export function restoreResult(campaign: Campaign, pending: PendingReward): Fight | undefined {
  if (!Object.values(campaign.formation).length) return;
  const stageBalance = pending.stage === 0 && !pending.entranceSwarm ? entranceBeforeSwarm : stages[pending.stage];
  const fight = fightFor(campaign, pending.stage, pending.timing, pending.marching === true,
    pending.continuous === true, pending.conditionStats === true, stageBalance, pending.steadyEngagement === true);
  advance(fight, fight.stage.duration + 1);
  return fight.outcome ? fight : undefined;
}
