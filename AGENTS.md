# FateDecision Codex 협업 지침

FateDecision은 Godot 4.5.1과 GDScript로 여러 개발자의 게임을 함께 실행하는 에뮬레이터식 라이브러리다. [원본 GDD v0.3](docs/FATE_EDITOR_GDD.md)은 보존한다.

## 개발자별 게임과 공용 라이브러리

- F5와 웹·Windows 기본 시작 씬은 항상 `res://library/Library.tscn`이다. 개발 중에는 담당 게임 씬을 F6으로 실행한다. 개별 게임의 메인 메뉴에는 ‘라이브러리로’ 버튼을 두고 `get_tree().change_scene_to_file("res://library/Library.tscn")`로 복귀한다.
- 작업 전에 요청의 개발자와 게임을 확인한다. 모호하면 어느 게임인지 묻는다. 각 게임의 기획과 밸런스, UI, 해금 및 저장 상태는 독립적으로 관리한다. 한 게임의 요구를 다른 게임에 일괄 적용하지 않는다.
- Tomas의 운명 편집자는 `fate_preview/Preview.tscn`, `fate_preview/`, [주제별 기획](docs/design/README.md), `user://fate_book_v2.cfg`를 쓴다.
- 이정훈의 감옥의 닷새는 `Main.tscn`, `main.gd`, `scripts/prison.gd`, `scripts/quill.gd`, [단독 기획](docs/lee-junghoon/prison.md), `user://editor_v1.cfg`를 쓴다. 두 게임이 함께 쓰는 스크립트와 삽화는 수정 전 참조처를 확인한다.
- 새 게임은 `games/<개발자ID>/<게임ID>/` 아래 씬·코드·에셋을 두고 기획은 `docs/<개발자ID>/<게임ID>/`, 저장과 설정은 `user://<개발자ID>/<게임ID>/`에 둔다. 저장 디렉터리는 첫 저장 전에 생성한다.
- [게임 목록](library/catalog.json)에 title, developer, description, scene, cover를 등록한다. 경로는 res://로 시작한다. 선택 항목 crop은 표지 원본에서 왼쪽, 위쪽, 폭, 높이를 0~1 비율로 지정한다. 개발자 필터는 목록에서 자동 생성된다.
- 등록 후 F5에서 표지·목록, 검색과 개발자 필터, 실행 → 복귀 → 다른 게임 실행, 기존 저장 불러오기를 확인한다. 공용 변경은 양쪽에서 검증한다.

## 작업 시작

1. 작업을 시작할 때마다 `git status --short --branch`와 `git fetch origin main`으로 로컬 변경과 원격 최신 상태를 확인한다.
2. 작업 트리가 깨끗하고 로컬 `main`이 원격과 같거나 뒤처져 있으면 `git switch main` 후 `git merge --ff-only origin/main`으로 최신 소스를 적용한다. 기존 작업이나 브랜치 분기가 있으면 내용을 확인한 뒤 변경을 보존하면서 최신 `origin/main`을 기준으로 작업한다. 기존 작업과 충돌하면 의도를 확인한 뒤 진행한다.
3. 위에 연결된 담당 게임 문서에서 해당 작업의 기준 문서를 읽고, 승인된 요구사항과 현재 구현을 함께 확인한다. 기획의 `초안`과 `미정` 항목은 결정이 필요한 사항으로 다룬다.

## Codex와 한 기능씩 작업하기

1. 요청에서 플레이어가 바꾸는 것, 그 결과, 예외를 추출한다. 해당 문서에서 확정 규칙과 현재 실험, 후속 후보를 확인한다. 새 제안은 실험으로 기록하고 기존 확정 규칙과 충돌하면 결정할 쟁점을 설명한다.
2. 구현 전에 한 회차의 입력과 기대 결과를 정한다. 기획 변경은 해당 게임의 기획과 플레이 검증 문서에 함께 반영한다. 원본의 확장안을 한꺼번에 구현하지 않는다.
3. 아래 표에서 담당 파일을 찾는다. 새 사건은 안정적인 ID를 쓰고 날짜, 경로, 선행 조건, 효과와 수명, 중복 보상, 실패 원인을 명시한다. 신청한 범위의 작은 단위로 구현해 직접 실행한다.
4. 결과에는 변경한 규칙과 가정, 플레이 방법, 테스트 결과, 남은 검토 항목을 적는다. Git의 Markdown이 원본이다. Notion의 기존 매핑은 AGENTS.md, 기획 목록, 게임 구조 세 문서다.

