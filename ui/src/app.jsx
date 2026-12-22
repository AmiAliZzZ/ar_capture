/* for more info github.com/AmirALiZzZ
AmirALiZzZ */
import React, { memo, useCallback, useEffect, useReducer, useState } from 'react';
import { createRoot } from 'react-dom/client';

const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'ar_capture';
const post = (name, data = {}) =>
  fetch(`https://${RES}/${name}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify(data),
  }).catch(() => {});

const list = (v) => (Array.isArray(v) ? v : []);
const clock = (s) => `${String(Math.floor(s / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}`;
const kd = (p) => (p.kills / Math.max(1, p.deaths)).toFixed(2);

const initial = {
  visible: false, hudHidden: false, deadline: 0, kills: 0, deaths: 0, owner: '', attacker: null,
  cap: null, heal: false, dead: false, board: null, menu: null, feed: [], admin: null, notice: null,
};

let serial = 0;

function reducer(s, { action, data: d = {} }) {
  switch (action) {
    case 'announce': return { ...s, notice: { title: d.title, subtitle: d.subtitle, id: ++serial } };
    case 'clearNotice': return { ...s, notice: null };
    case 'adminState':
      return { ...s, menu: null, board: null, admin: { ...d, zones: list(d.zones), deadline: d.active ? Date.now() + d.time * 1000 : 0, stamp: ++serial } };
    case 'closeAdmin': return { ...s, admin: null };
    case 'setVisible': return { ...s, visible: !!d.visible };
    case 'setTimer': return d.seconds == null ? s : { ...s, deadline: Date.now() + d.seconds * 1000 };
    case 'updateStats': return { ...s, kills: d.kills || 0, deaths: d.deaths || 0 };
    case 'setTimerVisibility': return { ...s, hudHidden: !!d.hidden };
    case 'setFlagOwner': return { ...s, owner: d.owner || s.owner };
    case 'hideFlagOwner': return { ...s, owner: '' };
    case 'setFlagContested': return { ...s, attacker: { name: d.attacker || '', id: ++serial } };
    case 'clearFlagContested': return { ...s, attacker: null };
    case 'startCaptureTimer': return { ...s, cap: { seconds: d.seconds || 10, id: ++serial } };
    case 'stopCaptureTimer': return { ...s, cap: null };
    case 'showHeal': return { ...s, heal: true };
    case 'hideHeal': return { ...s, heal: false };
    case 'showDeathScreen': return { ...s, dead: true };
    case 'hideDeathScreen': return { ...s, dead: false };
    case 'killFeed': return { ...s, feed: [...s.feed.slice(-5), { ...d, key: ++serial }] };
    case 'dropKill': return { ...s, feed: s.feed.filter((k) => k.key !== d.key) };
    case 'clearKillFeed': return { ...s, feed: [] };
    case 'openScoreboard':
      return { ...s, board: { players: d.players ? list(d.players) : s.board?.players || [], total: d.total ?? s.board?.total ?? 0 } };
    case 'closeScoreboard': return { ...s, board: null };
    case 'openSpawnMenu': return { ...s, menu: { zones: list(d.zones), canBackHome: !!d.canBackHome } };
    case 'updateSpawnZones': return s.menu ? { ...s, menu: { ...s.menu, zones: list(d.zones) } } : s;
    case 'closeSpawnMenu': return { ...s, menu: null };
    default: return s;
  }
}

function useCountdown(deadline) {
  const [, tick] = useReducer((n) => n + 1, 0);
  useEffect(() => {
    const t = setInterval(tick, 250);
    return () => clearInterval(t);
  }, []);
  return deadline ? clock(Math.max(0, Math.round((deadline - Date.now()) / 1000))) : '--:--';
}

const Time = memo(({ deadline }) => <>{useCountdown(deadline)}</>);

const Hud = memo(({ kills, deaths, deadline, owner, attacker }) => (
  <div className="hud">
    <div className="bar">
      <div className="stat"><b>{kills}</b><span>Kills</span></div>
      <div className="time"><Time deadline={deadline} /></div>
      <div className="stat"><b>{deaths}</b><span>Deaths</span></div>
    </div>
    {owner && (
      <div className={`owner ${attacker ? 'hot' : ''}`}>
        <span>{attacker ? 'Under attack' : 'Flag owner'}</span>
        <b dir="auto">{attacker ? attacker.name || owner : owner}</b>
      </div>
    )}
  </div>
));

const Capture = memo(({ seconds }) => {
  const [left, setLeft] = useState(seconds);
  useEffect(() => {
    const t = setInterval(() => setLeft((v) => Math.max(0, v - 1)), 1000);
    return () => clearInterval(t);
  }, []);
  return (
    <div className="cap">
      <div><span>Capturing flag</span><b>{left}s</b></div>
      <i><u style={{ animationDuration: `${seconds}s` }} /></i>
    </div>
  );
});

const Kill = memo(({ kill, send }) => {
  useEffect(() => {
    const t = setTimeout(() => send({ action: 'dropKill', data: { key: kill.key } }), 5000);
    return () => clearTimeout(t);
  }, []);
  return (
    <div className={`kill ${kill.self || ''}`}>
      {kill.killer && <b dir="auto">{kill.killer}</b>}
      <span>{kill.killer ? `${kill.weapon} ${Math.round(kill.distance || 0)}m` : 'Died'}</span>
      <b className="victim" dir="auto">{kill.victim}</b>
    </div>
  );
});

const Board = memo(({ board, deadline, owner }) => {
  const top = board.players.filter((p) => p.rank <= 3);
  return (
    <div className="board">
      <header>
        <h2>Scoreboard</h2>
        <div><span>Flag</span><b dir="auto">{owner || 'N/A'}</b></div>
        <div><span>Fighters</span><b>{board.total}</b></div>
        <div><span>Time left</span><b><Time deadline={deadline} /></b></div>
      </header>
      {top.length > 0 && (
        <div className="podium">
          {top.map((p) => (
            <article key={p.rank} className={`place p${p.rank}`}>
              <em>{p.rank}</em>
              <b dir="auto">{p.name}</b>
              <strong>{p.kills}</strong>
              <span>kills, {kd(p)} K/D</span>
            </article>
          ))}
        </div>
      )}
      <div className="row head"><span>Rank</span><span>Player</span><span>Kills</span><span>Deaths</span><span>K/D</span></div>
      {board.players.length ? (
        board.players.map((p) => (
          <div key={p.rank} className={`row ${p.me ? 'me' : ''}`}>
            <span>{p.rank}</span><span className="name" dir="auto">{p.name}</span>
            <span className="kills">{p.kills}</span><span>{p.deaths}</span><span>{kd(p)}</span>
          </div>
        ))
      ) : (
        <p className="empty">No kills or deaths yet.</p>
      )}
    </div>
  );
});

const Zone = memo(({ zone, index, selected, pick, spawn }) => {
  const full = zone.playerCount >= zone.maxPlayerCount;
  return (
    <button
      className={`zone ${selected ? 'on' : ''}`}
      disabled={full}
      onClick={() => pick(zone.id)}
      onDoubleClick={() => spawn(zone.id)}
    >
      <kbd>{index + 1}</kbd>
      <span className="title">
        <b dir="auto">{zone.zoneLabel}</b>
        <small dir="auto">{full ? 'Zone full' : `Held by ${zone.owner || 'N/A'}`}</small>
      </span>
      <span className="count"><b>{zone.playerCount}</b>/{zone.maxPlayerCount}</span>
      <i><u style={{ transform: `scaleX(${Math.min(1, zone.playerCount / (zone.maxPlayerCount || 1))})` }} /></i>
    </button>
  );
});

function Menu({ menu, deadline, send }) {
  const { zones, canBackHome } = menu;
  const [selected, setSelected] = useState(null);
  const open = (id) => zones.some((z) => z.id === id && z.playerCount < z.maxPlayerCount);

  const close = useCallback((name, data) => {
    post(name, data);
    send({ action: 'closeSpawnMenu' });
  }, [send]);

  const spawn = useCallback((id) => close('spawnSelect', { id }), [close]);

  useEffect(() => {
    const t = setInterval(() => post('requestSpawnZones'), 5000);
    return () => clearInterval(t);
  }, []);

  useEffect(() => {
    const key = (e) => {
      if (e.key === 'Escape') return close('spawnCancel');
      if (e.key === 'Enter') {
        e.preventDefault();
        if (open(selected)) spawn(selected);
        return;
      }
      const z = zones[Number(e.key) - 1];
      if (z && open(z.id)) setSelected(z.id);
    };
    window.addEventListener('keydown', key);
    return () => window.removeEventListener('keydown', key);
  }, [zones, selected, close, spawn]);

  return (
    <div className="overlay">
      <div className="menu">
        <header>
          <h1>Capture</h1>
          <div><span>Ends in</span><b><Time deadline={deadline} /></b></div>
        </header>
        <div className="zones">
          {zones.map((z, i) => (
            <Zone key={z.id} zone={z} index={i} selected={selected === z.id} pick={setSelected} spawn={spawn} />
          ))}
          {!zones.length && <p className="empty">No zones yet. An admin can add one with /capsetzone.</p>}
        </div>
        <footer>
          <button className="btn" onClick={() => close('spawnCancel')}>Cancel</button>
          {canBackHome && <button className="btn" onClick={() => close('spawnBackHome')}>Leave capture</button>}
          <button className="btn primary" disabled={!open(selected)} onClick={() => spawn(selected)}>Drop in</button>
        </footer>
      </div>
    </div>
  );
}

const Notice = memo(({ notice, send }) => {
  useEffect(() => {
    const t = setTimeout(() => send({ action: 'clearNotice' }), 6000);
    return () => clearTimeout(t);
  }, []);
  return (
    <div className="notice" role="status">
      <h2>{notice.title}</h2>
      <p>{notice.subtitle}</p>
      <i />
    </div>
  );
});

const act = (op, data) => post('admin', { ...data, op });
const blank = { id: null, label: '', world: 300, enabled: true, move: false };
const fields = [
  ['minutes', 'Match length (min)', 1, 600],
  ['captureSeconds', 'Capture time (sec)', 3, 120],
  ['maxPlayers', 'Players per zone', 1, 128],
  ['spawnHeight', 'Drop height (m)', 30, 500],
];

function Admin({ admin, send }) {
  const { zones, active, can, message, deadline } = admin;
  const [form, setForm] = useState(blank);
  const [settings, setSettings] = useState(admin.settings);
  const [confirm, setConfirm] = useState(false);
  const [toast, setToast] = useState(null);

  const close = () => {
    post('adminClose');
    send({ action: 'closeAdmin' });
  };

  useEffect(() => {
    const key = (e) => e.key === 'Escape' && close();
    window.addEventListener('keydown', key);
    const t = setInterval(() => act('refresh'), 5000);
    return () => {
      window.removeEventListener('keydown', key);
      clearInterval(t);
    };
  }, []);

  useEffect(() => {
    if (form.id && !zones.some((z) => z.id === form.id)) setForm(blank);
    if (!message) return;
    setToast(message);
    if (message.ok && !form.id) setForm(blank);
    const t = setTimeout(() => setToast(null), 3500);
    return () => clearTimeout(t);
  }, [admin.stamp]);

  const edit = (z) => {
    setConfirm(false);
    setForm({ id: z.id, label: z.label, world: z.world, enabled: z.enabled, move: false });
  };
  const set = (key, value) => setForm((f) => ({ ...f, [key]: value }));
  const ready = zones.filter((z) => z.enabled).length;

  return (
    <div className="overlay">
      <div className="menu admin">
        <header>
          <h1>Capture admin</h1>
          <div>
            <span>{active ? 'Live, ends in' : 'Status'}</span>
            <b>{active ? <Time deadline={deadline} /> : 'Idle'}</b>
          </div>
          <button className="btn x" onClick={close}>Close</button>
        </header>
        <div className="columns">
          <section>
            <h3>Zones</h3>
            <div className="zones">
              {zones.map((z) => (
                <button key={z.id} className={`zone ${form.id === z.id ? 'on' : ''}`} onClick={() => edit(z)}>
                  <kbd>{z.id}</kbd>
                  <span className="title">
                    <b dir="auto">{z.label}</b>
                    <small>World {z.world}, {z.players} inside</small>
                  </span>
                  <span className={`tag ${z.enabled ? 'live' : ''}`}>{z.enabled ? 'In match' : 'Off'}</span>
                </button>
              ))}
              {!zones.length && <p className="empty">No zones yet. Stand on the flag spot and create one.</p>}
            </div>
            <button className="btn" onClick={() => { setForm(blank); setConfirm(false); }}>New zone</button>
          </section>
          <section>
            <h3>{form.id ? `Edit zone ${form.id}` : 'New zone at your position'}</h3>
            <label>Name
              <input value={form.label} maxLength={40} dir="auto" onChange={(e) => set('label', e.target.value)} />
            </label>
            <label>World
              <input type="number" min="1" max="63000" value={form.world} onChange={(e) => set('world', e.target.value)} />
            </label>
            <label className="check">
              <input type="checkbox" checked={form.enabled} onChange={(e) => set('enabled', e.target.checked)} />
              Include in match
            </label>
            {form.id && (
              <label className="check">
                <input type="checkbox" checked={form.move} onChange={(e) => set('move', e.target.checked)} />
                Move flag to my position
              </label>
            )}
            <button className="btn primary" disabled={active || !can.setzone || !form.label.trim()} onClick={() => act('save', form)}>
              {form.id ? 'Save zone' : 'Create zone'}
            </button>
            {form.id && (
              <div className="pair">
                <button className="btn" onClick={() => act('goto_zone', { id: form.id })}>Teleport</button>
                <button
                  className={`btn ${confirm ? 'primary' : ''}`}
                  disabled={active || !can.delzone}
                  onClick={() => {
                    if (!confirm) return setConfirm(true);
                    setConfirm(false);
                    act('delete', { id: form.id });
                  }}
                >
                  {confirm ? 'Confirm delete' : 'Delete'}
                </button>
              </div>
            )}
          </section>
        </div>
        <div className="match">
          {fields.map(([key, title, min, max]) => (
            <label key={key}>{title}
              <input type="number" min={min} max={max} disabled={active} value={settings[key]}
                onChange={(e) => setSettings((v) => ({ ...v, [key]: e.target.value }))} />
            </label>
          ))}
        </div>
        <footer>
          <p className={toast ? (toast.ok ? "ok" : "bad") : ""} role="status">{toast ? toast.text : `${ready} zone${ready === 1 ? '' : 's'} in match`}</p>
          {active ? (
            <button className="btn primary" disabled={!can.stop} onClick={() => act('stop')}>Stop capture</button>
          ) : (
            <button className="btn primary" disabled={!can.start || !ready} onClick={() => act('start', settings)}>Start capture</button>
          )}
        </footer>
      </div>
    </div>
  );
}

function App() {
  const [s, send] = useReducer(reducer, initial);

  useEffect(() => {
    const onMessage = ({ data }) => data && typeof data.action === 'string' && send(data);
    window.addEventListener('message', onMessage);
    return () => window.removeEventListener('message', onMessage);
  }, []);

  useEffect(() => {
    if (!s.attacker) return;
    const t = setTimeout(() => send({ action: 'clearFlagContested' }), 12000);
    return () => clearTimeout(t);
  }, [s.attacker]);

  const live = s.visible && !s.admin;
  const hud = !s.hudHidden && !s.menu && !s.board;

  return (
    <>
      {live && (
        <>
          {hud && <Hud kills={s.kills} deaths={s.deaths} deadline={s.deadline} owner={s.owner} attacker={s.attacker} />}
          {s.cap && <Capture key={s.cap.id} seconds={s.cap.seconds} />}
          <div className="feed">{s.feed.map((k) => <Kill key={k.key} kill={k} send={send} />)}</div>
          {s.heal && <div className="heal">Regenerating</div>}
          {s.dead && !s.menu && (
            <div className="death">
              <h1>You died</h1>
              <p>Press <kbd>E</kbd> to respawn</p>
            </div>
          )}
          {s.board && !s.menu && <Board board={s.board} deadline={s.deadline} owner={s.owner} />}
          {s.menu && <Menu menu={s.menu} deadline={s.deadline} send={send} />}
        </>
      )}
      {s.notice && <Notice key={s.notice.id} notice={s.notice} send={send} />}
      {s.admin && <Admin admin={s.admin} send={send} />}
    </>
  );
}

createRoot(document.getElementById('root')).render(<App />);
