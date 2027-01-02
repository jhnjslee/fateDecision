import './style.css';
import { initializeTypography } from './typography/runtime';
void initializeTypography();
if (import.meta.env.DEV) void import('./typography/studio').then(m => m.mountTypographyStudio());
import { mountLandscapeHint } from './landscape-hint';
import { mountDungeon } from './dungeon-ui';
import { mountExpeditionLobby, syncHubStationNotices } from './expedition-lobby';
import { createBackgroundMusic } from './game/bgm';
import { profileKey, readProfile, updateProfile, type Profile } from './game/profile';
import { enableSound } from './game/sound';
import { handleMenuKey, menuControls, menuEntry } from './menu-input';
import { mountGridCombat, type BreakoutLaunch } from './grid-combat';
import { createCampaignSaves, saveBookKey } from './game/grid-combat/saves';
import { mountCampaignMenu } from './grid-combat/save-menu';
import { mountShip } from './ship-ui';
import { mountPirateUi, syncPirateSlider } from './pirate-ui';
import { mountGameLanguage } from './typography/language';
mountPirateUi(document.querySelector<HTMLElement>('#pages')!);

// Only the same-origin deck frame can return to the live 3D deck.
const deckHost=new URLSearchParams(location.search).get('fromDeck')==='1'
  && window.frameElement?.id==='deck-voyage' ? window.frameElement : null;
const screens = [...document.querySelectorAll<HTMLElement>('[data-screen]')];
const shipCanvas = document.querySelector<HTMLCanvasElement>('#ship-deck')!;
const languageSetting = document.querySelector<HTMLSelectElement>('#setting-language')!;
const applyGameLanguage = mountGameLanguage(document.body);
const soundSetting = document.querySelector<HTMLInputElement>('#setting-sound')!;
const bgmSetting = document.querySelector<HTMLInputElement>('#setting-bgm-enabled')!;
const bgmVolumeSetting = document.querySelector<HTMLInputElement>('#setting-bgm-volume')!;
const bgmVolumeValue = document.querySelector<HTMLElement>('#bgm-volume-value')!;
const musicPlayer = document.querySelector<HTMLAudioElement>('#game-bgm')!;
const music = createBackgroundMusic(musicPlayer);
let bgmEnabled = false;
const titleSoundButton = document.querySelector<HTMLButtonElement>('#title-sound')!;
const effectsSetting = document.querySelector<HTMLInputElement>('#setting-effects')!;
let profile = readProfile();
let pendingSound: { value: boolean } | undefined;
let pendingBgmVolume: { value: number } | undefined;
let page = 'title';
const keys = new Set<string>();
const audio = {
  sound: () => pendingSound?.value ?? profile.settings.sound,
  volume: () => pendingBgmVolume?.value ?? profile.settings.bgmVolume,
  setSound,
  bgmEnabled: () => bgmEnabled,
  setBgmEnabled,
  previewVolume: previewBgmVolume,
  saveVolume: saveBgmVolume,
};
const breakout = mountGridCombat(document.querySelector<HTMLElement>('#breakout')!, {
  ...audio,
  sync: syncMusic,
  exit: () => showPage('title'),
  reduced: () => profile.settings.reducedEffects,
});
const titleScreen = document.querySelector<HTMLElement>('#title')!;
let saveStorage: Storage | undefined;
try {
  window.localStorage.getItem(saveBookKey);
  saveStorage = window.localStorage;
} catch {
  // A sandboxed frame can deny access to local storage.
}
const campaignMenu = mountCampaignMenu(titleScreen, createCampaignSaves(saveStorage),
  session => showPage('breakout', false, undefined, session));
titleScreen.querySelector<HTMLButtonElement>('.cr-back-deck')!.hidden = !deckHost;
const dungeon = mountDungeon(document.querySelector<HTMLElement>('#dungeon')!, {
  ...audio, sync: syncMusic, exit: () => showPage('expedition-hub'),
});
let expeditionLaunch: 'new' | 'resume' = 'resume';
const expeditionLobby = mountExpeditionLobby(document.querySelector<HTMLElement>('#expedition-hub')!, {
  ...audio,
  launch(mode) { expeditionLaunch = mode; showPage('dungeon'); },
});
const shipStations = document.querySelector<HTMLElement>('#ship-stations')!;
const ship = mountShip(shipCanvas, shipStations, document.querySelector<HTMLCanvasElement>('#ship-minimap')!, () => ({
  x: Number(keys.has('KeyD') || keys.has('ArrowRight')) - Number(keys.has('KeyA') || keys.has('ArrowLeft')),
  y: Number(keys.has('KeyS') || keys.has('ArrowDown')) - Number(keys.has('KeyW') || keys.has('ArrowUp')),
}), (destination) => showPage('expedition-hub', false, destination));

