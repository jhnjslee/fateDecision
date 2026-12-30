import type { BreakoutEvent, BreakoutSnapshot, CardId } from '../game/breakout';
import { CREW } from '../game/breakout';
import type { DungeonCue } from '../dungeon-sound';
import { cardChain, clock } from './view';

const sound: Record<CardId, DungeonCue> = {
  slash: 'saberWind', hook: 'forge', shot: 'pistol', powder: 'blast', lightning: 'lightning',
  mist: 'wind', water: 'water', remedy: 'heal', ward: 'shield', poison: 'shadow', cannon: 'cannon',
  grapeshot: 'fire', anchor: 'earth',
};

export function createBattleHud(root: HTMLElement, state: BreakoutSnapshot, cue: (name: DungeonCue) => void) {
  const get = (selector: string) => root.querySelector<HTMLElement>(selector)!;
  const hp = get('#rb-health'), bar = get('#rb-hp'), shield = get('#rb-shield');
  const kills = get('#rb-kills'), timer = get('#rb-time');
  const gauge = get('.rb-boss'), life = get('#rb-boss-life'), health = get('#rb-boss-hp');
  const danger = get('.rb-danger'), title = get('#rb-danger-title'), info = get('#rb-danger-sub'), chainHp = get('#rb-chain-hp');
  const announce = get('#rb-sequence');
  const rows = state.rows.map((_, i) => ({
    track: get(`[data-track="${i}"]`), label: get(`[data-chain="${i}"]`), charge: get(`[data-charge="${i}"]`),
    cells: state.board[i].slots.map((_, c) => get(`[data-pulse="${i}-${c}"]`)),
    cards: [] as CardId[], total: 0, started: 0, ended: 0, move: '', bonus: 0, first: 0,
  }));
  let visibleUntil = 0, owner = -1, lockedUntil = 0, dangerKey = '';
  function notice(markup: string, at: number, duration: number, row: number, tone: string) {
    owner = row;
    announce.innerHTML = markup;
    announce.dataset.tone = tone;
    announce.hidden = false;
    visibleUntil = at + duration;
  }

  function renderEvent(event: BreakoutEvent) {
    const at = event.time;
    switch (event.type) {
      case 'cast': {
        const row = rows[event.row];
        if (event.chain === 1) {
          row.cards = []; row.total = row.bonus = 0; row.move = '';
          row.first = at;
        }
        row.cells.forEach((cell, n) => {
          cell.classList.toggle('rb-casting', n === event.column);
          cell.classList.toggle('rb-played', event.chain > 1 && n < event.column);
        });
        row.track.classList.add('rb-firing');
        row.ended = 0;
        row.cards.push(event.cardId);
        row.started = at;
        if (event.synergy) row.move = event.synergy.name;
        if (event.chain === 3) cue('ready');
        // Give each sequence time to finish. The other rows still light up independently.
        if (at >= lockedUntil && (owner === event.row || at >= visibleUntil)) {
          notice(`<b>${CREW[state.crew[event.row]].name}</b> ${cardChain(row.cards)}`, at, .64, event.row, 'cast');
        }
        break;
      }
      case 'impact': {
        const row = rows[event.row];
        row.total += event.damage;
        row.bonus += event.healed + event.shield;
        row.ended = at;
        const lines = [`${event.chain}연쇄`, row.move, row.total ? `피해 ${row.total}` : '', row.bonus ? `지원 +${row.bonus}` : ''];
        row.label.textContent = lines.filter(Boolean).join(' · ');
        if (at >= lockedUntil && (owner === event.row || at >= visibleUntil)) {
          const finisher = event.chain === 3;
          const effect = [row.move, event.resonance ? '공명' : '', finisher ? '마무리' : ''].filter(Boolean).join(' · ');
          notice(`${cardChain(row.cards)}<b>${effect}</b><strong>${row.total ? row.total + ' 피해' : '+' + row.bonus}</strong>`,
            at, finisher ? .96 : .59, event.row, finisher ? 'finish' : 'impact');
        }
        cue(sound[event.cardId]);
        break;
      }
      case 'basic': cue(event.style === 'strike' ? 'blade' : 'hit'); break;
      case 'harm': cue(event.hpLost ? 'loss' : 'absorb'); break;
      case 'reinforcements': {
        if (event.arrival !== 'patrol') {
          cue('wave');
          if (event.arrival === 'reinforcement' && at >= visibleUntil) notice('<b>마지막 증원</b>', at, 1, -1, 'wave');
        }
        break;
      }
      case 'telegraph': cue('heavy'); break;
      case 'break':
        cue('fuse'); cue('heavy');
        lockedUntil = at + .83;
        notice('<b>사슬 파괴</b><strong>방어 붕괴</strong>', at, .83, -1, 'break');
        break;
    }
  }

  function refresh(s: BreakoutSnapshot, events: BreakoutEvent[]) {
    for (const event of events) renderEvent(event);
    const time = s.time;
    const put = (node: HTMLElement, text: string) => { if (node.textContent !== text) node.textContent = text; };
    put(hp, `${s.team.hp} / ${s.team.maxHp}`);
    put(shield, s.team.shield ? '+' + s.team.shield : '');
    bar.style.width = `${s.team.hp / s.team.maxHp * 100}%`;
    put(kills, String(s.stats.defeated));
    put(timer, clock(Math.ceil(Math.max(0, s.timeLimit - time))));
    timer.classList.toggle('rb-urgent', s.timeLimit - time < 6);
    if (time > visibleUntil) { announce.hidden = true; owner = -1; }
    rows.forEach((view, n) => {
      const row = s.rows[n];
      if (view.ended && time - view.ended > .34 && view.track.classList.contains('rb-firing')) {
        view.track.classList.remove('rb-firing');
        view.cells.forEach(cell => cell.classList.remove('rb-casting', 'rb-played'));
      }
      const progress = view.first ? (time - view.first) / row.cooldown : time / Math.max(.1, row.nextAt);
      view.charge.style.transform = 'scaleX(' + Math.max(0, Math.min(1, progress)) + ')';
    });
    const jailer = s.enemies.find(e => e.kind === 'jailer');
    gauge.hidden = !jailer;
    danger.hidden = true;
    if (!jailer) return;
    put(health, `${jailer.hp} / ${jailer.maxHp}`);
    life.style.width = 100 * jailer.hp / jailer.maxHp + '%';
    const tell = jailer.telegraph;
    if (tell || jailer.action === 'stagger') {
      const key = tell ? 'warning' : 'weak';
      if (key !== dangerKey) {
        dangerKey = key;
        danger.dataset.kind = key;
        title.textContent = tell ? '철구 강타 예고' : '간수장 기절';
      }
      danger.hidden = false;
      const remaining = Math.max(0, jailer.actionUntil - time).toFixed(1);
      const value = tell ? Math.ceil(tell.remaining) : 0;
      put(info, tell ? `사슬 ${value} / ${tell.maximum}　${remaining}초` : `약점 노출　${remaining}초`);
      chainHp.style.width = 100 * (tell ? tell.remaining / tell.maximum : Math.min(1, Number(remaining) / 4.2)) + '%';
    }
  }

  return { refresh };
}
