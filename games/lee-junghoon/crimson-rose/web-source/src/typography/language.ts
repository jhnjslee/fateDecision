import type { GameLanguage } from '../game/profile';
import { setTypographyLanguage } from '../typography';

const labels = new Map(`자유항구 — 해적단의 탄생|Free Harbor
성 지하 감옥|Castle Prison
성 지하 감옥을 탈출해 자유항구까지 진격하고 항구 경비대장을 격파하세요.|Escape the prison and defeat the captain of the harbor guard.
새로 출항하면 현재 원정 기록이 사라집니다.|Setting sail will replace your current expedition.
기본|Base
연계|Link
결과|Result
붉은장미해적단|Crimson Rose Pirates
붉은장미해적단 갑판|Crimson Rose Deck
기기를 가로로 돌리면 더 넓게 볼 수 있어요.|Rotate your device for a wider view.
게임 시작|Start Game
메인 메뉴|Main Menu
새 게임|New Game
세이브 관리|Manage Saves
세이브 삭제|Delete Save
빈 슬롯|Empty Slot
빈 슬롯이 없습니다.|All slots are in use.
최근 플레이|Last Played
파일 가져오기|Import
내보내기|Export
삭제|Delete
삭제했습니다.|Save deleted.
파일을 가져왔습니다.|Save imported.
개발자 모드|Developer Mode
도입|Prologue
감옥 탈출 완료|Prison Break Complete
전투 결과|Battle Results
이 탭에서만 진행할 수 있습니다.|Progress is kept in this tab.
저장 기록을 읽을 수 없습니다.|The save list could not be read.
이전 저장 기록을 읽을 수 없습니다.|The previous save could not be read.
이미 사용 중인 슬롯입니다.|This slot is already in use.
불러올 세이브가 없습니다.|There is no save to load.
슬롯이 다른 기록으로 바뀌었습니다.|This slot now contains a different save.
내보낼 세이브가 없습니다.|There is no save to export.
붉은장미해적단 세이브 파일을 선택하세요.|Choose a Crimson Rose Pirates save file.
세이브 파일이 너무 큽니다.|The save file is too large.
저장 기록을 처리할 수 없습니다.|The save operation failed.
화면을 탭해 시작|Tap to Begin
음악 재생|Play Music
소리 끄기|Mute
타이틀로|Return to Title
던전 입구|Dungeon Entrance
선장실|Captain’s Quarters
무기고|Armory
보급실|Supply Room
항로 선택|Choose Route
연습 모드|Practice Mode
지하 감옥 탐험|Explore the Dungeon
항해실|Navigation Room
선원실|Crew Quarters
훈련실|Training Room
보물창고|Treasure Vault
교역소|Trading Post
항해 일지|Voyage Journal
항해일지|Voyage Journal
갑판|Deck
선원|Crew
원소연구실|Elemental Lab
선술집|Tavern
원정 선택과 생존 항해|Expeditions and Survival Voyages
원정과 공통 설정|Expedition and Game Settings
도감과 항해 기록|Codex and Voyage Records
선원실과 카드 보물창고|Crew Quarters and Card Vault
선원 성장과 생존 연습|Crew Growth and Survival Practice
원정 출항과 이어하기|Start or Resume an Expedition
원정 교역소와 생존 상점|Expedition Trading Post and Survival Shop
생존 항해|Survival Voyage
생존 연습|Survival Practice
자유항구 — 해적단의 탄생|Free Harbor — Birth of the Crew
던전|Dungeon
해적선 최하층|The Lowest Deck
젖은 지하 감옥으로 들어가 해군의 방어선을 뚫고 간수장을 격파합니다.|Descend into the flooded dungeon, break the navy’s defenses, and defeat the chief warder.
난이도|Difficulty
전체 구역|Rooms
예상 시간|Estimated Time
기록 수집 중|Collecting Records
클리어|Clears
첫 클리어 전|Awaiting First Clear
주요 적|Key Enemies
보스|Boss
주요 보상|Key Rewards
기본·연계·특성 카드, 원정 인장과 선원 성장 경험치|Base, link and trait cards, expedition seals, and crew experience.
조건 · 출전 가능한 선원 1명 이상|Requires at least one available crew member.
구역과 웨이브|Rooms and Waves
미확인|Unknown
교전 후 도감 등록|Log after first encounter
출항 준비|Prepare to Sail
새 출항|New Expedition
이어하기|Continue Voyage
취소|Cancel
기록이 없습니다.|No records yet.
카드 보관함|Card Vault
카드 이름|Card Name
카드 이름 검색|Search by Card Name
판매 카드|Cards for Sale
직업별 뽑기 · 성장 교환|Draw by Class · Exchange Growth
발견 카드|Discovered Cards
발견 조합|Discovered Combinations
몬스터|Monsters
항해 업적|Voyage Achievements
도감|Codex
원정 기록|Expedition Records
기록|Records
포인트|Points
성장 포인트|Growth Points
원정 인장|Expedition Seals
인장|Seals
프리셋|Preset
즐겨찾기|Favorite
상점|Shop
장비 보관함|Equipment Locker
홈으로|Return to Deck
갑판으로|Return to Deck
‹ 갑판으로|‹ Return to Deck
장비|Equipment
영구 강화|Permanent Upgrades
장비 부위|Equipment Slot
장착 중인 장비|Equipped Gear
세트 효과|Set Bonuses
보유 장비|Owned Gear
설정|Settings
언어|Language
글꼴|Typeface
소리|Sound
붉은장미해적단 문장|Crimson Rose Pirates crest
붉은장미해적단 기획|Crimson Rose Pirates design
코드로 만든 픽셀 그래픽과 합성 효과음|Procedural pixel art and synthesized sound effects
프로젝트 로고, 타이틀·갑판·항해실 일러스트와 목재 질감|Project logo, title, deck and navigation room illustrations, and wood textures
전투 중에는 WASD 또는 방향키로 이동하며 무기는 자동으로 공격합니다. AUTO AIM 버튼 또는 F로 자동 조준을 전환합니다. ON에서는 화면 안의 가장 가까운 적을 조준하고, OFF에서는 IJKL 또는 마우스로 방향을 정합니다. 터치 화면에서는 끌어서 이동하고 탭한 쪽을 조준할 수 있습니다. Esc는 일시정지입니다. 레벨업 때는 ← →로 카드 사이를 이동하고 스페이스바나 숫자 키 1–3으로 선택하세요.|In combat, move with WASD or the arrow keys. Weapons attack automatically. Toggle auto aim with AUTO AIM or F. When on, it targets the closest enemy on screen. When off, aim with IJKL or the mouse. On touchscreens, drag to move and tap to aim. Press Esc to pause. When leveling up, use ← and → to browse cards and Space or 1–3 to choose.
전체 소리|Sound
배경음악과 전투 효과음을 켜거나 끕니다.|Toggle music and combat sound effects.
배경음악 음량|Music Volume
전투 효과 줄이기|Reduce Combat Effects
공격 범위는 표시하면서 화면에 겹치는 효과를 줄입니다.|Keep attack indicators while reducing layered effects.
메뉴에서는 방향키 또는 WASD로 이동하고 스페이스바로 선택합니다. Tab과 Shift+Tab으로 조작 항목을 차례로 이동하고 Esc로 돌아갑니다.|Navigate with the arrow keys or WASD and select with Space. Use Tab and Shift+Tab to move between controls and Esc to go back.
제작자|Credits
붉은장미해적단 프로젝트|Crimson Rose Pirates Project
세계관·캐릭터|World and Characters
게임 그래픽·효과음|Game Art and Sound
그래픽 리소스|Art Assets
메뉴 글꼴|Menu Typeface
보유 코인|Balance
부위마다 장비 하나를 장착합니다. 장착 효과는 다음 전투부터 모든 선원에게 적용됩니다.|Equip one item per slot. Gear bonuses apply to all crew members from the next battle.
아직 보유한 장비가 없습니다. 상점에서 구입하거나 전투에서 장비 상자를 찾아보세요.|No equipment owned. Buy some at the shop or look for gear chests in battle.
선원 선택|Choose Crew
선원 상세|Crew Details
스테이지 선택|Select Stage
스테이지 목록|Stage List
엔딩 다시 보기|Replay Ending
출항|Set Sail
요새|Fort
요새 표식을 따라 이동하세요|Follow the marker to the fort
훈련 시작|Start Training
문 안으로|Enter the Gate
잠김|Locked
체력|Health
기력|Stamina
최대 체력|Max Health
공격력|Attack
방어력|Armor
이동 속도|Move Speed
공격 범위|Attack Range
공격 쿨타임|Attack Cooldown
수집 반경|Pickup Radius
경험치 배율|Experience Multiplier
장착 무기|Equipped Weapon
기본 무기|Starting Weapon
고유 효과|Passive Ability
이정훈|Lee Jeong-hun
임병건|Lim Byeong-geon
유찬미|Yu Chan-mi
한경훈|Han Gyeong-hun
불굴의 선장|The Indomitable Captain
바다의 방랑자|Wanderer of the Sea
폭풍의 지휘자|Conductor of Storms
침묵의 거인|The Silent Giant
근접 성장형|Melee Specialist
원거리 수집형|Ranged Collector
광역 기동형|Mobile Area Control
중량 타격형|Heavy Striker
안개 너머의 초원|Meadow Beyond the Mist
난파선의 해안|Shipwreck Coast
검푸른 침엽수 숲|Dark Pine Forest
등불이 잠든 늪|Mire of Sleeping Lanterns
무너진 망루|The Fallen Watchtower
가라앉은 봉인의 방|Sunken Sealed Chamber
안개 너머의 초원을 지나 왕실 해군 요새의 경비대장을 쓰러뜨리세요.|Cross the misty meadow and defeat the guard captain at the Royal Navy Fort.
물웅덩이와 암초 사이로 난 길을 따라가세요.|Follow the trail between pools and reefs.
나무 사이를 비집고 달려 숲에 머무는 망령을 따돌리세요.|Race through the trees and shake off the forest wraiths.
깊은 물을 피해서 마른 땅을 따라 생존하세요.|Stay on dry ground and avoid deep water.
낡은 돌벽 사이로 몰려오는 망령을 따돌리세요.|Evade the wraiths closing in between the old stone walls.
석문 안에서 심해의 문지기가 기다립니다.|The Abyssal Gatekeeper awaits beyond the stone door.
왕실 해군 요새|Royal Navy Fort
경비대장|Guard Captain
심해의 문지기|Abyssal Gatekeeper
전장 지도|Battle Map
지도|Map
월드 디버그 지도|World Debug Map
현재 시야|In Sight
탐색 완료|Explored
미탐색|Unexplored
내 위치|My Position
전체|Full Map
닫기|Close
생존 전투|Survival Battle
자동 조준|Auto Aim
보유|Owned
남은 시간|Time Left
전장을 불러오는 중|Loading Battlefield
주변 지형과 선원을 준비하는 중입니다.|Preparing the terrain and crew.
일시정지|Paused
계속하기|Resume
계속|Resume
전투 종료|Battle Over
훈련 종료|Training Complete
훈련 보상은 이번 전투에만 적용됩니다.|Training rewards only apply to this battle.
다시 도전|Try Again
엔딩 보기|View Ending
상점으로|Visit Shop
훈련 도구|Training Tools
몬스터 추가|Spawn Enemies
보스 소환|Summon Boss
광대 소환|Summon Jester
체력 회복|Restore Health
무한 체력|Unlimited Health
상자 배치|Place Chest
성능 지표|Performance
숨은 보스 전장|Hidden Boss Arena
보물 상자|Treasure Chest
레벨 업|Level Up
보상|Reward
강화|Upgrade
특수공격|Special Attacks
남은 적|Enemies Left
플레이 시간|Play Time
엔딩|Ending
획득 장비|Loot Acquired
이번 전투에서 얻은 새 장비가 없습니다.|No new equipment found in this battle.
구매|Buy
보유 중|Owned
코인 부족|Not Enough Coins
금화|Gold
안개 속의 지하 감옥|Dungeons in the Mist
감옥 입구|Prison Entrance
수감자 통로|Prison Corridor
지하 창고|Underground Stores
버려진 감방|Abandoned Cell
간수 휴게실|Warders’ Quarters
처형장 입구|Execution Yard Gate
최종 감옥|Inner Prison
간수장|Chief Warder
정예 간수|Elite Warder
신참 해군 훈련병|Naval Recruit
강제 징집 잡역병|Pressed Conscript
해군 검병|Naval Swordsman
해군 방패병|Naval Shield Guard
경비 소총병|Guard Rifleman
중갑 경비병|Heavy Guard
해군 기수|Naval Standard-Bearer
던전 항로|Dungeon Route
출전 선원|Active Crew
선원 편성|Crew Loadout
출전 선원 선택|Select Active Crew
출전|Deploy
준비 완료|Ready
전투 시작|Begin Battle
다음 방|Next Room
다음 웨이브|Next Wave
보급 상점|Supply Shop
보유 카드|Card Inventory
획득할 카드|Choose a Card
보상 획득|Claim Reward
해제|Remove
장착|Equip
미장착|Empty
특성|Trait
기본|Base
연계|Link
결과|Result
공격 간격|Attack Interval
스킬 조합|Skill Combination
스킬 선택|Choose Skill
최대 강화 단계|Maximum Upgrade
던전 설정|Dungeon Settings
화면 흔들림|Screen Shake
전투 효과음|Combat Audio
UI 효과음|UI Audio
환경음|Ambient Audio
이펙트 강도|Effect Intensity
일반|Common
희귀|Rare
영웅|Heroic
전설|Legendary
장검|Longsword
권총|Pistol
무기|Weapon
갑옷|Armor
상의|Coat
하의|Trousers
장갑|Gloves
신발|Boots
모자|Hat
검사|Swordsman
전사|Warrior
소환수|Summoner
약사|Apothecary
베기|Slash
찌르기|Thrust
내려찍기|Cleave
올려베기|Rising Cut
횡베기|Sweeping Cut
전방 사격|Forward Shot
정밀 사격|Aimed Shot
근접 사격|Point-Blank Shot
닻 강타|Anchor Smash
대포 포격|Cannon Barrage
닻 밀치기|Anchor Shove
물 화살|Water Dart
화염 구슬|Flame Orb
물 정령|Water Spirit
보호막|Ward
회복약|Remedy
기운 북돋기|Rally
독병 투척|Poison Flask
연속 공격|Repeat Attack
다중 발사|Multishot
범위 확장|Extended Area
관통|Piercing
충격파|Shockwave
도탄|Ricochet
폭발|Explosion
추적|Homing
밀쳐내기|Knockback
지속 연장|Extended Duration
불의 기운|Fire Essence
물의 기운|Water Essence
바람의 기운|Wind Essence
번개의 기운|Lightning Essence
독의 기운|Poison Essence
대지의 기운|Earth Essence
빛의 기운|Light Essence
어둠의 기운|Dark Essence
가까운 적을 빠르게 벱니다.|Cut a nearby foe with a swift slash.
정면으로 깊게 찌릅니다.|Deliver a deep thrust straight ahead.
검을 크게 내려 적과 주변을 타격합니다.|Drive the blade down to hit the target and nearby foes.
아래에서 위로 베어 올립니다.|Strike from below with a rising cut.
전방의 적을 넓게 휩씁니다.|Sweep across a broad arc in front of you.
가까운 표적에게 탄환을 발사합니다.|Fire a bullet at a nearby target.
먼 적에게 강한 탄환을 발사합니다.|Fire a powerful shot at a distant enemy.
근거리에서 화력을 집중합니다.|Concentrate your fire at close range.
묵직한 닻으로 적 무리를 타격합니다.|Strike a group of enemies with a heavy anchor.
포탄이 표적과 주변에서 폭발합니다.|The shell explodes on impact, hitting nearby enemies.
큰 닻을 휘둘러 전방을 막습니다.|Swing an anchor to hold back approaching foes.
물을 모아 표적에게 날립니다.|Gather water and hurl it at a target.
표적 근처에서 불꽃이 퍼집니다.|Flames spread around the target.
표적 주변에 정령을 소환해 반복 공격합니다.|Summon a spirit that strikes repeatedly near the target.
피해가 집중된 아군에게 보호막을 부여합니다.|Ward an ally who is taking concentrated fire.
체력이 낮은 아군을 회복합니다.|Heal an ally with low health.
근처 아군의 피해량을 잠시 높입니다.|Briefly raise the damage of nearby allies.
병을 던져 뭉친 적을 공격합니다.|Hurl a flask into a group of enemies.
공격을 두 번 나누어 발동합니다.|Split the attack into two strikes.
최대 세 대상에 발사합니다.|Fire at up to three targets.
공격이 표적 주변까지 닿습니다.|Extend the attack to enemies around the target.
표적의 뒤쪽에 있는 적도 타격합니다.|Strike enemies behind the primary target.
공격이 충격파를 일으킵니다.|Release a shockwave on attack.
첫 표적에서 주변 적 하나로 튕깁니다.|Bounces from the first target to one nearby enemy.
표적 부근에 폭발 피해를 입힙니다.|Deal blast damage around the target.
탄환이 사라진 표적을 대신할 적을 추적합니다.|Projectiles seek a new target if their first target disappears.
피격된 적을 오른쪽으로 밀어냅니다.|Knock struck enemies to the right.
정령과 강화 시간이 늘고 회복·보호 효과가 커집니다.|Extend summons and buffs and strengthen healing and wards.
공격 시 화상을 적용할 수 있습니다.|Attacks can inflict a burn.
공격 시 적의 이동을 둔화할 수 있습니다.|Attacks can slow enemy movement.
장착자의 공격 간격을 줄입니다.|Reduces the wearer’s attack interval.
공격이 주변 적에게 연쇄 번개를 일으킬 수 있습니다.|Attacks can chain lightning to nearby foes.
공격 시 중첩되는 독을 적용할 수 있습니다.|Attacks can inflict stacking poison.
방어력을 올리며 공격 시 적을 경직시킬 수 있습니다.|Raises armor and lets attacks stagger enemies.
공격 시 가장 체력이 낮은 근처 아군을 회복하고 보호할 수 있습니다.|Attacks can heal and ward the nearby ally with the lowest health.
공격 시 생명력을 흡수하고 표적을 약화할 수 있습니다.|Attacks can drain health and weaken the target.
감옥 탈출|Prison Break
탈출 이어하기|Resume Escape
감옥 탈출 경로|Escape Route
메뉴|Menu
배치 안내|Card Guide
전투 계속|Resume Battle
전투 속도|Battle Speed
감옥 탈출 자동 전투|Prison Break Battle
처음부터 다시 시작할까요?|Start Over?
효과음|Sound Effects
배경음악|Music
한국어|Korean
브라우저 저장 불가 · 이 탭에서만 진행됩니다.|Saving is unavailable. Play continues in this tab.
나가면 전투 직전 배치부터 이어집니다.|Leaving resumes from your pre-battle layout.
배치와 보상은 자동 저장됩니다.|Cards and rewards autosave.
이번 탈출의 동료와 카드가 초기화됩니다.|This run’s crew and cards will reset.
다시 시작|Restart
확인|OK
돌아가기|Back
해적단|Crew
선장|Captain
방랑자|Wanderer
가희|Songstress
포술장|Gunner
선원 배치|Crew Layout
연쇄 보드|Chain Board
가로 연쇄|Chain Across
세로 공명|Match Columns
회수|Clear
손패|Hand
손패로|Return to Hand
선택 후 배치 · 끌어놓기|Tap or Drag
시작|Start
마무리|Finisher
비어 있음|Empty
끊김|Unlinked
보스 도전|Fight Boss
기본 공격|Basic Attack
연쇄 준비|Chain Ready
연쇄 준비 완료|Chain Ready
빈칸을 만나면 발동이 멈춥니다|Gaps stop the chain
놓을 칸을 선택하세요|Pick a Slot
카드를 선택하세요|Select a Card
맞교환|Swap
발동 끊김|Unlinked
앞 카드와 빈칸을 남기면 발동하지 않아요.|Leave a gap before a card and it won’t fire.
손패에서 사용할 카드를 먼저 고르세요.|Choose a card from your hand first.
피해|Damage
지원|Support
공명|Match
마지막 증원|Final Reinforcements
방어 붕괴|Guard Broken
철구 강타 예고|Chain Slam Incoming
간수장 기절|Warden Stunned
안뜰|Courtyard
성문 경비대|Gate Guard
쇠사슬 간수장|Chain Warden
간수들이 눈치챘어. 문을 뚫자!|They spotted us. Break through!
감옥의 경비병과 탈옥수|Guards and Escapees
방패 뒤를 노려. 궁수부터 잡는다!|Aim past the shields. Archers first!
방패병 뒤에 숨은 궁수|Archers Behind Shields
기병이 몰려온다. 발을 묶어!|Chargers incoming. Stop them!
돌격병의 전열 돌파|Chargers Rush the Line
성문만 열면 바다가 보여.|The sea is just past that gate.
방패병과 궁수의 협공|Shields and Archers
저 쇠사슬을 끊으면 빈틈이 생겨.|Break the chain to expose him.
쇠갈고리 · 관통탄 · 닻으로 사슬 파괴|Hook, shot or anchor breaks chains
강철|Steel
화염|Fire
물|Water
번개|Lightning
독|Poison
장미 베기|Rose Slash
화약통|Powder Keg
관통탄|Piercing Shot
쇠갈고리|Iron Hook
밀물|Tide
벼락|Bolt
물안개|Mist
독무|Poison Haze
치유의 노래|Healing Song
방벽의 노래|Ward Song
닻 내려치기|Anchor Slam
함포 사격|Cannon Shot
산탄|Grapeshot
근접|Melee
전열을 넓게 벤다|Sweeps the front line
모은 적을 한 번에|Hits grouped foes
주변에 불을 붙인다|Ignites nearby foes
강철 뒤에 범위 증가|Wider after steel
후열까지 꿰뚫는다|Pierces the back line
다음 표적은 후열|Passes the back-line target
마지막 명중 위치로 연계|Passes the last hit location
범위 안에 지속 독 피해|Applies poison damage over time in an area
출전 준비|Prepare for Battle
스킬북|Skill Book
파티 요약|Party Overview
파티 카드판|Party Boards
카드 관리|Manage Cards
카드 회수|Return Card
출전 해제|Remove from Party
웨이브 예고|Wave Preview
모의 훈련|Practice
전투 실험 설정|Battle Test Options
모의 훈련 열기|Open Practice
첫 카드|First Card
사용 가능|Usable
여분|Spare
활성 조합|Active Combos
카드판 프리셋|Board Preset
현재 카드판 저장|Save Current Board
저장한 배치 불러오기|Load Board Preset
돌진베기|Rush Slash
사선 베기|Diagonal Slash
피의꽃|Blood Blossom
올 베기|All Slash
빠른 배치|Quick Place
빠른 배치 미리보기|Quick Place Preview
프리셋 미리보기|Preset Preview
배치 적용|Apply Layout
먼저 완성|Earliest Match
정방향 우선|Main Diagonal First
추가 발동|Additional Cast
기본 카드 대체|Replace Base Cast
쿨타임 후 시작|Start on Cooldown
첫 슬롯과 함께|Cast with First Slot
선원별 0.5초 차이|Stagger Crew by 0.5s
패배 시 드롭 보존|Keep Drops on Defeat
승리|Victory
패배|Defeat
정비로 돌아가기|Return to Preparation
보상 받고 정비|Claim Rewards
배치로 돌아가기|Return to Board
전투 기록|Battle Report
주요 행동 기록|Battle Timeline
전투 불능|Knocked Out
전원 전투 불능|Party Knocked Out
획득 카드 없음|No Cards Collected
카드 한 장 선택|Choose One Card
자동 수집|Auto Collected
수집 목표|Collection Target
목표 해제|Clear Target
☆ 즐겨찾기|☆ Favorite
★ 해제|★ Remove Favorite
후방|Back
전방|Front
첫 발동|First Cast
발동 대기|Waiting to Cast
카드판 순환 진행률|Board Cycle Progress
정비 완료|Preparation Ready
스킬북 등록|Added to Skill Book
카드 자동 수집|Card Collected
저격 조준|Sniper Aim
돌진 예고|Charge Incoming
철구 강타|Chain Slam
카드판 저장 완료|Board Saved
종류 강화|Upgrade Card Type
시간 초과|Time Limit
새 카드|New Card
스킬북에서 단서를 확인하세요.|Check clues in the Skill Book.
훈련 카드와 보상은 본편에 저장되지 않습니다.|Practice cards and rewards are separate from the campaign.
훈련 보상은 본편에 반영되지 않습니다.|Practice rewards are separate from the campaign.
방랑자 전용|Wanderer Only
제압|Control
적을 끌어모은다|Pulls enemies together
갑옷·사슬 파괴|Breaks armor and chains
파도|Wave
적을 밀고 적신다|Pushes and soaks foes
벼락 전에 사용|Use before Bolt
전격|Shock
적 사이를 튄다|Jumps between enemies
젖은 적 추가 피해|Bonus against wet foes
둔화|Slow
적을 적시고 늦춘다|Soaks and slows foes
중독|Poison
독이 계속 번진다|Poison keeps spreading
화염 뒤에 범위 증가|Wider after fire
회복|Heal
선원 체력 회복|Heals the crew
번개 뒤에 회복 증가|Heals more after lightning
보호|Ward
피해를 흡수한다|Absorbs damage
번개 뒤에 보호 증가|Stronger after lightning
기절|Stun
적을 멈춰 세운다|Stops enemies
간수장 사슬 파괴|Breaks the warden’s chain
포격|Bombard
주변을 폭격한다|Blasts nearby foes
넓게 흩뿌린다|Fires a wide spread
전열 무리 소탕|Clears the front line
가까운 무리를 넓게 벱니다.|Sweep through nearby foes.
표적의 발밑에 화약통을 던져 주변을 불태웁니다.|Throw a keg that ignites nearby foes.
앞줄부터 후열까지 관통해 마지막으로 맞힌 위치를 다음 카드에 넘깁니다.|Pierce the ranks and pass the last hit to the next card.
주변의 적을 표적에게 끌어모으고 갑옷과 간수장의 쇠사슬을 부숩니다.|Pull foes together and break armor or the warden’s chain.
물결로 적을 밀어내고 흠뻑 적십니다.|Push enemies back and soak them.
가까운 적에게 번개가 옮겨 붙습니다. 젖은 적에게 더 강합니다.|Chain lightning through nearby foes. Wet foes take more damage.
넓은 물안개로 적의 전진을 늦추고 젖게 합니다.|Soak and slow foes in a wide mist.
독구름으로 여러 적에게 지속 피해를 줍니다.|Poison a group of enemies over time.
선원들의 공용 체력을 회복합니다.|Restore shared crew HP.
다음 피해를 받아내는 보호막을 만듭니다.|Create a shield that absorbs damage.
무거운 닻으로 표적과 주변 적을 기절시키고 쇠사슬 부수기를 돕습니다.|Stun a group and help break the warden’s chain.
묵직한 포탄으로 표적 주변을 폭발시킵니다.|Blast the target and nearby foes.
넓게 퍼지는 산탄으로 앞줄과 양옆의 적을 훑습니다.|Sweep the front and flanks with a wide spread.
검과 권총으로 탈출을 이끄는 선장|Leads the escape with sword and pistol
물과 번개로 군중을 제압하는 방랑자|Controls crowds with water and lightning
독과 노래로 전열을 지키는 가희|Holds the line with poison and song
닻과 대포로 방어를 무너뜨리는 거인|Crushes defenses with anchor and cannon
도화선|Fuse
달궈진 철|Hot Steel
전도|Conduction
먹구름|Storm Cloud
증기|Steam
독연기|Toxic Smoke
부식|Corrosion
강철이 이어 준 표적을 중심으로 폭발 범위가 넓어집니다.|Widen the blast around the chained target.
강철 공격이 방어를 더 많이 뚫고 쇠사슬 부수기 효과가 커집니다.|Steel pierces more armor and damages chains more.
젖은 표적 주변에 최대 3명 더 번개가 옮겨 붙습니다.|Lightning jumps to up to 3 more foes near a wet target.
물 공격에 짧은 기절이 붙고 회복 및 보호막 효과가 커집니다.|Water briefly stuns. Healing and wards grow stronger.
넓은 증기가 적을 늦춥니다. 치유와 방벽은 주변에 증기를 피웁니다.|Steam slows foes. Healing and wards also create steam.
넓은 증기가 적을 늦춥니다.|Steam slows foes in a wide area.
화염이 독을 넓게 퍼뜨립니다.|Fire spreads poison farther.
다음 강철 공격에 맞은 적의 갑옷이 잠시 약해집니다.|The next steel hit briefly weakens armor.
카드를 고른 뒤, 왼쪽부터 두 칸을 이어 놓으세요.|Pick a card and fill two adjacent slots from the left.
빈칸 뒤의 카드는 발동하지 않아요. 카드를 붙여 놓으세요.|Gaps stop the chain. Place cards side by side.
같은 줄에 카드를 한 장 더 붙이면 연쇄가 시작돼요.|Add an adjacent card to start a chain.
세 장을 이으면 마지막 카드가 강해져요. 놓은 카드끼리 맞바꿀 수 있어요.|A third card gains power. Swap any two placed cards.
첫 카드부터 차례로 발동합니다. 순서를 바꾸면 다음 공격의 표적도 바뀌어요.|Cards fire in order. Swap them to change the next target.
쇠갈고리 · 관통탄 · 닻으로 사슬을 끊고, 기절한 간수장에게 화력을 모으세요.|Break the chain with a hook, shot or anchor. Hit the warden while stunned.
같은 속성을 세로로 맞추면 두 카드가 공명합니다.|Match elements in a column to boost both cards.
옆으로 이어 놓기|Link Cards
선원마다 왼쪽 첫 카드부터 반복합니다. 빈칸을 만나면 멈추고, 세 장을 이으면 마지막 타격이 강해집니다.|Each crew member starts at their leftmost card. A gap ends the chain. The third hit is stronger.
표적 물려주기|Pass the Target
관통탄이 후열까지 닿으면 다음 공격도 그곳에서 시작합니다. 화약통 앞에 강철을 놓아 폭발을 넓히세요.|Piercing Shot can pass a back-line target. Place Steel before Powder Keg for a wider blast.
세로로 공명하기|Match Elements
동료의 카드도 서로 바꿀 수 있습니다. 같은 열에 같은 속성을 두 장 맞추면 +18%, 세 장이면 +30%입니다.|Share cards across the crew. Match two elements in a column for +18% power, or three for +30%.
카드 옮기기|Move Cards
카드를 고른 뒤 칸을 누르거나 끌어 놓으세요. 두 칸을 차례로 누르면 교환합니다. ‘손패로’는 한 장, ‘회수’는 전부 돌려놓습니다.|Tap or drag a card to place it. Tap two slots to swap them. Return one to your hand or clear the board.
적을 적신 뒤 번개를 잇는다|Soak foes, then chain lightning
비 오는 날엔 내가 앞장서지.|I’ll lead when it rains.
독으로 깎고 노래로 버틴다|Weaken foes with poison and hold with songs
이 노랫소리가 들리면 일어서.|On your feet when you hear my song.
닻으로 묶고 포탄으로 끝낸다|Pin foes with an anchor and finish with cannon fire
문짝 하나쯤이야, 맡겨 두라고.|Leave that door to me.
한 장 더|Extra Copy
위력 강화|Power Boost
같은 카드 두 장 배치 가능|Place both copies
보유 카드의 여분 한 장을 얻어 다른 칸에도 배치할 수 있습니다.|Gain a spare copy to place in another slot.
이 종류의 모든 카드 위력을 기본값 기준으로 20% 높입니다.|Increase base power by 20% for all copies.
응급 치료|First Aid
함께 탈출할 동료|Choose a Crewmate
동료 합류|Recruit
전리품 선택|Choose Loot
보상 받기|Claim Reward
처치|Kills
사슬 파괴|Chains Broken
전투 시간|Battle Time
감옥 탈출 성공|Prison Break Complete
탈출 실패|Escape Failed
부서진 성문 너머, 붉은 돛이 바람을 받는다.|Beyond the broken gate, red sails catch the wind.
제한 시간 종료|Time’s Up
해적단 체력 소진|Crew Defeated
쇠갈고리와 관통탄을 엇갈려 발동해 철구를 끊어 보세요.|Stagger Iron Hook and Piercing Shot to break the chain.
쇠갈고리로 모은 뒤 화약통으로 한꺼번에 태워 보세요.|Gather foes with Iron Hook, then burn them with Powder Keg.
동료의 줄을 채우고 같은 속성끼리 세로로 맞춰 보세요.|Fill your crew’s rows and match elements down a column.`.split('\n').map((row) => row.split('|') as [string, string]));

