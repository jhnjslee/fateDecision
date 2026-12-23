# 상태와 저장

**실험** · scripts/day_flow.gd가 user://editor_v1.cfg에 ConfigFile로 기록한다.

| 범위 | 값 | 수명 |
|---|---|---|
| 미리보기 | 선택한 카드 인덱스와 대상 칸, 판정 복사본 | 취소·화면 종료 시 폐기 |
| 하루 | route, slots, ink, hand, lines | 다음 날 다시 공개 |
| 모험 | day, phase, hp, key, secret, tunnel, ally, stolen, weapon, ship, failure, deck, discard, history | 새 초안에서 초기화 |
| 편집자 | records의 출항 방식과 실패 원인 | 새 초안에도 유지 |

이전 저장에서 secret, tunnel, ally는 거짓으로 간주한다. 공개·적용·하루 확정 직후 저장한다. 이어하기는 저장한 단계와 더미를 복원한다. 완료 또는 실패하면 진행 슬롯을 비운다. 진행 중 새 초안을 시작하면 덮어쓰기 동의를 받는다.

**후속** · 조합 도감과 영구 해금, 저장 손상 복구, 스키마 이전을 설계한다. 표시 문구로 저장 중인 장비와 기록은 다국어 적용 전에 안정적인 ID로 옮긴다.
