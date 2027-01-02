import { newCampaign, saveKey, type Campaign } from './campaign';
import { readSession, type PendingReward } from './session';

export const slotNumbers = [0, 1, 2] as const;
export type SlotNumber = typeof slotNumbers[number];
export const saveBookKey = 'crimson-rose-crew.grid-combat.saves.v1';
const legacyStoryKey = 'crimson-rose-crew.story.prison-entrance.v2';
const backupFormat = 'crimson-rose-crew-campaign';
export const backupSizeLimit = 256 * 1024;

export type CampaignSave = Campaign & { pendingReward?: PendingReward };
interface Slot {
  id: string;
  updatedAt: number | null;
  introSeen: boolean;
  progress: CampaignSave;
}
interface SaveBook { version: 1; active: SlotNumber | null; slots: (Slot | null)[] }
export interface SaveSession {
  progress: CampaignSave;
  introSeen: boolean;
  write(progress: CampaignSave, introSeen: boolean): void;
}
type StoragePort = Pick<Storage, 'getItem' | 'setItem'>;
const freshBook = (): SaveBook => ({ version: 1, active: null, slots: [null, null, null] });
const isRecord = (value: unknown): value is Record<string, unknown> =>
  !!value && typeof value === 'object' && !Array.isArray(value);
const isCampaign = (value: unknown): value is CampaignSave =>
  isRecord(value) && value.version === 1 && isRecord(value.formation) && isRecord(value.boards) && isRecord(value.copies);
const isSlot = (value: unknown): value is Slot =>
  isRecord(value) && typeof value.id === 'string' && typeof value.introSeen === 'boolean'
  && (value.updatedAt === null || typeof value.updatedAt === 'number' && Number.isFinite(value.updatedAt) && value.updatedAt >= 0)
  && isCampaign(value.progress);

function normalized(value: CampaignSave): CampaignSave {
  const { campaign, pending } = readSession(JSON.stringify(value));
  return { ...campaign, pendingReward: pending };
}

export function createCampaignSaves(storage?: StoragePort) {
  let memory = freshBook();
  const store = (book: SaveBook) => {
    if (storage) storage.setItem(saveBookKey, JSON.stringify(book));
    else memory = book;
  };

  function read(): SaveBook {
    if (!storage) return structuredClone(memory);
    const raw = storage.getItem(saveBookKey);
    if (raw !== null) {
      const value: unknown = JSON.parse(raw);
      if (!isRecord(value) || value.version !== 1 || !Array.isArray(value.slots)
        || value.slots.length !== slotNumbers.length || value.slots.some(slot => slot !== null && !isSlot(slot)))
        throw new Error('저장 기록을 읽을 수 없습니다.');
      const active = slotNumbers.find(index => index === value.active) ?? null;
      return { version: 1, active, slots: value.slots };
    }
    const book = freshBook();
    const legacy = storage.getItem(saveKey);
    const introSeen = storage.getItem(legacyStoryKey) === '1';
    if (legacy !== null || introSeen) {
      const value: unknown = legacy === null ? newCampaign() : JSON.parse(legacy);
      if (!isCampaign(value)) throw new Error('이전 저장 기록을 읽을 수 없습니다.');
      book.slots[0] = { id: 'legacy-v03', updatedAt: null, introSeen, progress: normalized(value) };
      book.active = 0;
      store(book);
    }
    return book;
  }

  function insert(index: SlotNumber, progress: CampaignSave, introSeen: boolean) {
    const book = read();
    if (book.slots[index]) throw new Error('이미 사용 중인 슬롯입니다.');
    book.slots[index] = { id: crypto.getRandomValues(new Uint32Array(4)).join('-'), updatedAt: Date.now(), introSeen, progress };
    book.active ??= index;
    store(book);
  }

  return {
    persistent: !!storage,
    list: read,
    recent(book: SaveBook): SlotNumber | undefined {
      if (book.active !== null && book.slots[book.active]) return book.active;
      return slotNumbers.filter(index => book.slots[index]).sort((a, b) =>
        (book.slots[b]?.updatedAt ?? 0) - (book.slots[a]?.updatedAt ?? 0))[0];
    },
    create(index: SlotNumber) { insert(index, newCampaign(), false); },
    open(index: SlotNumber): SaveSession {
      const book = read();
      const slot = book.slots[index];
      if (!slot) throw new Error('불러올 세이브가 없습니다.');
      book.active = index;
      store(book);
      return {
        progress: slot.progress, introSeen: slot.introSeen,
        write(progress, introSeen) {
          const fresh = read();
          if (fresh.slots[index]?.id !== slot.id) throw new Error('슬롯이 다른 기록으로 바뀌었습니다.');
          fresh.slots[index] = { id: slot.id, updatedAt: Date.now(), progress, introSeen };
          store(fresh);
        },
      };
    },
    remove(index: SlotNumber, id: string) {
      const book = read();
      if (book.slots[index]?.id !== id) throw new Error('슬롯이 다른 기록으로 바뀌었습니다.');
      book.slots[index] = null;
      if (book.active === index) book.active = null;
      store(book);
    },
    export(index: SlotNumber): string {
      const slot = read().slots[index];
      if (!slot) throw new Error('내보낼 세이브가 없습니다.');
      return JSON.stringify({ format: backupFormat, version: 1, introSeen: slot.introSeen, progress: slot.progress }, null, 2);
    },
    import(index: SlotNumber, raw: string) {
      const value: unknown = JSON.parse(raw);
      if (!isRecord(value) || value.format !== backupFormat || value.version !== 1
        || typeof value.introSeen !== 'boolean' || !isCampaign(value.progress))
        throw new Error('붉은장미해적단 세이브 파일을 선택하세요.');
      insert(index, normalized(value.progress), value.introSeen);
    },
  };
}
