import type { DungeonCue } from '../dungeon-sound';
import captain from '../assets/breakout/story/captain.json';

export const captainFrames = captain;
export type PrisonClip = keyof typeof captain.animations;
interface IntroBeat {
  id: 'cell' | 'corridor' | 'strike' | 'gear' | 'disguised';
  line: string;
  action: string;
  clip?: PrisonClip;
  lockMs?: number;
  sound?: DungeonCue;
}

const beats: readonly IntroBeat[] = [
  { id: 'cell', line: '간수가 등을 돌렸다. 지금이야.', action: '창살 밀기' },
  { id: 'corridor', line: '소리 내기 전에 제압해야 해.', action: '간수 제압', clip: 'walk_right', sound: 'undo' },
  { id: 'strike', line: '쓰러졌다. 제복과 칼을 챙기자.', action: '제복과 칼 챙기기', clip: 'attack_right' },
  { id: 'gear', line: '이 제복이면 안쪽까지 갈 수 있겠어.', action: '제복 갈아입기', lockMs: 220, sound: 'grab' },
  { id: 'disguised', line: '기다려. 문을 열러 간다.', action: '전투 준비', lockMs: 480, sound: 'equip' },
];

export const prisonIntro = {
  id: 'prison-entrance',
  location: '감옥섬 · 외곽 수용소',
  beats,
  next: 'prep',
} as const;
