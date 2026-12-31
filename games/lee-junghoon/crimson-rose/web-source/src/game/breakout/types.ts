export type CrewId = 'captain' | 'wanderer' | 'diva' | 'giant';
export type RecruitId = Exclude<CrewId, 'captain'>;
export type CardId =
  | 'slash' | 'powder' | 'shot' | 'hook'
  | 'water' | 'lightning' | 'mist'
  | 'poison' | 'remedy' | 'ward'
  | 'anchor' | 'cannon' | 'grapeshot';
export type Element = 'steel' | 'fire' | 'water' | 'lightning' | 'poison';
export type EnemyKind = 'guard' | 'prisoner' | 'archer' | 'shield' | 'charger' | 'jailer';
export type Phase = 'planning' | 'battle' | 'reward' | 'victory' | 'defeat';
export type Outcome = 'victory' | 'defeat';
export type EncounterId = 'entrance' | 'corridor' | 'courtyard' | 'gate' | 'jailer';
export type Area = 'prison' | 'courtyard' | 'gate';

export interface Point {
  x: number;
  y: number;
}

export interface CardDefinition {
  id: CardId;
  name: string;
  description: string;
  element: Element;
  crewId: CrewId;
}

export interface CrewDefinition {
  id: CrewId;
  name: string;
  role: string;
  cards: readonly CardId[];
}

export interface Encounter {
  id: EncounterId;
  name: string;
  area: Area;
  minSeconds: number;
  timeLimit: number;
}

export interface BoardRow {
  crewId: CrewId;
  slots: (CardId | null)[];
}

export interface Synergy {
  id: string;
  name: string;
  description: string;
}

export interface BoardLink {
  from: number;
  to: number;
  synergy: Synergy | null;
}

export interface BoardRowPreview {
  crewId: CrewId;
  startColumn: number | null;
  chain: number[];
  links: BoardLink[];
}

export interface Resonance {
  column: number;
  element: Element;
  rows: number[];
  bonus: number;
  description: string;
}

export interface BoardPreview {
  rows: BoardRowPreview[];
  resonances: Resonance[];
  canStart: boolean;
}

export interface Team {
  hp: number;
  maxHp: number;
  shield: number;
}

export type EnemyAction = 'advance' | 'ready' | 'attack' | 'charge' | 'telegraph' | 'stagger';
export type Ailment = 'burn' | 'poison' | 'slow' | 'sunder' | 'stun' | 'soak';

export interface EnemySnapshot extends Point {
  id: number;
  kind: EnemyKind;
  hp: number;
  maxHp: number;
  armor: number;
  action: EnemyAction;
  actionUntil: number;
  bossSkillAt: number | null;
  statuses: Partial<Record<Ailment, number>>;
  telegraph: {
    endsAt: number;
    remaining: number;
    maximum: number;
  } | null;
}

export interface CombatStats {
  spawned: number;
  defeated: number;
  damage: number;
  damageTaken: number;
  absorbed: number;
  healed: number;
  chains: number;
  finishers: number;
  synergies: number;
  breaks: number;
}

export interface RowSnapshot {
  crewId: CrewId;
  position: Point;
  column: number | null;
  nextAt: number;
  cooldown: number;
  casts: number;
  chains: number;
  finishers: number;
  damage: number;
}

export interface BattleResult {
  outcome: Outcome;
  reason: 'cleared' | 'health' | 'timeout';
  time: number;
  stats: CombatStats;
}

export type Reward =
  | { id: string; kind: 'recruit'; title: string; description: string; crewId: RecruitId; cards: readonly CardId[] }
  | { id: string; kind: 'card' | 'upgrade'; title: string; description: string; cardId: CardId }
  | { id: string; kind: 'heal'; title: string; description: string; amount: number; healed: number; shield: number };

interface EventBase {
  time: number;
}

export interface CardPosition {
  cardId: CardId;
  row: number;
  column: number;
}

interface SkillEvent extends EventBase, CardPosition {
  chain: number;
  from: Point;
  to: Point;
  targetIds: number[];
  synergy: Synergy | null;
  resonance: number;
  visualCombo?: 'rush' | 'diagonal' | 'bloom';
}

export interface Hit extends Point {
  enemyId: number;
  damage: number;
  defeated: boolean;
}

export type BreakoutEvent =
  | (SkillEvent & { type: 'cast'; endsAt: number })
  | (SkillEvent & { type: 'impact'; handoff: Point; hits: Hit[]; damage: number; healed: number; shield: number; targetRow?: number })
  | (EventBase & { type: 'basic'; style: 'strike' | 'projectile'; crewId: CrewId; row: number; from: Point; to: Point; hits: Hit[] })
  | (EventBase & { type: 'ailment'; status: 'burn' | 'poison'; hits: Hit[] })
  | (EventBase & { type: 'harm'; enemyId: number; kind: EnemyKind; from: Point; to: Point; targetRow?: number; damage: number; hpLost: number; absorbed: number })
  | (EventBase & { type: 'reinforcements'; enemyIds: number[]; wave: number; arrival: 'opening' | 'patrol' | 'reinforcement' })
  | (EventBase & { type: 'telegraph'; enemyId: number; from: Point; to: Point; targetRow?: number; endsAt: number; maximum: number })
  | (EventBase & { type: 'break'; enemyId: number; position: Point; endsAt: number } & Partial<CardPosition>)
  | (EventBase & { type: 'outcome'; result: BattleResult });

export interface BreakoutSnapshot {
  phase: Phase;
  seed: number;
  wave: number;
  encounter: Encounter;
  time: number;
  timeLimit: number;
  team: Team;
  restHeal: number;
  enemies: EnemySnapshot[];
  board: BoardRow[];
  rows: RowSnapshot[];
  crew: CrewId[];
  hand: CardId[];
  cardLevels: Partial<Record<CardId, number>>;
  rewards: Reward[];
  canStart: boolean;
  stats: CombatStats;
  outcome: Outcome | null;
  lastBattle: BattleResult | null;
}

export interface BreakoutCheckpoint {
  version: 1;
  seed: number;
  phase: Exclude<Phase, 'battle'>;
  wave: number;
  hp: number;
  shield: number;
  board: BoardRow[];
  inventory: CardId[];
  cardLevels: Partial<Record<CardId, number>>;
  lastBattle: BattleResult | null;
}

export interface BreakoutRun {
  snapshot(): BreakoutSnapshot;
  placeCard(cardId: CardId, row: number, column: number): boolean;
  moveCard(fromRow: number, fromColumn: number, toRow: number, toColumn: number): boolean;
  removeCard(row: number, column: number): boolean;
  startBattle(): boolean;
  advance(seconds: number): BreakoutEvent[];
  chooseReward(id: string): boolean;
  checkpoint(): BreakoutCheckpoint;
}
