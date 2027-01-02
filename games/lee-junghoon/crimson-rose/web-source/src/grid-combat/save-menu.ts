import { stages } from '../game/grid-combat/catalog';
import { readSession } from '../game/grid-combat/session';
import { backupSizeLimit, saveBookKey, slotNumbers, type createCampaignSaves, type SaveSession, type SlotNumber } from '../game/grid-combat/saves';
import { handleMenuKey } from '../menu-input';
import './save-menu.css';

type Saves = ReturnType<typeof createCampaignSaves>;
type Slot = NonNullable<ReturnType<Saves['list']>['slots'][number]>;
const slotName = (index: SlotNumber) => `슬롯 ${index + 1}`;
const errorText = (error: unknown) => error instanceof Error && !(error instanceof SyntaxError)
  && !(error instanceof DOMException) ? error.message : '저장 기록을 처리할 수 없습니다.';

function describe(slot: Slot) {
  const { campaign, pending } = readSession(JSON.stringify(slot.progress));
  if (pending) return stages[pending.stage].name + ' · 전투 결과';
  if (campaign.cleared >= stages.length) return '감옥 탈출 완료';
  if (!slot.introSeen && campaign.cleared === 0) return '감옥 입구 · 도입';
  return stages[campaign.cleared].name;
}

export function mountCampaignMenu(title: HTMLElement, saves: Saves, launch: (session: SaveSession) => void) {
  const menu = title.querySelector<HTMLElement>('.cr-title-menu')!;
  const resume = menu.querySelector<HTMLButtonElement>('[data-save-menu=continue]')!;
  const start = menu.querySelector<HTMLButtonElement>('[data-save-menu=new]')!;
  const caption = menu.querySelector<HTMLElement>('.cr-title-continue')!;
  const status = menu.querySelector<HTMLElement>('.cr-title-status')!;
  const dialog = title.querySelector<HTMLDialogElement>('.cr-save-dialog')!;
  const heading = dialog.querySelector('h2')!;
  const content = dialog.querySelector<HTMLElement>('.cr-save-list')!;
  const notice = dialog.querySelector<HTMLElement>('.cr-save-notice')!;
  const fileInput = dialog.querySelector<HTMLInputElement>('input[type=file]')!;
  let mode: 'new' | 'manage' = 'new';
  let confirmation: { index: SlotNumber; id: string } | undefined;
  let importing: SlotNumber | undefined;

  function refresh() {
    try {
      const book = saves.list();
      const index = saves.recent(book);
      const slot = index === undefined ? undefined : book.slots[index];
      resume.disabled = !slot;
      caption.textContent = slot ? describe(slot) : '';
      status.textContent = saves.persistent ? '' : '이 탭에서만 진행할 수 있습니다.';
      start.dataset.pirateButton = slot ? '' : 'primary';
      resume.dataset.pirateButton = slot ? 'primary' : '';
    } catch (error) {
      resume.disabled = true;
      caption.textContent = '';
      status.textContent = errorText(error);
    }
  }

  function render(message = '') {
    heading.textContent = mode === 'new' ? '새 게임' : '세이브 관리';
    notice.textContent = message;
    try {
      const book = saves.list();
      const recent = saves.recent(book);
      content.innerHTML = slotNumbers.map(index => {
        const slot = book.slots[index];
        const time = slot?.updatedAt ? new Intl.DateTimeFormat('ko-KR', { dateStyle: 'short', timeStyle: 'short' }).format(slot.updatedAt) : '';
        const action = (name: string, text: string, primary = false) => `<button type="button" class="pirate-button"
          data-slot="${index}" data-slot-action="${name}" ${primary ? 'data-pirate-button="primary"' : ''}
          aria-label="${slotName(index)} ${text}">${text}</button>`;
        const controls = mode === 'new' ? slot ? '' : action('start', '시작', true)
          : slot ? action('load', '이어하기', true) + action('export', '내보내기') + action('remove', '삭제')
            : action('import', '파일 가져오기');
        return `<article class="cr-save-row" data-menu-row><div><h3>${slotName(index)}</h3>
          <p>${slot ? describe(slot) : '빈 슬롯'}</p>${slot && (time || index === recent)
            ? `<small>${[index === recent ? '최근 플레이' : '', time].filter(Boolean).join(' · ')}</small>` : ''}</div>
          <div class="cr-save-actions">${controls}</div></article>`;
      }).join('');
      if (mode === 'new' && book.slots.every(Boolean)) {
        notice.textContent = '빈 슬롯이 없습니다.';
        content.insertAdjacentHTML('beforeend',
          '<button type="button" class="pirate-button cr-save-manage" data-slot-action="manage">세이브 관리</button>');
      }
    } catch (error) {
      content.replaceChildren();
      notice.textContent = errorText(error);
    }
  }

  function open(next: typeof mode) {
    mode = next;
    confirmation = undefined;
    render();
    if (!dialog.open) dialog.showModal();
    (content.querySelector<HTMLButtonElement>('button') ?? dialog.querySelector('button'))?.focus();
  }

  function play(index: SlotNumber) {
    const session = saves.open(index);
    if (dialog.open) dialog.close();
    launch(session);
  }

  function download(index: SlotNumber) {
    const url = URL.createObjectURL(new Blob([saves.export(index)], { type: 'application/json' }));
    const link = document.createElement('a');
    link.href = url;
    link.download = `crimson-rose-slot-${index + 1}.json`;
    document.body.append(link);
    link.click();
    link.remove();
    window.setTimeout(() => URL.revokeObjectURL(url), 1500);
  }

  function confirmRemoval(index: SlotNumber) {
    const slot = saves.list().slots[index];
    if (!slot) return;
    confirmation = { index, id: slot.id };
    heading.textContent = '세이브 삭제';
    notice.textContent = '';
    content.innerHTML = `<div class="cr-save-confirm"><p>${slotName(index)} 기록을 삭제할까요?</p>
      <div class="cr-save-actions"><button type="button" class="pirate-button" data-slot-action="cancel">취소</button>
      <button type="button" class="pirate-button" data-pirate-button="primary" data-slot-action="confirm">삭제</button></div></div>`;
    content.querySelector('button')?.focus();
  }

  menu.addEventListener('click', event => {
    const button = (event.target as Element).closest<HTMLButtonElement>('[data-save-menu]');
    if (!button) return;
    const action = button.dataset.saveMenu;
    if (action === 'new' || action === 'manage') { open(action); return; }
    if (action !== 'continue') return;
    try {
      const index = saves.recent(saves.list());
      if (index !== undefined) play(index);
      else refresh();
    } catch (error) { status.textContent = errorText(error); }
  });

  dialog.addEventListener('click', event => {
    const button = (event.target as Element).closest<HTMLButtonElement>('[data-slot-action]');
    if (!button) return;
    try {
      const action = button.dataset.slotAction;
      if (action === 'close') { dialog.close(); return; }
      if (action === 'cancel' || action === 'manage') { open('manage'); return; }
      if (action === 'confirm' && confirmation) {
        saves.remove(confirmation.index, confirmation.id);
        confirmation = undefined;
        refresh(); render('삭제했습니다.');
        (content.querySelector<HTMLButtonElement>('button') ?? dialog.querySelector('button'))?.focus();
        return;
      }
      const index = slotNumbers.find(item => String(item) === button.dataset.slot);
      if (index === undefined) return;
      if (action === 'start') { saves.create(index); play(index); }
      else if (action === 'load') play(index);
      else if (action === 'remove') confirmRemoval(index);
      else if (action === 'export') download(index);
      else if (action === 'import') {
        importing = index;
        fileInput.value = '';
        fileInput.click();
      }
    } catch (error) { notice.textContent = errorText(error); refresh(); }
  });

  fileInput.addEventListener('change', async () => {
    const index = importing, file = fileInput.files?.[0];
    if (!file || index === undefined) return;
    try {
      if (file.size > backupSizeLimit) throw new Error('세이브 파일이 너무 큽니다.');
      const raw = await file.text();
      if (!dialog.open || importing !== index) return;
      saves.import(index, raw);
      importing = undefined;
      refresh(); render('파일을 가져왔습니다.');
      content.querySelector<HTMLButtonElement>(`[data-slot="${index}"][data-slot-action=load]`)?.focus();
    } catch (error) { notice.textContent = errorText(error); }
  });
  dialog.addEventListener('cancel', event => {
    if (!confirmation) return;
    event.preventDefault();
    open('manage');
  });
  dialog.addEventListener('close', () => { confirmation = undefined; importing = undefined; refresh(); });
  window.addEventListener('storage', event => {
    if (event.key !== saveBookKey && event.key !== null) return;
    refresh();
    if (dialog.open && !confirmation) render();
  });
  refresh();
  return {
    refresh,
    key(event: KeyboardEvent) {
      if (!dialog.open) return false;
      if (event.key !== 'Escape') handleMenuKey(event, dialog);
      return true;
    },
  };
}