const terms = [...labels.keys()].sort((a, b) => b.length - a.length);
const compound = new RegExp(terms.map((term) => term.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('|'), 'g');
const korean = /[가-힣]/u;
const known = (text: string): string => labels.get(text) ?? text;
const skill = (text: string): string => text.replace(/^(.*?)( \+\d+)?$/u, (_, name, bonus = '') => known(name) + bonus);

const breakoutPatterns: readonly [RegExp, (...groups: string[]) => string][] = [
  [/^슬롯 ([1-3]) 기록을 삭제할까요\?$/u, slot => `Delete the save in Slot ${slot}?`],
  [/^슬롯 ([1-3])(?: (.+))?$/u, (slot, action) => `Slot ${slot}${action ? ` · ${action === '이어하기' ? 'Continue' : known(action)}` : ''}`],
  [/^감옥 탈출\s+(\d+)\s*\/\s*(\d+)$/u, (wave, total) => `Prison Break · ${wave} / ${total}`],
  [/^(.+?) ([1-3])번 칸 (.+?)( · 끊김)?$/u, (crew, slot, card, disconnected) =>
    `${known(crew)} · Slot ${slot} · ${skill(card)}${disconnected ? ' · Unlinked' : ''}`],
  [/^(.+?)의 줄이 비었어요\. 새 동료에게도 카드를 놓으세요\.$/u, (crew) => `Place cards in ${known(crew)}’s row.`],
  [/^(.+?) 돌파\s*·\s*(\d+)명 처치\s*·\s*(\d+)회 마무리$/u, (name, kills, finishers) =>
    `${known(name)} cleared · Kills ${kills} · Finishers ${finishers}`],
  [/^“(.+?)”\s+(.+?) 합류 · 배치 한 줄과 카드 세 장$/u, (voice, name) =>
    `“${known(voice)}” · ${known(name)} joins · +1 row, +3 cards`],
  [/^(.+?) 합류!\s+새 카드 세 장을 얻었다\.$/u, (name) => `${known(name)} joins! +3 cards.`],
  [/^(.+?)\. 배치 행 1개와 (.+?)를 얻습니다\.$/u, (role, cards) =>
    `${known(role)}. +1 row and ${cards.split('·').map(known).join(', ')}.`],
  [/^(.+?) 한 장 추가$/u, (name) => `Extra ${skill(name)}`],
  [/^(.+?) 강화$/u, (name) => `${skill(name)} Upgrade`],
  [/^(.+?) 모두 기본 위력 \+(\d+)%$/u, (name, bonus) => `${skill(name)} · All copies +${bonus}% power`],
  [/^공용 체력을 (\d+) 회복합니다\.$/u, (amount) => `Restore ${amount} HP.`],
  [/^총 피해 ([\d,.]+)\s*·\s*남은 체력 (\d+) \/ (\d+)$/u, (damage, hp, maxHp) =>
    `Damage ${damage} · HP ${hp} / ${maxHp}`],
  [/^사슬 (\d+) \/ (\d+)\s+([\d.]+)초$/u, (current, maximum, seconds) => `Chain ${current} / ${maximum} · ${seconds}s`],
  [/^약점 노출\s+([\d.]+)초$/u, (seconds) => `Exposed · ${seconds}s`],
];

function breakoutText(text: string): string | undefined {
  for (const [pattern, format] of breakoutPatterns) {
    const match = text.match(pattern);
    if (!match) continue;
    const translated = format(...match.slice(1));
    if (!korean.test(translated)) return translated;
  }
  if (!text.includes(' 공명 · 해당 카드 위력 ')) return;
  const resonance = text.split('　').map((entry) => entry.match(/^(강철|화염|물|번개|독) 공명 · 해당 카드 위력 \+(\d+)%$/u));
  if (resonance.every((entry) => entry !== null)) {
    return resonance.map(([, element, bonus]) => `${known(element)} match · +${bonus}% power`).join('　');
  }
}

export function englishPreview(value: string): string {
  if (!korean.test(value)) return value;
  const text = value.trim();
  const exact = labels.get(text);
  if (exact) return value.replace(text, exact);
  const breakout = breakoutText(text);
  if (breakout) return value.replace(text, () => breakout);
  const formatted = text.replace(/(\d+)탄\s*·?\s*/gu, 'Stage $1 · ')
    .replace(/(\d+)연쇄 마무리/gu, '$1-Card Finisher').replace(/(\d+)연쇄/gu, 'Chain $1')
    .replace(/(\d+)장 발동/gu, (_, count) => `${count} ${count === '1' ? 'card' : 'cards'} active`)
    .replace(/(^| · )([^·]+?) 회수(?= · |$)/gu, (part, separator, name) =>
      labels.has(name) ? `${separator}Return ${known(name)}` : part)
    .replace(/(\d+(?:\.\d+)?)초/gu, '$1s').replace(/(\d+)코인/gu, '$1 coins')
    .replace(/(\d+)장/gu, '$1 cards').replace(/(\d+)번/gu, '$1').replace(/웨이브/gu, 'Wave')
    .replace(/(\d+)개 장착/gu, '$1 pieces equipped').replace(/(\d+)레벨/gu, 'Lv. $1')
    .replace(/(\d+)개/gu, '$1').replace(/(\d+)회/gu, '$1');
  if (text.length > 90) return value;
  const translated = formatted.replace(compound, (term) => labels.get(term)!);
  return korean.test(translated) ? value : value.replace(text, translated);
}

const translatedAttributes = ['title', 'aria-label', 'placeholder', 'alt'];
type Change = { original: string; displayed: string };

const minimapEnglish: Record<string, string> = { 항: 'N', 훈: 'T', 무: 'A', 보: 'S', 선: 'Q', 일: 'J', 원: 'D' };
const ignored = '#typography-studio, style, script, textarea';

export function mountGameLanguage(scope: HTMLElement) {
  const textValues = new WeakMap<Text, Change>();
  const attributeValues = new WeakMap<Element, Map<string, Change>>();
  let enabled = false;

  function update(value: string, previous: Change | undefined): Change {
    const original = value === previous?.displayed ? previous.original : value;
    return { original, displayed: enabled ? englishPreview(original) : original };
  }

  function updateText(node: Text) {
    if (node.parentElement?.closest(ignored)) return;
    const change = update(node.data, textValues.get(node));
    if (node.data !== change.displayed) node.data = change.displayed;
    textValues.set(node, change);
  }

  function updateAttribute(node: Element, name: string) {
    const value = node.getAttribute(name);
    if (value === null || node.closest(ignored)) return;
    const values = attributeValues.get(node) ?? new Map<string, Change>();
    const change = update(value, values.get(name));
    if (value !== change.displayed) node.setAttribute(name, change.displayed);
    values.set(name, change);
    attributeValues.set(node, values);
  }

  function walk(node: Node) {
    if (node instanceof Text) { updateText(node); return; }
    if (!(node instanceof Element) || node.closest(ignored)) return;
    for (const name of translatedAttributes) updateAttribute(node, name);
    for (const child of node.childNodes) walk(child);
  }

  const observer = new MutationObserver((changes) => {
    for (const { type, target, attributeName, addedNodes } of changes) {
      if (type === 'attributes' && target instanceof Element && attributeName) updateAttribute(target, attributeName);
      if (type === 'characterData' && target instanceof Text) updateText(target);
      if (type === 'childList') for (const node of addedNodes) walk(node);
    }
    observer.takeRecords();
  });

  return (locale: GameLanguage) => {
    if (enabled === (locale === 'en')) return;
    enabled = locale === 'en';
    observer.disconnect();
    walk(scope);
    if (enabled) observer.observe(scope, {
      attributes: true, attributeFilter: translatedAttributes, characterData: true, childList: true, subtree: true,
    });
    document.documentElement.lang = locale;
    document.title = enabled ? 'Crimson Rose Pirates' : '붉은장미해적단';
    setTypographyLanguage(enabled ? (label) => minimapEnglish[label] ?? englishPreview(label) : (label) => label);
  };
}
