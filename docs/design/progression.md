# 상태와 저장

**실험** · scripts/day_flow.gd가 user://editor_v1.cfg에 ConfigFile로 기록한다.

| 범위 | 값 | 수명 |
|---|---|---|
| 미리보기 | 선택한 카드 인덱스와 대상 칸, 판정 복사본 | 취소·화면 종료 시 폐기 |
| 하루 | route, slots, ink, hand, lines | 다음 날 다시 공개 |
| 모험 | day, phase, hp, key, secret, tunnel, ally, stolen, weapon, ship, failure, deck, discard, history | 새 초안에서 초기화 |
| 편집자 | records의 출항 방식과 실패 원인 | 새 초안에도 유지 |

2026-12-23 · 세 일지의 진행은 runs에 따로 담고 records, badges, unlocked를 공유한다. 이전 run은 1번으로 읽는다. PC는 새 이름의 저장이 없으면 FateDecision 폴더도 확인한다. 이전 일지에는 해적 검사와 드루이드 만남을 기본으로 쓴다. 공개·편집·확정·만남 직후 임시 파일 저장 후 교체한다. 실패 또는 결말 선택 후 해당 일지만 비운다. 마지막 선택 이전에는 이어할 수 있다.

hero, guest, bread, friend, third, roll, lantern, encounters는 모험 단위다. 남은 시간은 메뉴나 일지를 열 때 기록한다. 선택 후 재개해도 재추첨하지 않는다. 설정은 preferences.cfg에 저장한다.

**후속** · 조합 도감과 영구 해금, 저장 손상 복구, 스키마 이전을 설계한다. 표시 문구로 저장 중인 장비와 기록은 다국어 적용 전에 안정적인 ID로 옮긴다.