function showPage(next: string, returning = false, destination: Parameters<typeof expeditionLobby.open>[0] = 'dungeon', launch?: BreakoutLaunch) {
  if (next === 'breakout' && !launch) return;
  if (deckHost && next === 'home') {
    deckHost.dispatchEvent(new Event('voyage:back'));
    return;
  }
  const screen = screens.find((entry) => entry.dataset.screen === next);
  if (!screen) return;
  const previous = page;
  if (previous === 'breakout' && next !== 'breakout') breakout.hide();
  if (previous === 'home' && next !== 'home') ship.hide();
  if (previous === 'dungeon' && next !== 'dungeon') dungeon.hide();
  if (previous === 'expedition-hub' && next !== 'expedition-hub') expeditionLobby.hide();
  const keyboard = document.activeElement?.matches(':focus-visible');
  clearInput();
  page = next;
  document.body.dataset.page = next;
  for (const entry of screens) entry.hidden = entry !== screen;
  if (next === 'breakout' && launch) breakout.show(launch);
  if (next === 'title') campaignMenu.refresh();
  if (next === 'dungeon') dungeon.show(expeditionLaunch);
  if (next === 'expedition-hub') expeditionLobby.open(destination);
  if (previous === 'title' && profile.settings.sound) enableSound();
  refreshProfile();
  window.scrollTo(0, 0);
  if (next === 'breakout') return;
  if (next === 'home') {
    ship.show();
    syncHubStationNotices(shipStations);
    shipCanvas.focus({ preventScroll: true });
    return;
  }
  const returnTarget = returning ? menuControls(screen).find((control) => control.dataset.page === previous) : undefined;
  (returnTarget ?? menuEntry(screen) ?? screen.querySelector('h1'))?.focus({ preventScroll: !keyboard });
}

function readCurrentProfile() {
  const saved = readProfile();
  if (!pendingSound && !pendingBgmVolume) return saved;
  return {
    ...saved,
    settings: {
      ...saved.settings,
      sound: pendingSound?.value ?? saved.settings.sound,
      bgmVolume: pendingBgmVolume?.value ?? saved.settings.bgmVolume,
    },
  };
}

function renderBgmVolume(volume: number) {
  bgmVolumeSetting.value = String(volume);
  syncPirateSlider(bgmVolumeSetting);
  bgmVolumeValue.textContent = `${volume}%`;
  bgmVolumeSetting.setAttribute('aria-valuetext', `${volume}%`);
  music.setVolume(volume);
}

function refreshProfile() {
  profile = readCurrentProfile();
  languageSetting.value = profile.settings.language;
  applyGameLanguage(profile.settings.language);
  soundSetting.checked = profile.settings.sound;
  effectsSetting.checked = profile.settings.reducedEffects;
  renderBgmVolume(profile.settings.bgmVolume);
  syncMusic();
}

function syncMusic() {
  const audible = bgmEnabled && !document.hidden;
  if (page === 'dungeon' || page === 'breakout') {
    const cue = page === 'breakout' ? breakout.music() : dungeon.music();
    return music.update(cue.track, audible && !cue.paused);
  }
  music.update(page === 'home' || page === 'expedition-hub' ? 'deck' : 'menu', audible);
}

function changeSetting<K extends keyof Profile['settings']>(key: K, value: Profile['settings'][K]) {
  void updateProfile((current) => ({ ...current, settings: { ...current.settings, [key]: value } })).then(refreshProfile);
}

document.addEventListener('click', event => {
  const button = (event.target as HTMLElement).closest<HTMLButtonElement>('button[data-page]');
  if (button?.dataset.page && !button.disabled) showPage(button.dataset.page, button.hasAttribute('data-menu-back'), undefined, button.hasAttribute('data-developer') ? 'developer' : undefined);
});

function setSound(sound: boolean) {
  if (sound !== profile.settings.sound) {
    const pending = { value: sound };
    pendingSound = pending;
    profile = readCurrentProfile();
    const settle = () => {
      if (pendingSound !== pending) return;
      pendingSound = undefined;
      refreshProfile();
    };
    void updateProfile((current) => ({ ...current, settings: { ...current.settings, sound } })).then(settle, settle);
  }
  if (sound) enableSound();
}

