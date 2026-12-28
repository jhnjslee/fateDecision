# Pixel Atelier Codex 인수인계

이 문서는 Godot Game Library에 Pixel Atelier를 추가한 작업을 다른 Codex 채팅에서 이어가기 위한 기록이다. 프로젝트는 [jhnjslee/fateDecision](https://github.com/jhnjslee/fateDecision), 당시 로컬 경로는 `D:\Dev\fateDecision`이다. 아래 커밋과 검증 결과는 2026-12-29 한국 시간 작업 기준이다. 재개할 때는 저장소 루트의 [AGENTS.md](../AGENTS.md), 현재 Git 상태, 최신 `origin/main`을 먼저 확인한다.

## 요청과 작업 방식

- 기존 Godot Game Library를 유지하면서 2D·2.5D 픽셀 게임을 제작하고 시연할 수 있는 스튜디오를 만든다. 처음에는 카드 덱빌딩, 스토리 어드벤처, 서바이버 액션, 디펜스 네 장르였다. 이후 액션 로그라이크 **월식의 검**을 추가했다. 개발자명과 다섯 작품명은 사용자가 확정했다.
- 한 판은 3~5분을 목표로 했다. 각 게임은 다른 세계관과 독립 씬을 사용한다. 카드 게임은 Slay the Spire의 장르 루프, 월식의 검은 Hades의 전투 장르를 참고했다. 게임 규칙의 세부 구성, 등장인물, 원화, 코드와 레벨은 이 프로젝트에서 설계했다.
- Persistent 모드 없이 진행했다. 우편열차로 라이브러리 진입과 복귀를 먼저 확인했다. 이후 다른 작품을 파일 범위별로 병렬 개발하고, 부모 에이전트가 통합·검증·푸시했다. 검증을 통과한 작업을 `main`에 나눠 올려 달라는 사용자 요청에 따라 네 작품을 먼저 배포했다.

## 에이전트와 파일 소유 범위

당시 GPT-6.3 Astra를 부모 오케스트레이터로, 독립 게임 구현에 GPT-6.2 Sol max를 배정했다. 아래 이름은 당시 실행에 사용한 이름이다. 새 채팅에서는 아래 파일과 커밋을 기준으로 재개할 수 있다.

| 에이전트 | 담당 | 작업과 검증 |
|---|---|---|
| `/root` | 스튜디오 구조, 마지막 우편열차, 카탈로그·라이브러리, 표지, 제작 문서, 최종 검증·배포 | 다섯 게임의 공통 실행 흐름과 PC·모바일 진입을 확인했다. 내보내기 캐시와 터치 중 씬 전환 문제를 수정했다. |
| `/root/forge` | 황혼의 대장간의 코드·기획·테스트 | 카드·방어 연계, 보상, 두 경로, 정예전, 승패, 재시작을 구현했다. 실제 마우스·키 입력으로 검증했다. 별도로 붉은장미해적단을 로컬 웹 검증용으로 준비했다. |
| `/root/firefly` | 반딧불 순찰대의 코드·기획·테스트 | 드래그 이동, 자동 공격, 공격 방식이 달라지는 성장, 정예의 두 패턴 및 승패를 구현했다. 입력 테스트와 Windows 렌더링을 확인했다. |
| `/root/snow` | 설원 신호소와 월식의 검의 코드·기획·테스트 | 신호소의 배치·사거리·빙결 연계·세 웨이브와 월식의 검의 이동·베기·회피·인장·보스전을 만들었다. 승패와 재시작, 월식의 검 멀티터치를 확인했다. |

각 자식 에이전트는 자신이 맡은 게임 폴더와 해당 기획·테스트 파일만 편집했다. 카탈로그 등록과 표지 생성, 커밋·푸시는 부모가 맡았다.

## 작품과 확인할 코드

| 작품 | 게임 ID | 조작과 핵심 흐름 | 기획 |
|---|---|---|---|
| 황혼의 대장간 | `forge` | 카드 클릭·터치 또는 1~5, Space로 턴 종료. 공격 예고를 보고 받아치기로 방어한 뒤 모루 강타를 강화한다. 전투 보상과 두 갈래 경로의 선택이 정예전으로 이어진다. | [기획과 검증](../docs/pixel-atelier/forge/README.md) |
| 마지막 우편열차 | `mail` | 시계·가방·우체통을 눌러 조사한다. 기억 속 나이순으로 도장을 찍어 편지를 열고, 기차에 오르거나 우편소를 여는 두 결말을 고른다. | [기획과 검증](../docs/pixel-atelier/mail/README.md) |
| 반딧불 순찰대 | `firefly` | WASD·방향키 또는 드래그. 이동하며 자동 공격하고 반딧불을 회수한다. 왕복 투척, 회전 공격, 돌진 등 성장 선택으로 전투가 달라진다. | [기획과 검증](../docs/pixel-atelier/firefly/README.md) |
| 설원 신호소 | `snow` | 설비를 고르고 발판을 눌러 배치한다. 사거리·비용과 경로를 읽고, 연사포·냉각기·곡사포로 세 웨이브를 막는다. | [기획과 검증](../docs/pixel-atelier/snow/README.md) |
| 월식의 검 | `belfry` | WASD·방향키, J 베기, K·Space 회피. 모바일은 왼쪽 드래그와 오른쪽 베기·회피 버튼. 방 사이에서 인장을 고르고 종지기를 상대한다. 중간 대열은 판마다 순서가 바뀐다. | [기획과 검증](../docs/pixel-atelier/belfry/README.md) |

- 각 진입 씬은 `games/pixel-atelier/<게임 ID>/Game.tscn`에 있다. 게임별 테스트는 `tests/pixel_<게임 ID>.gd`에 있다. 신규 게임은 회차 상태를 메모리에 두며 기존 게임의 저장을 사용하지 않는다.
- Godot **F5**는 [Library.tscn](../library/Library.tscn), 게임별 **F6**은 해당 `Game.tscn`을 실행한다. [catalog.json](../library/catalog.json)에 게임 ID, 제목, 개발자, 업데이트 날짜, 장르, 조작, 예상 시간, 실행 주소와 표지를 등록한다. [library.gd](../library/library.gd)가 표지·목록, 검색, 개발자 필터, 다음 게임, 실행을 처리한다.
- 화면은 1920×1080 가로 좌표계를 쓴다. 픽셀 레이어와 고해상도 글자를 분리한다. 공용 글꼴은 `shared/assets/Journal.ttf`다. 우편열차의 원화는 Python Pillow 도구로 만들었고, 다른 작품은 각 게임의 Godot 픽셀 렌더러와 자체 효과음을 사용했다. SMPL-X v1.1과 Rigify는 확장 경로로 조사했고 런타임에 모델을 넣지 않았다. [에셋과 라이선스](../asset-studio/README.md) · [애니메이션과 게임 디자인 지침](pixel-production.md)

## 실행, 검증, 배포

Godot 4.5.1로 프로젝트를 열고 임포트한다. 아래 명령은 `godot`이 PATH에 있는 환경에서 저장소 루트 기준이다. Windows에 PATH가 없으면 설치된 Godot 콘솔 실행 파일을 직접 사용한다.

```powershell
godot --headless --editor --path . --import
godot --headless --path . -s tests/chapter.gd
foreach ($game in 'forge', 'mail', 'firefly', 'snow', 'belfry') {
    godot --headless --path . -s "tests/pixel_$game.gd"
}
```

| 확인 범위 | 개발 당시 결과 |
|---|---|
| 신규 다섯 게임 | 다섯 개별 테스트 통과. 결과, 재시작, 라이브러리 복귀를 검증했다. 우편열차는 잘못된 도장 순서와 두 결말을 확인했다. |
| 플레이 시간 | 순찰대 자동 플레이 187.43초. 신호소는 전투 176.7초에 47기 격파와 빙결 연계 22회. 월식의 검 최종 자동 플레이 173.8초에 42기 격파와 인장 효과 26회. 사람의 첫 플레이 시간은 별도 측정이 필요하다. |
| 기존 게임 | `chapter`, `menu`, `prison`, `voyage`, `quill`, `fate_preview/test_book.gd` 통과. `test_book` 종료 때 ObjectDB 경고가 남았다. Windows 내보내기에서 운명 편집자와 감옥의 닷새의 진입과 복귀를 확인했다. |
| Windows·웹 | Windows 1280×720 렌더링과 신규 게임 진입·복귀를 확인했다. Edge의 844×390 터치 에뮬레이션에서 게임 입장, 베기·회피, 카드, 조사, 드래그, 설비 배치와 복귀를 확인했다. 모바일 실기기의 조작감과 가독성은 미확인이다. |
| 붉은장미해적단 | 별도 저장소 `jhnjslee/myFirstWebGame`의 `02724c2`으로 로컬 빌드를 만들어 첫 화면과 라이브러리 복귀를 확인했다. 로컬 검증 빌드에서만 배경음악을 무음으로 대체했다. |

- 웹 실행은 [GitHub Pages](https://jhnjslee.github.io/fateDecision/)를 사용한다. `deploy-web.yml`의 Web 프리셋은 단일 스레드다. Cloudflare용 경로는 `deploy/cloudflare/`에 있고, 아래 배포 성공 기록은 GitHub Pages 기준이다.
- Windows는 기존 `build/windows-x64/FateDecision.exe` 자동 업데이트 실행기를 사용한다. `deploy/windows/FateDecisionLauncher.cs`가 GitHub CLI로 성공한 최신 `main` 빌드의 아티팩트를 찾아 `versions/` 아래에 설치한 다음 실행한다. 아티팩트는 `build-windows.yml`에서 만든다.
- 로컬 `build/`의 캡처와 검증용 스크립트는 Git에 올라가지 않는다. 표지 재생성은 [asset-studio](../asset-studio/README.md)를 참고한다. 제작 중 스크립트가 빠진 상태로 내보낸 씬은 로컬 캐시에 남을 수 있다. 월식의 검의 Arena가 회색으로 보였던 현상은 씬을 다시 내보낸 뒤 실제 Windows 실행 파일에서 해소됐다.
- 인수인계 작성 당시 기존 게임과 공용 에셋의 `.import` 변경이 로컬에 보였다. 이 작업의 커밋에는 넣지 않았다. 다음 작업에서도 차이를 확인한 뒤 필요한 파일만 스테이징한다.

## Git 기록

| 커밋 | 내용 |
|---|---|
| [`c6ed763`](https://github.com/jhnjslee/fateDecision/commit/c6ed763) | 개발 시작점. 기존 로컬 웹게임 실행 방식 포함 |
| [`ee7ff9f`](https://github.com/jhnjslee/fateDecision/commit/ee7ff9f) | 초기 네 작품과 제작 구조를 `main`에 반영 |
| [`05f0581`](https://github.com/jhnjslee/fateDecision/commit/05f0581) | 월식의 검, 모바일 터치 전환, 다음 게임 버튼을 `main`에 반영. [웹 배포 성공](https://github.com/jhnjslee/fateDecision/actions/runs/52374183770) · [Windows 빌드 성공](https://github.com/jhnjslee/fateDecision/actions/runs/52374183719) |
| [`4240129`](https://github.com/jhnjslee/fateDecision/commit/4240129) | 픽셀 제작 지침과 검증 기록을 `main`에 반영 |

새 채팅에는 “`knowledge/codex-handoff.md`와 `AGENTS.md`를 읽고 현재 Git·배포 상태를 확인한 다음 이어서 작업해줘”라고 요청하면 된다. 현재 기능을 고치기 전에 해당 작품의 기획 문서와 테스트를 확인한다. 당시 작업 요약은 [studio-status.md](studio-status.md)에 있다.