| 요청 | 기준 문서 | 구현 위치 |
|---|---|---|
| 새 사건·탈출·출항 | [1장 경로](docs/design/branching.md), [사건과 장비](docs/design/events.md) | scripts/day_flow.gd의 EVENTS, PAIRS, open_day, resolve |
| 비용·조합·손패 | [카드](docs/design/cards.md), [하루](docs/design/game-design.md) | COST, preview, apply, commit_day |
| 저장·반복 플레이 | [저장](docs/design/progression.md), [서사](docs/design/scenario.md) | save_run, restore, start |
| 화면과 연출 | [화면](docs/design/ui-ux.md) | Main.tscn, main.gd, assets/의 감옥·일지·카드·해안 삽화 |

**요청 예시** · “1일에 의문의 죄수와 지하의 소리를 결합하면 통로를 열어줘. 교환만 했을 때에는 열리지 않아야 해. 2일 하수도 경로와 저장 복원까지 테스트하고 관련 문서를 갱신해줘.”

## 문서 작성 팁

- 기획 문서를 추가하거나 수정할 때 기존 문서의 양식을 따른다. 제목 단계, 표의 열 순서, 목록 형식, 상태 표기(확정·실험·후속·미정)를 확인하고 같은 형식으로 내용을 작성한다.
- 이미 항목을 다루는 섹션이나 표가 있으면 해당 위치에 추가하거나 수정한다. 새 문서가 필요하면 같은 주제의 문서를 참고해 구성하고 기획 문서 목록에 링크를 추가한다.

## 구현 및 검증

- 탭 들여쓰기, 변수와 함수는 `snake_case`, 클래스는 `PascalCase`, 상수는 `UPPER_SNAKE_CASE`를 따른다. 새 함수의 인자와 반환값에 타입을 지정한다.
- UI는 시그널로 의도를 전달한다. 판정은 복제 상태에서 미리보기와 확정에 동일하게 사용한다. 잉크는 카드 적용에만 쓰고, 피해와 물품은 하루 확정에서 한 번만 반영한다. 새 초안에서 편집자 기록을 유지한다.
- 테스트가 실제 진행 파일을 덮어쓰지 않도록 별도 save_path를 지정한다. 저장 필드를 바꾸면 이전 저장 호환과 기본값을 확인한다.
- 프로젝트 루트에서 `godot --headless --editor --path . --import`와 `godot --headless --path . -s tests/chapter.gd`를 실행하고 CHAPTER PASS와 오류 로그를 확인한다. 메인 씬에서 변경 경로와 취소·재시도도 확인한다.
- PC 16:9 및 웹에서 긴 한글 문구와 입력을 확인한다. 텍스트가 main.gd와 scripts/*.gd 밖으로 이동하면 GitHub Pages와 Cloudflare의 글꼴 수집 경로를 모두 갱신한다.

## 커밋과 main 푸시

1. `git status`와 `git diff`로 변경 범위를 확인한다. 이번 작업의 코드와 관련 문서를 함께 스테이징한 뒤 `git diff --cached --check`를 실행하고, 요지가 드러나는 메시지로 커밋한다. 다른 작업의 변경, 토큰, `.godot/`과 `build/` 생성물은 포함하지 않는다.
2. 푸시 직전에 `git fetch origin main`으로 최신 상태를 다시 확인한다. 원격이 앞서면 이번 작업의 로컬 커밋을 최신 `origin/main` 위에 재적용하고 변경 경로를 다시 검증한다. 다른 작업이 진행 중인 경우 별도 작업 트리를 사용한다. 충돌은 양쪽 의도를 보존해 해결하고, 판단에 필요한 정보가 없으면 협업자에게 확인한다.
3. `main`에서 작업했으면 `git push origin main`으로 올린다. 다른 브랜치에서 커밋했다면 최신 `origin/main`을 포함한 해당 작업 커밋을 `git push origin HEAD:main`으로 올린다. 원격의 새 커밋 때문에 푸시가 거절되면 다시 동기화한다. 브랜치 보호로 직접 푸시가 막히면 PR을 사용한다. 강제 푸시는 금지한다.
4. 작업을 마칠 때 커밋 해시, 변경한 기획 문서, 검증 결과, 푸시 상태를 공유한다. 실행 환경이나 권한 때문에 확인하지 못한 항목도 함께 기록한다.