function setBgmEnabled(enabled: boolean) {
  bgmEnabled = enabled;
  bgmSetting.checked = enabled;
  titleSoundButton.textContent = enabled ? '음악 끄기' : '음악 재생';
  titleSoundButton.setAttribute('aria-pressed', String(enabled));
  if (enabled) music.connect(enableSound());
  syncMusic();
}

titleSoundButton.addEventListener('click', () => setBgmEnabled(!bgmEnabled));
bgmSetting.addEventListener('change', () => setBgmEnabled(bgmSetting.checked));
soundSetting.addEventListener('change', () => {
  setSound(soundSetting.checked);
});
function previewBgmVolume(value: number) {
  pendingBgmVolume = { value };
  renderBgmVolume(pendingBgmVolume.value);
}

function saveBgmVolume() {
  const pending = pendingBgmVolume;
  if (!pending) return;
  const settle = () => {
    if (pendingBgmVolume !== pending) return;
    pendingBgmVolume = undefined;
    refreshProfile();
  };
  void updateProfile((current) => ({
    ...current,
    settings: { ...current.settings, bgmVolume: pending.value },
  })).then(settle, settle);
}

bgmVolumeSetting.addEventListener('input', () => previewBgmVolume(bgmVolumeSetting.valueAsNumber));
bgmVolumeSetting.addEventListener('change', saveBgmVolume);
document.addEventListener('pointerdown', () => music.retry(), { capture: true });
document.addEventListener('keydown', () => music.retry(), { capture: true });
languageSetting.addEventListener('change', () => changeSetting('language', languageSetting.value === 'en' ? 'en' : 'ko'));
effectsSetting.addEventListener('change', () => changeSetting('reducedEffects', effectsSetting.checked));
window.addEventListener('storage', (event) => {
  if (event.key === profileKey || event.key === null) refreshProfile();
});

const movement = new Set(['KeyW', 'KeyA', 'KeyS', 'KeyD', 'ArrowUp', 'ArrowLeft', 'ArrowDown', 'ArrowRight']);

window.addEventListener('keydown', (event) => {
  if (event.defaultPrevented || event.isComposing || event.altKey || event.ctrlKey || event.metaKey) return;
  if (page === 'breakout') { breakout.handleKey(event); return; }
  if (page === 'title') {
    if (campaignMenu.key(event)) return;
    if (deckHost && event.key === 'Escape' && !event.repeat) {
      event.preventDefault();
      showPage('home');
    } else if (event.key !== ' ' || document.activeElement instanceof HTMLButtonElement) {
      handleMenuKey(event, titleScreen);
    }
    return;
  }
  if (page === 'home') {
    if (event.code === 'Escape' && !event.repeat) {
      event.preventDefault();
      showPage('title');
    } else if (document.activeElement instanceof HTMLButtonElement && event.code !== 'KeyE') {
      handleMenuKey(event, shipCanvas.closest<HTMLElement>('[data-screen]')!);
    } else if (movement.has(event.code)) {
      event.preventDefault();
      keys.add(event.code);
    } else if (event.code === 'Space' || event.code === 'KeyE') {
      event.preventDefault();
      if (!event.repeat) ship.interact();
    }
    return;
  }
  const screen = screens.find((entry) => entry.dataset.screen === page);
  if (!screen) return;
  if (page === 'dungeon' && dungeon.handleKey(event)) return;
  if (page === 'expedition-hub' && expeditionLobby.key(event)) return;
  if (event.code === 'Escape' && !event.repeat) {
    const back = screen.querySelector<HTMLButtonElement>('[data-menu-back]');
    if (back) {
      event.preventDefault();
      back.click();
    }
  } else handleMenuKey(event, screen);
});

window.addEventListener('keyup', (event) => keys.delete(event.code));
window.addEventListener('blur', clearInput);
document.addEventListener('visibilitychange', syncMusic);

function clearInput() {
  keys.clear();
  ship.resetInput();
}

refreshProfile();
if (deckHost) {
  deckHost.dispatchEvent(new Event('voyage:ready'));
} else {
  if (new URLSearchParams(location.search).get('lobby') === '2d') showPage('home');
  mountLandscapeHint();
}
