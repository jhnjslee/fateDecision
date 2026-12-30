export const prisonIntro = {
  id: 'prison-entrance',
  location: '감옥섬 · 외곽 수용소',
  actors: {
    captain: { name: '이정훈', sprite: 'captain' },
    sailor: { name: '선원', sprite: 'wanderer' },
    guard: { name: '경비병', sprite: 'guard' },
  },
  present: ['captain', 'sailor'],
  beats: [
    { speaker: 'captain', line: '저 안에 우리 동료가 있다.' },
    { speaker: 'captain', line: '오늘 밤, 반드시 데리고 나간다.' },
    { speaker: 'sailor', line: '정문으로 들어가는 건가요?' },
    { speaker: 'captain', line: '들키기 전까지는 조용히.' },
    { speaker: 'guard', line: '거기, 누구냐!', enter: 'guard' },
    { speaker: 'captain', line: '계획이 조금 빨라졌군.' },
  ],
  next: 'prep',
} as const;
