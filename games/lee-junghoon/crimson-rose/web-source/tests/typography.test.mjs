import assert from 'node:assert/strict';
import { after, test } from 'node:test';
import { createServer } from 'vite';

const vite = await createServer({
  configFile: false,
  optimizeDeps: { noDiscovery: true, include: [] },
  server: { middlewareMode: true, hmr: false, ws: false },
});
after(() => vite.close());

const { defaults, normalizeSettings } = await vite.ssrLoadModule('/src/typography/settings.ts');
const { nearestGalmuriWeight } = await vite.ssrLoadModule('/src/typography/fonts.ts');
const { englishPreview } = await vite.ssrLoadModule('/src/typography/language.ts');
const { CARDS, CREW, ELEMENT_NAMES, ENCOUNTERS } = await vite.ssrLoadModule('/src/game/breakout/catalog.ts');
const { cardText } = await vite.ssrLoadModule('/src/breakout/cards.ts');
const { rewardSummary } = await vite.ssrLoadModule('/src/breakout/view.ts');

test('a saved typography profile round-trips and bounds untrusted JSON fields', () => {
  const settings = defaults();
  settings.weights.numbers = 700;
  settings.roles.caption.spacing = .4;
  assert.deepEqual(normalizeSettings(JSON.parse(JSON.stringify(settings))), settings);
  const imported = normalizeSettings({ family: '__proto__', scale: 50, roles: { body: { size: 2 } }, colors: { title: 'url(unsafe)' } });
  assert.equal(Object.hasOwn(imported, 'family'), false);
  assert.equal(imported.scale, 1.5);
  assert.equal(imported.roles.body.size, 8);
  assert.equal(imported.colors.title, defaults().colors.title);
});

test('Galmuri resolves weights to the bundled regular and bold faces', () => {
  assert.equal(normalizeSettings({ weights: { title: 600 } }).weights.title, 0);
  assert.equal(nearestGalmuriWeight(400), 400);
  assert.equal(nearestGalmuriWeight(600), 700);
  assert.equal(nearestGalmuriWeight(900), 700);
});

test('English preview replaces exact labels and dynamic numbers without rewriting unknown copy', () => {
  assert.equal(englishPreview('언어'), 'Language');
  assert.equal(englishPreview('항해실 · 항로 선택'), 'Navigation Room · Choose Route');
  assert.equal(englishPreview('남은 적 12'), 'Enemies Left 12');
  assert.equal(englishPreview('1탄 · 안개 너머의 초원'), 'Stage 1 · Meadow Beyond the Mist');
  assert.equal(englishPreview('등록되지 않은 문장'), '등록되지 않은 문장');
});

test('Prison Break translates the shared menus and all card, crew, and encounter labels', () => {
  const menus = {
    '감옥 탈출': 'Prison Break',
    '탈출 이어하기': 'Resume Escape',
    '원정 기록': 'Expedition Records',
    '설정': 'Settings',
    '음악 재생': 'Play Music',
    '타이틀로': 'Return to Title',
    '배치 안내': 'Card Guide',
    '메뉴': 'Menu',
    '다시 도전': 'Try Again',
    '전투 계속': 'Resume Battle',
    '전투 시작': 'Begin Battle',
    '일시정지': 'Paused',
  };
  for (const [label, english] of Object.entries(menus)) assert.equal(englishPreview(label), english);
  for (const label of [
    ...Object.values(CARDS).flatMap(({ name, description }) => [name, description]),
    ...Object.values(CREW).flatMap(({ name, role }) => [name, role]),
    ...Object.values(ELEMENT_NAMES), ...ENCOUNTERS.map(({ name }) => name),
    ...Object.values(cardText).flat(),
  ]) {
    assert.doesNotMatch(englishPreview(label), /[가-힣]/u, label);
  }
});

test('Prison Break keeps changing counts, slots, upgrades, and rewards in English text', () => {
  const samples = [
    ['감옥 탈출　2 / 5', 'Prison Break · 2 / 5'],
    ['감옥 탈출　5 / 5', 'Prison Break · 5 / 5'],
    ['한경훈 3번 칸 관통탄 +2 · 끊김', 'Han Gyeong-hun · Slot 3 · Piercing Shot +2 · Unlinked'],
    ['이정훈 1번 칸 비어 있음', 'Lee Jeong-hun · Slot 1 · Empty'],
    ['유찬미의 줄이 비었어요. 새 동료에게도 카드를 놓으세요.', 'Place cards in Yu Chan-mi’s row.'],
    ['안뜰 돌파　·　47명 처치　·　1회 마무리', 'Courtyard cleared · Kills 47 · Finishers 1'],
    ['총 피해 11,240　·　남은 체력 50 / 196', 'Damage 11,240 · HP 50 / 196'],
    ['사슬 17 / 52　1.4초', 'Chain 17 / 52 · 1.4s'],
    ['사슬 0 / 52　0.0초', 'Chain 0 / 52 · 0.0s'],
    ['약점 노출　3.7초', 'Exposed · 3.7s'],
    ['2연쇄 · 도화선 · 피해 128 · 지원 +15', 'Chain 2 · Fuse · Damage 128 · Support +15'],
    ['화약통 회수 · 2장 발동 · 달궈진 철', 'Return Powder Keg · 2 cards active · Hot Steel'],
    ['맞교환 · 3연쇄 마무리 · 세로 공명', 'Swap · 3-Card Finisher · Match Columns'],
    ['강철 공명 · 해당 카드 위력 +30%　화염 공명 · 해당 카드 위력 +18%', 'Steel match · +30% power　Fire match · +18% power'],
    ['관통탄 한 장 추가', 'Extra Piercing Shot'],
    ['관통탄 강화', 'Piercing Shot Upgrade'],
    ['관통탄 +1 모두 기본 위력 +20%', 'Piercing Shot +1 · All copies +20% power'],
    ['공용 체력을 86 회복합니다.', 'Restore 86 HP.'],
    ['유찬미 합류!　새 카드 세 장을 얻었다.', 'Yu Chan-mi joins! +3 cards.'],
  ];
  for (const [label, english] of samples) assert.equal(englishPreview(label), english);
  const card = CARDS.shot;
  const cardLabel = `${card.name} +2 · ${cardText.shot.join(' · ')}`;
  assert.equal(englishPreview(cardLabel), 'Piercing Shot +2 · Piercing · Pierces the back line · Passes the last hit location');
  const recruit = { kind: 'recruit', crewId: 'wanderer', title: CREW.wanderer.name };
  assert.equal(englishPreview(rewardSummary(recruit)), '“I’ll lead when it rains.” · Lim Byeong-geon joins · +1 row, +3 cards');
  assert.equal(englishPreview('임시 승선 기록 11,240　·　남은 체력 50 / 196'), '임시 승선 기록 11,240　·　남은 체력 50 / 196');
  assert.equal(englishPreview('전투 속도 ×1.5'), 'Battle Speed ×1.5');
});
