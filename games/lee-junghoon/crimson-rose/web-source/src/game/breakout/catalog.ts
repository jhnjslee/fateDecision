import type { CardDefinition, CardId, CrewDefinition, CrewId, Element, Encounter, RecruitId } from './types';

export const COLUMN_COUNT = 3;
export const STARTING_CARDS: readonly CardId[] = ['slash', 'powder', 'shot', 'hook'];
export const RECRUIT_IDS: readonly RecruitId[] = ['wanderer', 'diva', 'giant'];
export const STARTING_HP = 152;
export const CREW_HP_BONUS = 22;
export const MAX_CARD_COPIES = 2;
export const MAX_CARD_LEVEL = 3;

export const ELEMENT_NAMES: Readonly<Record<Element, string>> = {
  steel: '강철',
  fire: '화염',
  water: '물',
  lightning: '번개',
  poison: '독',
};

export const CARDS: Readonly<Record<CardId, CardDefinition>> = {
  slash: { id: 'slash', name: '장미 베기', description: '가까운 무리를 넓게 벱니다.', element: 'steel', crewId: 'captain' },
  powder: { id: 'powder', name: '화약통', description: '표적의 발밑에 화약통을 던져 주변을 불태웁니다.', element: 'fire', crewId: 'captain' },
  shot: { id: 'shot', name: '관통탄', description: '앞줄부터 후열까지 관통해 마지막으로 맞힌 위치를 다음 카드에 넘깁니다.', element: 'steel', crewId: 'captain' },
  hook: { id: 'hook', name: '쇠갈고리', description: '주변의 적을 표적에게 끌어모으고 갑옷과 간수장의 쇠사슬을 부숩니다.', element: 'steel', crewId: 'captain' },
  water: { id: 'water', name: '밀물', description: '물결로 적을 밀어내고 흠뻑 적십니다.', element: 'water', crewId: 'wanderer' },
  lightning: { id: 'lightning', name: '벼락', description: '가까운 적에게 번개가 옮겨 붙습니다. 젖은 적에게 더 강합니다.', element: 'lightning', crewId: 'wanderer' },
  mist: { id: 'mist', name: '물안개', description: '넓은 물안개로 적의 전진을 늦추고 젖게 합니다.', element: 'water', crewId: 'wanderer' },
  poison: { id: 'poison', name: '독무', description: '독구름으로 여러 적에게 지속 피해를 줍니다.', element: 'poison', crewId: 'diva' },
  remedy: { id: 'remedy', name: '치유의 노래', description: '선원들의 공용 체력을 회복합니다.', element: 'water', crewId: 'diva' },
  ward: { id: 'ward', name: '방벽의 노래', description: '다음 피해를 받아내는 보호막을 만듭니다.', element: 'water', crewId: 'diva' },
  anchor: { id: 'anchor', name: '닻 내려치기', description: '무거운 닻으로 표적과 주변 적을 기절시키고 쇠사슬 부수기를 돕습니다.', element: 'steel', crewId: 'giant' },
  cannon: { id: 'cannon', name: '함포 사격', description: '묵직한 포탄으로 표적 주변을 폭발시킵니다.', element: 'fire', crewId: 'giant' },
  grapeshot: { id: 'grapeshot', name: '산탄', description: '넓게 퍼지는 산탄으로 앞줄과 양옆의 적을 훑습니다.', element: 'steel', crewId: 'giant' },
};

export const CREW: Readonly<Record<CrewId, CrewDefinition>> = {
  captain: { id: 'captain', name: '이정훈', role: '검과 권총으로 탈출을 이끄는 선장', cards: STARTING_CARDS },
  wanderer: { id: 'wanderer', name: '임병건', role: '물과 번개로 군중을 제압하는 방랑자', cards: ['water', 'lightning', 'mist'] },
  diva: { id: 'diva', name: '유찬미', role: '독과 노래로 전열을 지키는 가희', cards: ['poison', 'remedy', 'ward'] },
  giant: { id: 'giant', name: '한경훈', role: '닻과 대포로 방어를 무너뜨리는 거인', cards: ['anchor', 'cannon', 'grapeshot'] },
};

export const ENCOUNTERS: readonly Encounter[] = [
  { id: 'entrance', name: '감옥 입구', area: 'prison', minSeconds: 20, timeLimit: 28 },
  { id: 'corridor', name: '수감자 통로', area: 'prison', minSeconds: 25, timeLimit: 33 },
  { id: 'courtyard', name: '안뜰', area: 'courtyard', minSeconds: 25, timeLimit: 34 },
  { id: 'gate', name: '성문 경비대', area: 'gate', minSeconds: 25, timeLimit: 36 },
  { id: 'jailer', name: '쇠사슬 간수장', area: 'gate', minSeconds: 25, timeLimit: 38 },
];
