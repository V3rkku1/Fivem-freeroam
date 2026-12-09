'use strict';
// Single-page NUI: hub, menus, pickers, HUD, feed, toasts, scoreboard, queue, results.
// Skipped: frameworks and bundlers; template strings + event delegation keep it small. Every server string is escaped.

const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => [...r.querySelectorAll(s)];
const esc = v => String(v ?? '').replace(/[&<>"']/g, c => '&#' + c.charCodeAt(0) + ';');
const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'fr_ui';
const post = (ep, data = {}) => fetch(`https://${RES}/${ep}`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data),
}).then(r => r.json()).catch(() => null);
const call = (name, data = {}) => post('call', { name, data });
const local = (name, data = {}) => post('local', { name, data });
const money = n => '$' + Math.round(n || 0).toLocaleString('en-US');
const clock = s => { s = Math.max(0, Math.floor(s)); return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`; };
let STR = {};
const t = (k, ...a) => { let s = STR[k] ?? k; for (const v of a) s = s.replace('%s', v); return s; };
const sound = s => S.profile?.settings?.sounds !== false && post('sound', { s });

const S = { profile: null, layers: [], tab: 'freeroam', keys: {}, tok: 0, gsub: 'vehicles', gf: {}, lb: null, lastQueue: null };

// Layers ------------------------------------------------------------------------------------------
const LAYERS = {
    hub: { focus: true, blur: true },
    menu: { focus: true },
    spawn: { focus: true },
    creator: { focus: true },
    dealer: { focus: true },
    modshop: { focus: true },
    results: { focus: true, blur: true },
};
const Views = {};
const isOpen = l => S.layers.includes(l);
const sync = closed => post('focus', {
    focus: S.layers.some(l => LAYERS[l].focus), blur: S.layers.some(l => LAYERS[l].blur), closed,
});
function openLayer(name, data) {
    if (!LAYERS[name]) return;
    if (!isOpen(name)) S.layers.push(name);
    $('#' + name).classList.add('show');
    Views[name]?.open?.(data || {});
    sync();
}
function closeLayer(name) {
    if (!isOpen(name)) return;
    S.layers = S.layers.filter(l => l !== name);
    $('#' + name).classList.remove('show');
    Views[name]?.close?.();
    sync(name);
}

document.addEventListener('keydown', e => {
    const top = S.layers[S.layers.length - 1];
    if (!top) return;
    if (Views[top]?.key?.(e)) return e.preventDefault();
    const typing = e.target.matches('input, select');
    if (e.key === 'Escape' && !Views[top]?.locked) { sound('back'); closeLayer(top); }
    else if (!typing && e.key === S.keys.hub && top === 'hub') closeLayer('hub');
});

let hoverEl = null, hoverAt = 0;
document.addEventListener('mouseover', e => {
    const el = e.target.closest('button, .card, .item, .pin');
    if (el && el !== hoverEl && Date.now() - hoverAt > 60) { hoverAt = Date.now(); sound('hover'); }
    hoverEl = el;
});

// Messages from Lua ------------------------------------------------------------------------------
const On = {
    open: d => openLayer(d.layer, d.data),
    close: d => closeLayer(d.layer),
    toggle: d => isOpen(d.layer) ? closeLayer(d.layer) : openLayer(d.layer, d.data),
    profile: p => {
        const old = S.profile;
        S.profile = p;
        renderTop();
        if (old && old.id === p.id) {
            if (p.xp > old.xp) rankBar(old, p);
            if (p.money !== old.money || p.cash !== old.cash) cashPop(old, p);
        }
        if (isOpen('hub') && ['profile', 'settings'].includes(S.tab)) renderTab();
    },
    notify: d => toast(d.text, d.kind),
    announce: d => toast(`<b>${esc(d.title)}</b><br>${esc(d.text)}`, 'warn', 9000, true),
    levelup: d => { shard(t('rankUp'), d.level, t('rankUpSub')); sound('buy'); },
    cashShow: () => S.profile && cashPop(null, S.profile),
    shard: d => { shard(d.title, d.big, d.sub); sound('buy'); },
    hud: d => Hud.set(d),
    drift: d => drift(d),
    kill: d => feed(d),
    queue: d => queuePill(d),
    results: d => openLayer('results', d),
    scoreboard: d => scoreboard(d),
    menu: d => isOpen('menu') && !d.replace ? Menu.push(d) : openLayer('menu', d),
    modshop: d => isOpen('modshop') && Views.modshop.update(d),
};
window.addEventListener('message', e => On[e.data?.type]?.(e.data.data));

// Toasts, killfeed ---------------------------------------------------------------------------------
function toast(text, kind = 'info', ms = 4500, html = false) {
    const box = $('#toasts');
    const el = document.createElement('div');
    el.className = `toast ${kind || 'info'}`;
    el[html ? 'innerHTML' : 'textContent'] = text;
    box.append(el);
    requestAnimationFrame(() => el.classList.add('in'));
    setTimeout(() => { el.classList.remove('in'); setTimeout(() => el.remove(), 300); }, ms);
    while (box.children.length > 5) box.firstChild.remove();
}

function feed(d) {
    if (S.profile?.settings?.killfeed === false) return;
    const el = document.createElement('div');
    el.className = 'kf';
    el.innerHTML = d.killer
        ? `<span style="color:${esc(d.kc || '#fff')}">${esc(d.killer)}</span><span class="w">${esc(d.weapon || '✕')}</span><span style="color:${esc(d.vc || '#fff')}">${esc(d.victim)}</span>`
        : `<span style="color:${esc(d.vc || '#fff')}">${esc(d.victim)}</span><span class="w">${esc(d.weapon || '✕')}</span>`;
    const box = $('#killfeed');
    box.prepend(el);
    setTimeout(() => { el.style.opacity = 0; setTimeout(() => el.remove(), 400); }, 6000);
    while (box.children.length > 6) box.lastChild.remove();
}

// Top bar ------------------------------------------------------------------------------------------
function renderTop() {
    const p = S.profile;
    if (!p) return;
    $('#pname').textContent = p.name;
    $('#lvl').textContent = p.level;
    $('#pmoney').textContent = money(p.money);
    const range = Math.max(1, p.xpNext - p.xpCur), cur = p.xp - p.xpCur;
    $('#ring-fg').style.strokeDashoffset = 100 - Math.min(100, cur / range * 100);
    $('#pxp').textContent = `${t('rank')} ${p.level} · ${cur.toLocaleString()} / ${range.toLocaleString()} ${t('xp')}`;
}

// Hub ----------------------------------------------------------------------------------------------
const TABS = { freeroam: '◎', gamemodes: '⚑', garage: '🚗', profile: '👤', leaderboards: '★', settings: '⚙', admin: '🛡' };
Views.hub = {
    open(d) { if (d.tab) S.tab = d.tab; renderNav(); renderTab(); },
    close() { closeDetail(); },
};
function renderNav() {
    $('#nav').innerHTML = Object.entries(TABS).map(([id, icon]) =>
        `<button class="nav-btn ${S.tab === id ? 'active' : ''}" data-act="tab" data-tab="${id}" ${id === 'admin' && !S.profile?.admin ? 'hidden' : ''}><i>${icon}</i><span>${esc(t('tab_' + id))}</span></button>`).join('');
}
async function renderTab() {
    const tok = ++S.tok, c = $('#content');
    closeDetail();
    c.innerHTML = '<div class="loading"></div>';
    let html;
    try { html = await Tabs[S.tab](); } catch (e) { html = `<p class="bad">${esc(t('error'))}</p>`; }
    if (tok === S.tok && isOpen('hub')) c.innerHTML = html ?? `<p class="bad">${esc(t('error'))}</p>`;
}
function openDetail(html) { const d = $('#detail'); d.innerHTML = `<button class="icon-btn close" data-act="closeDetail">✕</button>${html}`; d.classList.add('show'); }
function closeDetail() { $('#detail').classList.remove('show'); }
const panel = (i, inner, cls = '') => `<section class="panel ${cls}" style="--i:${i}">${inner}</section>`;
const opts = (list, sel) => list.map(([v, l]) => `<option value="${esc(v)}" ${String(v) === String(sel ?? '') ? 'selected' : ''}>${esc(l)}</option>`).join('');

const Tabs = {
    async freeroam() {
        const d = await call('freeroam:state');
        if (!d) return null;
        S.fr = d;
        S.loadout = new Set(d.loadout);
        const ev = d.event;
        const p = S.profile || {}, range = Math.max(1, (p.xpNext || 1) - (p.xpCur || 0));
        const stat = (icon, label, value, cls = '') => `<div class="qstat"><i>${icon}</i><div><small>${label}</small><b class="${cls}">${value}</b></div></div>`;
        const quick = [['🚗', 'qaGarage', 'garage'], ['🏠', 'qaHomes', 'houses'], ['🏁', 'qaJobs', 'gamemodes'], ['📅', 'qaDaily', 'daily']];
        return `<h1>${t('tab_freeroam')}</h1>
            <div class="qstats">${stat('💵', t('cashShort'), money(p.cash), 'money')}${stat('🏦', t('bankShort'), money(p.bank), 'money')}
                ${stat('⭐', t('rank'), `${p.level || 1} <small class="muted">${Math.round(((p.xp || 0) - (p.xpCur || 0)) / range * 100)}%</small>`)}
                ${stat(d.passive ? '🕊' : '⚔', t('passive'), d.passive ? t('on') : t('off'))}</div>
            <div class="qactions">${quick.map(([i, k, go]) => `<button class="qa" data-act="quick" data-go="${go}"><i>${i}</i>${t(k)}</button>`).join('')}</div>
            <div class="grid2 stagger">
            ${panel(0, `<h3>${t('passive')}</h3><p class="muted">${t('passiveDesc')}</p>
                <div class="row"><button class="switch ${d.passive ? 'on' : ''}" data-act="passive"></button><b>${d.passive ? t('on') : t('off')}</b>${d.cooldown > 0 ? `<span class="muted small">${t('cooldown', d.cooldown)}</span>` : ''}</div>`)}
            ${panel(1, `<h3>${t('freeroamEvent')}</h3>${ev
                ? `<p><b>${esc(ev.label)}</b> — <span class="muted">${esc(ev.description)}</span></p><button class="btn ${ev.joined ? '' : 'primary'}" data-act="joinEvent" ${ev.joined ? 'disabled' : ''}>${ev.joined ? t('joined') : t('joinEvent')}</button>`
                : `<p class="muted">${t('noEvent')}</p>`}`)}
            ${panel(2, `<h3>${t('spawnPoint')}</h3><p class="muted">${t('spawnDesc')}</p><button class="btn" data-act="respawn">${t('changeSpawn')}</button>`)}
            ${panel(3, `<h3>${t('vehicles')}</h3><p class="muted">${t('vehiclesDesc')}</p><div class="chips">${d.vehicles.map(v =>
                `<button class="chip" data-act="frVehicle" data-model="${esc(v.model)}">${esc(v.label)}</button>`).join('')}</div>`)}
            ${panel(4, `<h3 class="row spread"><span>${t('loadout')}</span><small class="muted" id="loadout-count">${S.loadout.size}/${d.max}</small></h3><p class="muted">${t('loadoutDesc', d.max)}</p><div class="chips" id="loadout">${d.weapons.map(w =>
                w.rank > d.level
                    ? `<button class="chip locked" disabled>🔒 ${esc(w.label)} · ${t('rank')} ${w.rank}</button>`
                    : w.owned === false ? `<button class="chip locked" disabled title="${t('buyAmmu')}">🛒 ${esc(w.label)} · ${money(w.price)}</button>`
                    : `<button class="chip ${S.loadout.has(w.name) ? 'on' : ''}" data-act="weapon" data-name="${esc(w.name)}">${esc(w.label)}</button>`).join('')}</div>
                <div class="row" style="margin-top:1rem"><button class="btn primary" data-act="saveLoadout">${t('save')}</button></div>`, 'wide-col')}
        </div>`;
    },

    async gamemodes() {
        const d = await call('gm:list');
        if (!d) return null;
        S.gm = d;
        const f = S.gmf || 'all';
        const list = d.modes.filter(m => f === 'all' || (f === 'live' && m.playing + m.queued > 0) || (f === 'bots' && m.bots) || (f === 'big' && m.maxPlayers >= 16));
        const live = d.modes.reduce((n, m) => n + m.playing, 0);
        return `<div class="row spread"><h1>${t('tab_gamemodes')}</h1><span class="tag ${live ? 'stored' : ''}">● ${t('playersInJobs', live)}</span></div>${partyHtml(d.party)}
            <div class="chips" style="margin-bottom:1.25rem">${['all', 'live', 'bots', 'big'].map(k =>
                `<button class="chip ${f === k ? 'on' : ''}" data-act="gmFilter" data-f="${k}">${t('gmf_' + k)}</button>`).join('')}</div>
            <div class="cards stagger">${list.map((m, i) => `
                <div class="card" style="--i:${i}" data-act="mode" data-id="${esc(m.id)}">
                    <div class="cover" style="--hue:${+m.hue || 220};${m.cover ? `background-image:url('${esc(m.cover)}')` : ''}"><span class="icon">${esc(m.icon)}</span>
                        ${m.playing + m.queued > 0 ? `<span class="live">● ${t('live')}</span>` : ''}</div>
                    <div class="body"><h3>${esc(m.name)}</h3><p>${esc(m.description)}</p>
                    <div class="facts"><span class="tag">👥 ${m.minPlayers}–${m.maxPlayers}</span>${m.duration ? `<span class="tag">⏱ ${t('minutes', Math.round(m.duration / 60))}</span>` : ''}
                        ${m.bots ? `<span class="tag">🤖 ${t('bots')}</span>` : ''}${m.rewards?.win ? `<span class="tag good">🏆 ${money(m.rewards.win.money)}</span>` : ''}</div>
                    <div class="meta"><span class="dot"></span>${m.playing} ${t('playing')} · ${m.queued} ${t('inQueue')}</div>
                    <div class="row"><button class="btn primary" data-act="queue" data-id="${esc(m.id)}">${t('joinQueue')}</button>
                        <button class="btn" data-act="practice" data-id="${esc(m.id)}">${m.bots ? t('practiceBots') : t('practiceSolo')}</button></div></div>
                </div>`).join('') || `<p class="muted">${t('gmNone')}</p>`}</div>`;
    },

    async garage() {
        const tabs = `<div class="row" style="margin-bottom:1.5rem">
            <button class="chip ${S.gsub === 'vehicles' ? 'on' : ''}" data-act="gsub" data-sub="vehicles">${t('myVehicles')}</button>
            <button class="chip ${S.gsub === 'properties' ? 'on' : ''}" data-act="gsub" data-sub="properties">${t('properties')}</button>
            <button class="chip ${S.gsub === 'houses' ? 'on' : ''}" data-act="gsub" data-sub="houses">${t('apartments')}</button>
            <button class="chip" data-act="dealer">${t('dealer')}</button></div>`;
        if (S.gsub === 'houses') {
            const d = await call('house:list');
            if (!d) return `<h1>${t('apartments')}</h1>${tabs}<p class="muted">${t('housingOff')}</p>`;
            const lvl = S.profile?.level || 1;
            const icon = { apt: '🏠', office: '🏢', biz: '💰' };
            const perks = h => [h.garage && t('perkGarage'), h.heist && t('perkHeist'), h.income && t('perkIncome', money(h.income), Math.round(h.interval / 60)), t('perkSpawn')].filter(Boolean);
            const card = (h, i) => `<div class="hcard ${h.owned ? 'mine' : ''}" style="--i:${i};--hue:${h.hue || 210}">
                <div class="hcover"><span>${icon[h.kind] || '🏠'} ${esc(h.tierLabel)}</span>${h.owned ? `<span class="tag stored">${t('owned')}</span>` : h.rank > lvl ? `<span class="tag">🔒 ${t('rank')} ${h.rank}</span>` : ''}</div>
                <div class="body"><h3>${esc(h.label)}</h3><div class="muted small">📍 ${esc(h.area)}</div>
                <ul class="perks">${perks(h).map(p => `<li>${esc(p)}</li>`).join('')}</ul>
                <div class="row spread"><b class="money">${h.owned ? '' : money(h.price)}</b><div class="row">
                    <button data-act="gpsHouse" data-id="${esc(h.id)}">${t('gps')}</button>
                    ${h.owned ? `<button class="btn danger" data-act="sellHouse" data-id="${esc(h.id)}" data-price="${h.sell}">${t('sell')}</button>`
                    : h.rank > lvl ? '' : `<button class="btn primary" data-act="buyHouse" data-id="${esc(h.id)}" data-price="${h.price}" ${h.full ? 'disabled' : ''}>${h.full ? t('limitReached') : t('buy')}</button>`}
                </div></div></div></div>`;
            const groups = [['mine', t('myProperties'), d.list.filter(h => h.owned)]].concat(
                ['apt', 'office', 'biz'].map(k => [k, t('kind_' + k), d.list.filter(h => !h.owned && h.kind === k)]));
            return `<h1>${t('apartments')}</h1>${tabs}<p class="muted" style="margin-bottom:1rem">${t('apartmentsDesc', d.count, d.max)}</p>
                ${groups.filter(g => g[2].length).map(([, label, list]) => `<h4>${label}</h4><div class="hgrid stagger" style="margin-bottom:1.5rem">${list.map(card).join('')}</div>`).join('')}`;
        }
        if (S.gsub === 'properties') {
            const d = await call('garage:properties');
            if (!d) return null;
            const mine = d.list.filter(p => p.owned), sale = d.list.filter(p => !p.owned);
            const card = (p, i) => `<div class="vcard gcard ${p.owned ? 'mine' : ''}" style="--i:${i}">
                <h3>${esc(p.label)}</h3>
                <div class="muted small">${esc(p.area)} · ${esc(p.tierLabel)} · ${t('slots', p.slots)}</div>
                ${p.bundled ? `<div class="muted small">${t('withProperty')}</div>` : ''}
                ${p.owned ? `<div class="row">
                    ${p.owned.isDefault ? `<span class="tag stored">${t('isDefault')}</span>` : `<button data-act="setDefault" data-id="${p.owned.ppid}">${t('setDefault')}</button>`}
                    <select data-act="setAccess" data-id="${p.owned.ppid}" title="${t('access')}">${opts(['owner', 'party', 'all'].map(a => [a, t('acc_' + a)]), p.owned.access)}</select>
                    <button data-act="gpsGarage" data-id="${esc(p.id)}">${t('gps')}</button></div>`
                : `<div class="row spread"><b class="money">${money(p.price)}</b><div class="row">
                    <button data-act="gpsGarage" data-id="${esc(p.id)}">${t('gps')}</button>
                    <button class="btn primary" data-act="buyProperty" data-id="${esc(p.id)}" data-price="${p.price}" ${d.count >= d.max ? 'disabled' : ''}>${t('buy')}</button></div></div>`}
            </div>`;
            return `<h1>${t('properties')}</h1>${tabs}<p class="muted" style="margin-bottom:1rem">${t('garagesDesc', d.count, d.max)}</p>
                ${mine.length ? `<h4>${t('myGarages')}</h4><div class="vgrid stagger" style="margin-bottom:1.5rem">${mine.map(card).join('')}</div>` : ''}
                <h4>${t('forSale')}</h4><div class="vgrid stagger">${sale.map(card).join('')}</div>`;
        }
        const d = await call('garage:list');
        if (!d) return null;
        S.garage = d;
        return `<h1>${t('tab_garage')}</h1>${tabs}${garageFilters(d)}<div class="vgrid stagger" id="vgrid">${vehicleCards(d)}</div>`;
    },

    async profile() {
        const p = await call('core:profile');
        if (!p) return null;
        const s = p.stats, kd = (s.kills / Math.max(1, s.deaths)).toFixed(2), wr = Math.round(s.wins / Math.max(1, s.matches) * 100);
        const range = Math.max(1, p.xpNext - p.xpCur), cur = p.xp - p.xpCur;
        const cell = (icon, label, v) => `<div class="pstat"><i>${icon}</i><small>${label}</small><b>${esc(v)}</b></div>`;
        const group = (title, cells) => `<h4>${title}</h4><div class="pgrid">${cells.join('')}</div>`;
        return `<div class="row spread"><h1>${esc(p.name)}</h1><button class="btn" data-act="editLook">${t('editAppearance')}</button></div>
            <div class="panel rankcard"><span class="rk-mini huge">${p.level}</span><div style="flex:1">
                <div class="row spread"><b>${t('rank')} ${p.level}</b><span class="muted small">${t('toNext', (range - cur).toLocaleString(), p.level + 1)}</span></div>
                <div class="bar" style="margin:.5rem 0"><i style="--v:${cur / range}"></i></div>
                <span class="muted small">${p.xp.toLocaleString()} ${t('xp')} · ${t('playtime')} ${Math.floor(s.playtime / 3600)}h ${Math.floor(s.playtime % 3600 / 60)}m</span></div></div>
            ${group(t('pg_money'), [cell('💵', t('cashShort'), money(p.cash)), cell('🏦', t('bankShort'), money(p.bank)), cell('💰', t('money'), money(p.money))])}
            ${group(t('pg_combat'), [cell('🎯', t('kills'), s.kills), cell('💀', t('deaths'), s.deaths), cell('⚖', t('kd'), kd), cell('🚔', t('arrests'), s.arrests)])}
            ${group(t('pg_jobs'), [cell('🏁', t('matches'), s.matches), cell('🏆', t('wins'), s.wins), cell('📈', t('winRate'), wr + '%'),
                cell('🚨', t('vigilante_level'), s.vigilante_level), cell('⏱', t('vigilante_best_ms'), s.vigilante_best_ms ? (s.vigilante_best_ms / 1000).toFixed(1) + 's' : '—')])}`;
    },

    async leaderboards() {
        const boards = await call('core:leaderboards');
        if (!boards) return null;
        S.boards = boards;
        S.lb = S.lb && boards.some(b => b.id === S.lb) ? S.lb : boards[0]?.id;
        const b = boards.find(x => x.id === S.lb) || { rows: [] };
        return `<h1>${t('tab_leaderboards')}</h1><div class="chips" style="margin-bottom:1.5rem">${boards.map(x =>
            `<button class="chip ${x.id === S.lb ? 'on' : ''}" data-act="board" data-id="${esc(x.id)}">${esc(x.label)}</button>`).join('')}</div>
            <table><tr><th>#</th><th>${t('player')}</th><th>${esc(b.label)}</th></tr>${b.rows.map(r =>
                `<tr class="${r.name === S.profile?.name ? 'me' : ''}"><td>${r.rank}</td><td>${esc(r.name)}</td><td>${Number(r.value).toLocaleString()}</td></tr>`).join('')}</table>`;
    },

    async settings() {
        const s = S.profile?.settings || {};
        return `<h1>${t('tab_settings')}</h1><div class="grid2 stagger">${Object.keys(s).map((k, i) => panel(i,
            `<div class="row spread"><span>${esc(t('set_' + k))}</span><button class="switch ${s[k] ? 'on' : ''}" data-act="setting" data-key="${esc(k)}"></button></div>`)).join('')}
            ${panel(9, `<h3>${t('keys')}</h3><p class="muted">${t('keyHints')}</p>`, 'wide-col')}</div>`;
    },

    async admin() {
        const [players, world, matches] = await Promise.all([call('admin:players'), call('admin:worldState'), call('admin:matches')]);
        if (!players) return null;
        return `<h1>${t('tab_admin')}</h1><div class="grid2 stagger">
            ${panel(0, `<h3>${t('adm_players')}</h3><div class="form row">
                <input id="adm-reason" placeholder="${t('adm_reason')}"><input id="adm-hours" type="number" min="0" placeholder="${t('adm_hours')}"><input id="adm-amount" type="number" min="1" placeholder="${t('adm_amount')}"></div>
                <table><tr><th>ID</th><th>${t('player')}</th><th>${t('activity')}</th><th></th></tr>${players.map(p => `<tr><td>${p.id}</td><td>${esc(p.name)} <span class="muted small">${t('level', p.level)}</span></td><td class="muted">${esc(p.activity)}</td>
                <td class="row"><button data-act="adm" data-a="kick" data-id="${p.id}">${t('adm_kick')}</button><button class="danger" data-act="adm" data-a="ban" data-id="${p.id}">${t('adm_ban')}</button><button data-act="adm" data-a="money" data-id="${p.id}">${t('adm_money')}</button><button data-act="adm" data-a="xp" data-id="${p.id}">${t('adm_xp')}</button></td></tr>`).join('')}</table>`, 'wide-col')}
            ${panel(1, `<h3>${t('adm_world')}</h3><div class="form"><label>${t('adm_weather')}<select id="adm-weather">${opts((world?.weathers || []).map(w => [w, w]), world?.weather)}</select></label>
                <label>${t('adm_hour')}<input id="adm-hour" type="number" min="0" max="23" value="${world?.hour ?? 12}"></label>
                <label class="row spread">${t('adm_freeze')}<button class="switch ${world?.freeze ? 'on' : ''}" id="adm-freeze" data-act="toggleClass"></button></label>
                <button class="btn primary" data-act="admWorld">${t('adm_apply')}</button></div>`)}
            ${panel(2, `<h3>${t('adm_announce')}</h3><div class="form"><input id="adm-text" maxlength="200"><br><button class="btn primary" data-act="admAnnounce">${t('adm_send')}</button></div>
                <h3 style="margin-top:1.5rem">${t('adm_vehicle')}</h3><div class="form"><label>${t('adm_model')}<input id="adm-model" placeholder="adder"></label><label>${t('adm_target')}<input id="adm-target" type="number" min="1"></label>
                <div class="row"><button data-act="admVeh" data-a="spawn">${t('adm_spawn')}</button><button data-act="admVeh" data-a="give">${t('adm_give')}</button></div></div>`)}
            ${panel(3, `<h3>${t('adm_matches')}</h3><table>${(matches || []).map(m => `<tr><td>#${m.id}</td><td>${esc(m.mode)}</td><td class="muted">${esc(m.state)} · ${m.players}</td>
                <td><button class="danger" data-act="admEnd" data-id="${m.id}">${t('adm_end')}</button></td></tr>`).join('') || `<tr><td class="muted">${t('none')}</td></tr>`}</table>`, 'wide-col')}
        </div>`;
    },
};

function partyHtml(p) {
    if (!p) return '';
    const members = p.members.map(m => `<span class="chip">${esc(m.name)}${m.leader ? ` · ${t('leader')}` : ''}</span>`).join('');
    const invites = p.invites.map(i => `<button class="chip on" data-act="partyAccept" data-id="${i.party}">${esc(t('invitedBy', i.name))} — ${t('accept')}</button>`).join('');
    return `<div class="party panel"><b>${t('party')}</b>${p.members.length > 1 ? members : `<span class="muted">${t('noParty')}</span>`}${invites}
        <span style="flex:1"></span>
        <select id="party-target">${opts(p.players.map(x => [x.id, x.name]))}</select>
        <button data-act="partyInvite">${t('invite')}</button>${p.members.length > 1 ? `<button data-act="partyLeave">${t('leaveParty')}</button>` : ''}</div>`;
}

function modeDetail(m) {
    const r = m.rewards;
    const field = o => o.type === 'vehicle'
        ? `<label>${esc(o.label)}<select name="${esc(o.key)}">${opts([[0, t('none')], ...(S.gm.vehicles || []).map(v => [v.id, v.label])])}</select></label>`
        : `<label>${esc(o.label)}<select name="${esc(o.key)}">${opts(o.choices.map((c, i) => [i, c.label]), o.default ?? 0)}</select></label>`;
    return `<div class="cover big" style="--hue:${+m.hue || 220};${m.cover ? `background-image:url('${esc(m.cover)}')` : ''}"><span class="icon">${esc(m.icon)}</span></div>
        <h2>${esc(m.name)}</h2><p class="muted">${esc(m.description)}</p>
        <div class="facts"><span class="tag">${t('players')}: ${m.minPlayers}–${m.maxPlayers}</span>${m.duration ? `<span class="tag">${t('minutes', Math.round(m.duration / 60))}</span>` : ''}${m.lateJoin ? `<span class="tag">${t('lateJoin')}</span>` : ''}</div>
        <h4>${t('rules')}</h4><ul>${m.rules.map(x => `<li>${esc(x)}</li>`).join('')}</ul>
        <h4>${t('maps')}</h4><div class="chips">${m.maps.map(x => `<span class="chip">${esc(x)}</span>`).join('')}</div>
        <h4>${t('rewards')}</h4><div class="rewards">${['win', 'kill', 'objective', 'participation'].filter(k => r[k]).map(k =>
            `<div>${t(k)}<br><b>${r[k].xp} ${t('xp')}</b> · <b class="good">${money(r[k].money)}</b></div>`).join('')}</div>
        ${m.options.length ? `<h4>${t('options')}</h4><form id="mode-opts">${m.options.map(field).join('')}</form>` : ''}
        ${partyHtml(S.gm.party)}
        <button class="btn primary wide" data-act="queue" data-id="${esc(m.id)}">${t('joinQueue')}</button>
        <button class="btn wide" style="margin-top:.75rem" data-act="practice" data-id="${esc(m.id)}">${m.bots ? t('practiceBots') : t('practiceSolo')}</button>
        <p class="muted small" style="margin-top:.5rem;text-align:center">${t('practiceNote')}</p>`;
}

function garageFilters(d) {
    const f = S.gf, classes = [...new Set(d.vehicles.map(v => v.class))];
    return `<div class="row" style="margin-bottom:1.5rem">
        <select data-act="gfilter" data-k="garage">${opts([['', t('allGarages')], ...d.garages.map(g => [g.id, g.label])], f.garage)}</select>
        <select data-act="gfilter" data-k="class">${opts([['', t('allClasses')], ...classes.map(c => [c, c])], f.class)}</select>
        <select data-act="gfilter" data-k="status">${opts([['', t('allStatus')], ...['stored', 'out', 'destroyed', 'claiming', 'impounded'].map(s => [s, t('st_' + s)])], f.status)}</select></div>`;
}

function vehicleCards(d) {
    const f = S.gf;
    const list = d.vehicles.filter(v => (!f.garage || String(v.garage) === f.garage) && (!f.class || v.class === f.class) && (!f.status || v.status === f.status))
        .sort((a, b) => b.favorite - a.favorite);
    if (!list.length) return `<p class="muted">${t('noVehicles')}</p>`;
    const fee = d.fees;
    return list.map((v, i) => `<div class="vcard" style="--i:${i}">
        <h3><span>${v.favorite ? '<span class="fav">★</span> ' : ''}${esc(v.label)}</span><span class="tag ${v.status}">${t('st_' + v.status)}</span></h3>
        <div class="muted small">${esc(v.plate)} · ${esc(v.garageLabel || '—')}${v.slot ? ` · ${t('slot')} ${v.slot}` : ''}</div>
        <div class="row">
            ${v.status === 'stored' ? `<button class="btn primary" data-act="veh" data-a="mechanic" data-id="${v.id}">${t('request')} ${money(fee.mechanic)}</button>` : ''}
            ${v.status === 'out' ? `<button data-act="veh" data-a="return" data-id="${v.id}">${t('returnVeh')}</button>` : ''}
            ${v.status === 'destroyed' ? `<button class="btn primary" data-act="veh" data-a="claim" data-id="${v.id}">${t('claim')} ${v.claimPaid ? '' : money(fee.claim)}</button>
                <button data-act="veh" data-a="claimInstant" data-id="${v.id}">${t('claimInstant')} ${money((v.claimPaid ? 0 : fee.claim) + fee.instant)}</button>` : ''}
            ${v.status === 'impounded' ? `<button class="btn primary" data-act="veh" data-a="impound" data-id="${v.id}">${t('retrieve')} ${money(fee.impound)}</button>` : ''}
            <button data-act="veh" data-a="favorite" data-id="${v.id}">${v.favorite ? t('unfavorite') : t('favorite')}</button>
            <button data-act="manage" data-id="${v.id}">${t('manage')}</button>
        </div></div>`).join('');
}

function manageDetail(v) {
    const g = S.garage.garages;
    const cur = g.find(x => x.id === v.garage) || g[0];
    return `<h2>${esc(v.label)}</h2><p class="muted">${esc(v.model)} · ${esc(v.plate)}</p>
        <div class="form"><h4>${t('rename')}</h4><input id="veh-name" maxlength="24" value="${esc(v.label)}"><br>
        <button class="btn" data-act="rename" data-id="${v.id}">${t('save')}</button>
        <h4>${t('move')}</h4>
        <label>${t('garage')}<select id="veh-garage" data-act="moveGarage">${opts(g.map(x => [x.id, x.label]), cur?.id)}</select></label>
        <p class="muted small">${t('bayHelp')}</p>
        <div class="baygrid" id="veh-bays">${bayGrid(v, cur)}</div>
        <button class="btn primary" data-act="move" data-id="${v.id}">${t('confirm')}</button></div>`;
}

// Bay picker: every bay of the garage, with the car parked in it. Picking a taken bay swaps the two cars.
function bayGrid(v, g) {
    S.pickBay = g && v.garage === g.id ? v.slot : null;
    return Array.from({ length: g?.slots || 0 }, (_, i) => {
        const n = i + 1, car = S.garage.vehicles.find(x => x.garage === g.id && x.slot === n);
        return `<button class="bay ${car?.id === v.id ? 'cur sel' : car ? 'taken' : ''}" data-act="pickBay" data-n="${n}">
            <b>${n}</b><span>${car ? esc(car.label) : t('bayFree')}</span></button>`;
    }).join('');
}

// Click and change delegation ---------------------------------------------------------------------
async function confirmBuy(el, buy, gps) {
    if (!el.dataset.sure) { el.dataset.sure = 1; el.textContent = t('buyConfirm', money(el.dataset.price)); return; }
    el.disabled = true;
    if (await buy()) { sound('buy'); await gps(); toast(t('boughtGps'), 'success'); }
    renderTab();
}
const after = async (p, rerender = true) => { const r = await p; if (rerender && r !== null) renderTab(); return r; };
const Acts = {
    closeLayer: el => closeLayer(el.dataset.layer),
    closeDetail,
    tab: el => { S.tab = el.dataset.tab; renderNav(); renderTab(); },
    passive: () => after(call('freeroam:passive', { on: !S.fr.passive })),
    joinEvent: () => after(call('freeroam:event:join')),
    respawn: () => { closeLayer('hub'); local('freeroam:openSpawn'); },
    quick: async el => {
        const go = el.dataset.go;
        if (go === 'daily') { const r = await call('daily:list'); if (r) { closeLayer('hub'); openLayer('menu', r); } return; }
        if (go === 'gamemodes') S.tab = 'gamemodes'; else { S.tab = 'garage'; S.gsub = go === 'houses' ? 'houses' : 'vehicles'; }
        renderNav(); renderTab();
    },
    frVehicle: el => { call('freeroam:vehicle', { model: el.dataset.model }); closeLayer('hub'); },
    weapon: el => {
        const n = el.dataset.name;
        if (S.loadout.has(n)) S.loadout.delete(n); else if (S.loadout.size < S.fr.max) S.loadout.add(n); else return sound('error');
        el.classList.toggle('on', S.loadout.has(n));
        const c = $('#loadout-count'); if (c) c.textContent = `${S.loadout.size}/${S.fr.max}`;
    },
    saveLoadout: () => call('freeroam:loadout:set', { weapons: [...S.loadout] }),
    mode: el => { S.mode = S.gm.modes.find(m => m.id === el.dataset.id); openDetail(modeDetail(S.mode)); },
    queue: async el => {
        const o = {};
        $$('#mode-opts select').forEach(s => o[s.name] = Number(s.value));
        S.lastQueue = { mode: el.dataset.id, opts: o };
        const r = await call('gm:queue', S.lastQueue);
        if (r?.ok) closeLayer('hub'); else sound('error');
    },
    leaveQueue: () => call('gm:leave'),
    practice: async el => {
        const o = {};
        $$('#mode-opts select').forEach(s => o[s.name] = Number(s.value));
        const r = await call('gm:practice', { mode: el.dataset.id, opts: o });
        if (r?.ok) closeLayer('hub'); else sound('error');
    },
    editLook: () => { closeLayer('hub'); local('creator:open', {}); },
    // Buying: first click asks to confirm the price, second buys and sets the GPS to it.
    buyHouse: el => confirmBuy(el, () => call('house:buy', { id: el.dataset.id }), () => local('house:gps', { id: el.dataset.id })),
    sellHouse: el => {
        if (!el.dataset.sure) { el.dataset.sure = 1; el.textContent = t('sellConfirm', money(el.dataset.price)); return; }
        after(call('house:sell', { id: el.dataset.id }));
    },
    gpsHouse: el => { local('house:gps', { id: el.dataset.id }); toast(t('gpsSet'), 'info'); },
    partyInvite: () => call('party:invite', { target: Number($('#party-target')?.value) }),
    partyAccept: el => after(call('party:accept', { party: Number(el.dataset.id) })),
    partyLeave: () => after(call('party:leave')),
    gsub: el => { S.gsub = el.dataset.sub; renderTab(); },
    gmFilter: el => { S.gmf = el.dataset.f; renderTab(); },
    dealer: () => { closeLayer('hub'); local('garage:dealer'); },
    buyProperty: el => confirmBuy(el, () => call('garage:buyProperty', { id: el.dataset.id }), () => local('garage:gps', { id: el.dataset.id })),
    gpsGarage: el => { local('garage:gps', { id: el.dataset.id }); toast(t('gpsSet'), 'info'); },
    setDefault: el => after(call('garage:setDefault', { ppid: Number(el.dataset.id) })),
    veh: el => {
        const a = el.dataset.a, id = Number(el.dataset.id), v = S.garage.vehicles.find(x => x.id === id);
        const req = {
            mechanic: () => call('garage:mechanic', { id }),
            return: () => call('garage:return', { id }),
            claim: () => call('garage:claim', { id, instant: false }),
            claimInstant: () => call('garage:claim', { id, instant: true }),
            impound: () => call('garage:impound', { id }),
            favorite: () => call('garage:favorite', { id, on: !v.favorite }),
        }[a];
        if (a === 'mechanic' || a === 'impound') closeLayer('hub');
        return after(req(), a !== 'mechanic' && a !== 'impound');
    },
    manage: el => openDetail(manageDetail(S.garage.vehicles.find(x => x.id === Number(el.dataset.id)))),
    rename: el => after(call('garage:rename', { id: Number(el.dataset.id), label: $('#veh-name').value })),
    move: el => S.pickBay ? after(call('garage:move', { id: Number(el.dataset.id), garage: Number($('#veh-garage').value), slot: S.pickBay })) : sound('error'),
    pickBay: el => { S.pickBay = Number(el.dataset.n); $$('#veh-bays .bay').forEach(b => b.classList.toggle('sel', b === el)); sound('click'); },
    board: el => { S.lb = el.dataset.id; renderTab(); },
    setting: el => after(call('core:setting', { key: el.dataset.key, value: !el.classList.contains('on') }), false),
    toggleClass: el => el.classList.toggle('on'),
    adm: el => after(call('admin:player', {
        action: el.dataset.a, target: Number(el.dataset.id), reason: $('#adm-reason').value || undefined,
        hours: Number($('#adm-hours').value || 0), amount: Number($('#adm-amount').value || 0),
    })),
    admWorld: () => call('admin:world', { weather: $('#adm-weather').value, hour: Number($('#adm-hour').value), freeze: $('#adm-freeze').classList.contains('on') }),
    admAnnounce: () => call('admin:player', { action: 'announce', text: $('#adm-text').value }),
    admVeh: el => call('admin:vehicle', { action: el.dataset.a, model: $('#adm-model').value, target: Number($('#adm-target').value || 0) }),
    admEnd: el => after(call('admin:endMatch', { id: Number(el.dataset.id) })),
};
const Changes = {
    gfilter: el => { S.gf[el.dataset.k] = el.value; $('#vgrid').innerHTML = vehicleCards(S.garage); },
    setAccess: el => call('garage:setAccess', { ppid: Number(el.dataset.id), access: el.value }),
    moveGarage: el => {
        const g = S.garage.garages.find(x => x.id === Number(el.value));
        const v = S.garage.vehicles.find(x => x.id === Number($('[data-act=move]').dataset.id));
        $('#veh-bays').innerHTML = bayGrid(v, g);
    },
};
document.addEventListener('click', e => {
    const el = e.target.closest('[data-act]');
    if (!el || el.tagName === 'SELECT') return;
    sound('click');
    Acts[el.dataset.act]?.(el);
});
document.addEventListener('change', e => { const el = e.target.closest('[data-act]'); if (el) Changes[el.dataset.act]?.(el); });

// Generic list menu (interaction menu, choices). Items: {label, desc, right, call, local, data, items, close, check, list, idx, input}
// check: toggle row, sends data.on = !check and flips on success. list: [{label, data}] cycled with Left/Right, Enter sends the option's data.
// input: text row (value is the placeholder), Enter sends data.text.
const Menu = {
    stack: [],
    get m() { return this.stack[this.stack.length - 1]; },
    push(m) { m.sel = 0; this.stack.push(m); this.render(); },
    render() {
        const m = this.m;
        if (!m) return;
        const it = m.items[m.sel];
        const right = x => x.check !== undefined ? `<i class="check ${x.check ? 'on' : ''}"></i>`
            : x.list ? `<span class="opt right"><b data-dir="-1">‹</b>${esc(x.list[x.idx ?? 0]?.label)}<b data-dir="1">›</b></span>`
            : x.input !== undefined ? `<input class="menu-input" placeholder="${esc(x.input)}" value="${esc(x.text ?? '')}">`
            : `<span class="right">${esc(x.right ?? (x.items ? '›' : ''))}</span>`;
        const phone = !!this.stack[0].phone;
        const bar = phone ? `<div class="phone-bar"><b>${new Date().toTimeString().slice(0, 5)}</b><span>▂▄▆ 5G ▮</span></div>` : '';
        if (phone && this.stack.length === 1) {   // iFruit home screen: app grid, 3 per row
            $('#menu-panel').innerHTML = bar + `<div class="phone-apps">${m.items.map((x, i) =>
                `<div class="app ${i === m.sel ? 'sel' : ''}" data-i="${i}"><i>${esc(x.icon || '📱')}</i><span>${esc(x.label)}</span></div>`).join('')}</div>
                <div class="menu-desc">${esc(it?.desc || '')}</div>`;
            $('#menu-panel').classList.add('phone');
            return;
        }
        $('#menu-panel').innerHTML = bar + `<div class="menu-head row spread"><h3>${esc(m.title)}</h3><span class="muted small">${m.items.length ? m.sel + 1 : 0}/${m.items.length}</span></div>
            <div class="menu-items">${m.items.map((x, i) => `<div class="item ${i === m.sel ? 'sel' : ''} ${x.call || x.local || x.items ? '' : 'off'}" data-i="${i}"><span>${x.icon ? `<i class="mi">${esc(x.icon)}</i>` : ''}${esc(x.label)}</span>${right(x)}</div>`).join('')}</div>
            <div class="menu-desc">${esc(it?.desc || '')}</div>`;
        $('#menu-panel').classList.toggle('phone', phone);
        const sel = $('#menu-panel .item.sel');
        sel?.scrollIntoView({ block: 'nearest' });
        sel?.querySelector('input')?.focus();
    },
    grid() { return this.stack.length === 1 && this.stack[0].phone; },
    move(d) { const m = this.m, n = m?.items.length; if (!n) return; m.sel = (m.sel + d * (this.grid() ? 3 : 1) + n) % n; sound('hover'); this.render(); },
    cycle(d) {
        if (this.grid()) { const m = this.m; m.sel = (m.sel + d + m.items.length) % m.items.length; sound('hover'); this.render(); return true; }
        const it = this.m?.items[this.m.sel];
        if (!it?.list?.length) return false;
        it.idx = ((it.idx ?? 0) + d + it.list.length) % it.list.length;
        sound('hover');
        this.render();
        return true;
    },
    async activate(i) {
        const it = this.m?.items[i];
        if (!it) return;
        if (it.items) { sound('click'); return this.push({ title: it.label, items: it.items }); }
        if (!it.call && !it.local) return sound('error');
        sound('click');
        const data = it.list ? it.list[it.idx ?? 0]?.data
            : it.check !== undefined ? { ...it.data, on: !it.check }
            : it.input !== undefined ? { ...it.data, text: it.text ?? '' } : it.data;
        const r = it.call ? await call(it.call, data) : await local(it.local, data);
        if (r && r.items) return this.push(r);
        if (r && it.check !== undefined) { it.check = !it.check; this.render(); }
        if (r && it.close) closeLayer('menu');
        else if (!r) sound('error');
    },
    back() { sound('back'); if (this.stack.length > 1) { this.stack.pop(); this.render(); } else closeLayer('menu'); },
};
Views.menu = {
    open(d) { Menu.stack = []; Menu.push(d); },
    key(e) {
        const k = e.key;
        if (e.target.matches('input') && !['ArrowUp', 'ArrowDown', 'Enter', 'Escape'].includes(k)) return; // typing
        if (k === 'ArrowDown' || k === 'ArrowUp') { Menu.move(k === 'ArrowDown' ? 1 : -1); return true; }
        if (k === 'ArrowLeft' || k === 'ArrowRight') return Menu.cycle(k === 'ArrowRight' ? 1 : -1);
        if (k === 'Enter') { Menu.activate(Menu.m?.sel); return true; }
        if (k === 'Backspace' || k === 'Escape') { Menu.back(); return true; }
        if (k.toLowerCase() === 'm') { closeLayer('menu'); return true; }
    },
};
$('#menu-panel').addEventListener('click', e => {
    const it = e.target.closest('.item, .app');
    if (!it) return;
    Menu.m.sel = +it.dataset.i;
    if (e.target.matches('input')) return Menu.render();
    const dir = e.target.closest('[data-dir]');
    if (dir) Menu.cycle(+dir.dataset.dir); else Menu.activate(Menu.m.sel);
});
$('#menu-panel').addEventListener('input', e => { const it = Menu.m?.items[+e.target.closest('.item').dataset.i]; if (it) it.text = e.target.value; });
$('#menu-panel').addEventListener('wheel', e => Menu.move(Math.sign(e.deltaY)));

// Spawn picker: list on the right; the game camera flies over whichever point is selected --------------
Views.spawn = {
    open(d) {
        this.locked = !!d.required;
        this.points = d.points;
        this.sel = 0;
        this.render();
    },
    render() {
        const p = this.points[this.sel] || {};
        const row = (x, i) => `<div class="item ${i === this.sel ? 'sel' : ''}" data-i="${i}"><span>${x.home ? '🏠' : '📍'} ${esc(x.name)}</span><span class="right">${esc(x.desc || '')}</span></div>`;
        const homes = this.points.map((x, i) => [x, i]).filter(([x]) => x.home), spots = this.points.map((x, i) => [x, i]).filter(([x]) => !x.home);
        $('#spawn-panel').innerHTML = `<div class="menu-head row spread"><div><small>${t('brand')}</small><h3>${t('spawnTitle')}</h3></div><span class="muted small">${this.points.length}</span></div>
            <div class="menu-items">${homes.length ? `<div class="grp">${t('spawnHomes')}</div>${homes.map(([x, i]) => row(x, i)).join('')}` : ''}
                <div class="grp">${t('spawnSpots')}</div>${spots.map(([x, i]) => row(x, i)).join('')}</div>
            <div class="spawn-actions"><button class="btn" data-sact="random">🎲 ${t('spawnRandom')}</button><button class="btn primary" data-sact="go">${t('spawnGo')}</button></div>
            <div class="menu-desc">${t('spawnHint')}</div>`;
        $('#spawn-title').innerHTML = `<small>${esc(p.desc || '')}</small><b>${esc(p.name || '')}</b>`;
        $('#spawn-panel .item.sel')?.scrollIntoView({ block: 'nearest' });
    },
    select(i) {
        if (i === this.sel) return;
        this.sel = i;
        sound('hover');
        this.render();
        clearTimeout(this.ft);
        this.ft = setTimeout(() => local('freeroam:spawnFocus', { i }), 180);
    },
    async go() {
        if (this.busy) return;
        this.busy = true;
        sound('click');
        const ok = await local('freeroam:spawn', { i: this.sel });
        this.busy = false;
        if (ok) closeLayer('spawn'); else sound('error');
    },
    key(e) {
        const n = this.points.length;
        if (e.key === 'ArrowDown' || e.key === 'ArrowUp') { this.select((this.sel + (e.key === 'ArrowDown' ? 1 : n - 1)) % n); return true; }
        if (e.key === 'Enter') { this.go(); return true; }
    },
};
$('#spawn-panel').addEventListener('click', e => {
    const act = e.target.closest('[data-sact]')?.dataset.sact, V = Views.spawn;
    if (act === 'go') return V.go();
    if (act === 'random') { const spots = V.points.map((x, i) => i).filter(i => !V.points[i].home); V.select(spots[Math.floor(Math.random() * spots.length)] ?? 0); return; }
    const el = e.target.closest('[data-i]');
    if (!el) return;
    if (+el.dataset.i !== Views.spawn.sel) Views.spawn.select(+el.dataset.i); else Views.spawn.go();
});

// Dealer: list + stats; the game camera shows the preview car --------------------------------------
Views.dealer = {
    open(d) {
        this.d = d; this.cat = d.categories[0]?.id; this.q = ''; this.color = d.colors[0]?.id ?? 0; this.sort = this.sort || 'price';
        this.sel = this.list()[0] || null;
        this.render();
        if (this.sel) local('dealer:preview', { model: this.sel.model, color: this.color });
    },
    close() { $('#dealer-card').innerHTML = ''; },
    list() {
        const q = this.q.toLowerCase();
        const by = { price: (a, b) => a.price - b.price, priceDesc: (a, b) => b.price - a.price, name: (a, b) => a.label.localeCompare(b.label) }[this.sort];
        return this.d.vehicles.filter(v => q ? v.label.toLowerCase().includes(q) || v.model.includes(q) : v.category === this.cat).sort(by);
    },
    render() {
        $('#dealer-list').innerHTML = `<div class="dealer-brand"><small>${t('dealerSub')}</small><h2>${t('dealerName')}</h2></div><input id="dealer-q" placeholder="${t('search')}" value="${esc(this.q)}">
            <div class="chips">${this.d.categories.map(c => `<button class="chip ${c.id === this.cat && !this.q ? 'on' : ''}" data-cat="${esc(c.id)}">${esc(c.label)} <small>${this.d.vehicles.filter(v => v.category === c.id).length}</small></button>`).join('')}</div>
            <select id="dealer-sort">${opts([['price', t('sortPrice')], ['priceDesc', t('sortPriceDesc')], ['name', t('sortName')]], this.sort)}</select>
            <div class="scroll" id="dealer-items">${this.items()}</div>`;
        this.card();
    },
    items() {
        const cash = S.profile?.money ?? Infinity;
        return this.list().map(v => `<div class="item ${v.model === this.sel?.model ? 'sel' : ''}" data-model="${esc(v.model)}"><span>${esc(v.label)}</span><span class="right ${v.price > cash ? 'poor' : ''}">${money(v.price)}</span></div>`).join('');
    },
    card(replace) {
        const v = this.sel;
        if (!v) { $('#dealer-card').innerHTML = `<p class="muted">${t('dragRotate')}</p>`; return; }
        const st = (k, val) => `<div class="stat"><span>${t(k)}</span><div class="bar"><i style="--v:${Math.min(1, val)}"></i></div><b>${Math.round(Math.min(1, val) * 100)}</b></div>`;
        const cash = S.profile?.money ?? 0, short = v.price - cash;
        $('#dealer-card').innerHTML = replace
            ? `<h3>${t('replaceTitle')}</h3>${replace.map(r => `<div class="item" data-replace="${r.id}"><span>${esc(r.label)}</span><span class="right">${esc(r.garage)}</span></div>`).join('')}
               <button class="btn" data-dact="cancelReplace" style="margin-top:1rem">${t('cancel')}</button>`
            : `<h2>${esc(v.label)}</h2><div class="row spread"><div class="money">${money(v.price)}</div><span class="muted small">${short > 0 ? `<span class="poor">${t('needMore', money(short))}</span>` : t('afterBuy', money(cash - v.price))}</span></div>
               ${st('speed', v.stats.speed)}${st('accel', v.stats.accel)}${st('braking', v.stats.braking)}${st('handling', v.stats.handling)}
               <h4>${t('color')}</h4><div class="swatches">${this.d.colors.map(c => `<button class="swatch ${c.id === this.color ? 'sel' : ''}" style="background:${esc(c.hex)}" data-color="${c.id}" title="${esc(c.label)}"></button>`).join('')}</div>
               <div class="row"><button class="btn" data-dact="test">${t('testDrive')}</button><button class="btn primary" style="flex:1" data-dact="buy">${t('buy')}</button></div>`;
    },
    // Up/Down: previous/next car with preview; Enter buys.
    key(e) {
        if (e.target.matches('input, select') || !(e.key === 'ArrowDown' || e.key === 'ArrowUp')) return false;
        const list = this.list(), i = list.findIndex(v => v.model === this.sel?.model);
        this.sel = list[(i + (e.key === 'ArrowDown' ? 1 : -1) + list.length) % list.length] || this.sel;
        $('#dealer-items').innerHTML = this.items();
        $('#dealer-items .item.sel')?.scrollIntoView({ block: 'nearest' });
        this.card();
        if (this.sel) local('dealer:preview', { model: this.sel.model, color: this.color });
        sound('hover');
        return true;
    },
    async buy(replace) {
        const r = await call('garage:buy', { model: this.sel.model, color: this.color, replace });
        if (r?.replace) return this.card(r.replace);
        if (r?.ok) { sound('buy'); closeLayer('dealer'); } else { sound('error'); this.card(); }
    },
};
$('#dealer-list').addEventListener('change', e => {
    if (e.target.id !== 'dealer-sort') return;
    Views.dealer.sort = e.target.value;
    $('#dealer-items').innerHTML = Views.dealer.items();
});
$('#dealer-list').addEventListener('input', e => {
    if (e.target.id !== 'dealer-q') return;
    Views.dealer.q = e.target.value;
    $('#dealer-items').innerHTML = Views.dealer.items();
});
$('#dealer-list').addEventListener('click', e => {
    const D = Views.dealer, cat = e.target.closest('[data-cat]'), it = e.target.closest('[data-model]');
    if (cat) {
        D.cat = cat.dataset.cat; D.q = '';
        D.sel = D.list()[0] || D.sel;
        D.render();
        if (D.sel) local('dealer:preview', { model: D.sel.model, color: D.color });
    }
    if (it) {
        D.sel = D.d.vehicles.find(v => v.model === it.dataset.model);
        $$('#dealer-items .item').forEach(x => x.classList.toggle('sel', x === it));
        D.card();
        local('dealer:preview', { model: D.sel.model, color: D.color });
    }
});
$('#dealer-card').addEventListener('click', async e => {
    const D = Views.dealer, sw = e.target.closest('[data-color]'), act = e.target.closest('[data-dact]')?.dataset.dact, rep = e.target.closest('[data-replace]');
    if (sw) { D.color = Number(sw.dataset.color); D.card(); local('dealer:preview', { model: D.sel.model, color: D.color }); }
    if (rep) D.buy(Number(rep.dataset.replace));
    if (act === 'buy') D.buy();
    if (act === 'cancelReplace') D.card();
    if (act === 'test' && await call('garage:testdrive', { model: D.sel.model })) closeLayer('dealer');
});
{
    let drag = null, pending = 0, queued = false;
    const zone = $('#drag-zone');
    zone.addEventListener('mousedown', e => { drag = e.clientX; });
    document.addEventListener('mouseup', () => { drag = null; });
    document.addEventListener('mousemove', e => {
        if (drag === null) return;
        pending += e.clientX - drag;
        drag = e.clientX;
        if (queued) return;
        queued = true;
        setTimeout(() => { local(isOpen('creator') ? 'creator:rotate' : 'dealer:rotate', { dx: pending }); pending = 0; queued = false; }, 33);
    });
    $('#cr-drag').addEventListener('mousedown', e => { drag = e.clientX; });
    document.addEventListener('wheel', e => {
        if (isOpen('dealer') && e.target.closest('#drag-zone')) local('dealer:zoom', { d: Math.sign(e.deltaY) });
    }, { passive: true });
}

// Mod shop: categories -> options; selection previews, Enter/click buys -----------------------------
Views.modshop = {
    open(d) { this.d = d; this.cat = null; this.sel = 0; this.render(); },
    update(d) { Object.assign(this.d, d); this.render(); },
    options() { return this.cat === null ? this.d.categories : this.d.categories[this.cat].options; },
    render() {
        const inCat = this.cat !== null, list = this.options(), c = inCat && this.d.categories[this.cat];
        let lastGroup = null;
        $('#modshop-panel').innerHTML = `<div class="lsc-banner"><small>${t('modshopSub')}</small><b>${t('modshop')}</b></div>
            <div class="menu-head row spread"><h3>${esc(inCat ? c.label : t('modshopCats'))} <small class="muted">${this.sel + 1}/${list.length}</small></h3><span class="money small">${money(S.profile?.money)}</span></div>
            <div class="menu-items">${list.map((x, i) => {
                const owned = inCat && JSON.stringify(this.d.current[c.id]) === JSON.stringify(x.value);
                const head = !inCat && x.group && x.group !== lastGroup ? `<div class="grp">${esc(x.group)}</div>` : '';
                lastGroup = x.group;
                const sw = x.hex ? `<i class="sw" style="background:${esc(x.hex)}"></i>` : '';
                const now = !inCat && x.options?.find(o => JSON.stringify(o.value) === JSON.stringify(this.d.current[x.id]));
                const poor = inCat && !owned && x.price > (S.profile?.money ?? Infinity);
                return `${head}<div class="item ${i === this.sel ? 'sel' : ''} ${owned ? 'owned' : ''}" data-i="${i}"><span>${sw}${esc(x.label)}</span><span class="right ${poor ? 'poor' : ''}">${inCat ? (owned ? '✔ ' + t('installed') : x.price ? money(x.price) : t('free')) : `${now ? esc(now.label) + ' ' : ''}›`}</span></div>`;
            }).join('')}</div>
            <div class="menu-desc">${t('modshopHint')}</div>`;
        $('#modshop-panel .item.sel')?.scrollIntoView({ block: 'nearest' });
    },
    preview() { if (this.cat !== null) local('modshop:preview', { cat: this.d.categories[this.cat].id, value: this.options()[this.sel].value }); },
    async activate() {
        if (this.cat === null) { this.cat = this.sel; this.sel = 0; this.render(); return this.preview(); }
        const c = this.d.categories[this.cat], o = this.options()[this.sel];
        const r = await local('modshop:buy', { cat: c.id, value: o.value });
        if (r?.ok) { sound('buy'); this.d.current = r.current; this.render(); } else sound('error');
    },
    back() {
        sound('back');
        if (this.cat === null) return closeLayer('modshop');
        this.sel = this.cat; this.cat = null; this.render();
        local('modshop:preview', { reset: true });
    },
    key(e) {
        const n = this.options().length;
        if (e.key === 'ArrowDown' || e.key === 'ArrowUp') { this.sel = (this.sel + (e.key === 'ArrowDown' ? 1 : n - 1)) % n; sound('hover'); this.render(); this.preview(); return true; }
        if (e.key === 'Enter') { this.activate(); return true; }
        if (e.key === 'Backspace' || e.key === 'Escape') { this.back(); return true; }
    },
};
$('#modshop-panel').addEventListener('click', e => {
    const it = e.target.closest('.item');
    if (!it) return;
    Views.modshop.sel = +it.dataset.i;
    if (Views.modshop.cat !== null) Views.modshop.preview();
    Views.modshop.activate();
});

// Results -----------------------------------------------------------------------------------------
Views.results = {
    open(d) {
        const me = d.players.find(p => p.id === S.profile?.id) || {};
        const p = S.profile || { xp: 0, xpCur: 0, xpNext: 1 };
        const range = Math.max(1, p.xpNext - p.xpCur);
        const from = Math.max(0, (p.xp - (me.xp || 0) - p.xpCur) / range), to = Math.min(1, (p.xp - p.xpCur) / range);
        const banner = d.winner == null ? ['', t('draw')] : me.won ? ['win', t('victory')] : ['lose', t('defeat')];
        const cols = d.columns || [['kills', t('kills')], ['deaths', t('deaths')], ['score', t('score')]];
        $('#results-panel').innerHTML = `<div class="banner ${banner[0]}">${esc(d.banner || banner[1])}</div>
            <div class="sub">${esc(d.mode)} · ${esc(d.map)}${d.winnerLabel ? ` · ${esc(d.winnerLabel)}` : ''}${d.mvp ? ` · ${t('mvp')}: <b>${esc(d.mvp)}</b>` : ''}</div>
            <table><tr><th>${t('player')}</th>${d.players.some(x => x.team) ? `<th>${t('team')}</th>` : ''}${cols.map(c => `<th>${esc(c[1])}</th>`).join('')}<th>${t('xp')}</th><th>${t('money')}</th></tr>
            ${d.players.map(x => `<tr class="${x.id === me.id ? 'me' : ''}"><td>${esc(x.name)}</td>${d.players.some(y => y.team) ? `<td>${esc(x.teamLabel || x.team || '')}</td>` : ''}${cols.map(c => `<td>${esc(x[c[0]] ?? 0)}</td>`).join('')}<td>+${x.xp}</td><td class="good">${money(x.money)}</td></tr>`).join('')}</table>
            <div class="xpline"><div class="row spread small"><span>${t('level', p.level)}</span><span>+${me.xp || 0} ${t('xp')}</span></div><div class="bar"><i id="res-xp" style="--v:${from}"></i></div></div>
            <div class="row" style="justify-content:center;margin-top:2rem"><button class="btn" data-ract="back">${t('backFreeroam')}</button><button class="btn primary" data-ract="again">${t('playAgain')}</button></div>`;
        this.mode = d.modeId;
        setTimeout(() => $('#res-xp')?.style.setProperty('--v', to), 400);
    },
};
$('#results-panel').addEventListener('click', e => {
    const a = e.target.closest('[data-ract]')?.dataset.ract;
    if (!a) return;
    sound('click');
    closeLayer('results');
    if (a === 'again') call('gm:queue', S.lastQueue?.mode === Views.results.mode ? S.lastQueue : { mode: Views.results.mode, opts: {} });
});

// HUD: {title, time, stopwatch, scores[], objective, bars[], info[], alert} -------------------------
const Hud = {
    timer: null,
    set(d) {
        clearInterval(this.timer);
        const el = $('#hud');
        if (!d || S.profile?.settings?.hud === false) { el.classList.remove('show'); return; }
        const at = Date.now();
        const timeText = () => d.time != null ? clock(d.time - (Date.now() - at) / 1000)
            : d.stopwatch != null ? ((d.stopwatch + Date.now() - at) / 1000).toFixed(1) : '';
        const scores = (d.scores || []).map(s => `<div class="hud-score"><b style="color:${esc(s.color || '#fff')}">${esc(s.value)}</b><span>${esc(s.label)}</span></div>`);
        const mid = Math.ceil(scores.length / 2);
        el.innerHTML = `<div class="hud-box">${scores.slice(0, mid).join('')}<div><div class="hud-title">${esc(d.title || '')}</div><div class="hud-time" id="hud-time">${timeText()}</div></div>${scores.slice(mid).join('')}</div>
            ${d.objective ? `<div class="hud-obj">${esc(d.objective)}</div>` : ''}
            ${d.info?.length ? `<div class="hud-info hud-obj">${d.info.map(i => `<span>${esc(i.label)} <b>${esc(i.value)}</b></span>`).join('')}</div>` : ''}
            ${d.bars?.length ? `<div class="hud-bars hud-obj">${d.bars.map(b => `<label><span>${esc(b.label)}</span><span>${esc(b.text ?? `${b.value}/${b.max}`)}</span></label>
                <div class="bar"><i style="--v:${Math.min(1, b.value / Math.max(1, b.max))};background:${esc(b.color || 'var(--accent)')}"></i></div>`).join('')}</div>` : ''}
            ${d.alert ? `<div class="hud-alert">${esc(d.alert)}</div>` : ''}`;
        el.classList.add('show');
        if (d.time != null || d.stopwatch != null) this.timer = setInterval(() => { const x = $('#hud-time'); if (x) x.textContent = timeText(); }, d.stopwatch != null ? 100 : 1000);
    },
};

// Scoreboard and queue pill ------------------------------------------------------------------------
function scoreboard(d) {
    const el = $('#scoreboard');
    if (!d) return el.classList.remove('show');
    el.innerHTML = `<div class="row spread" style="margin-bottom:.5rem"><h3>${t('scoreboard', d.players.length, d.max)}</h3></div>
        <table><tr><th>ID</th><th>${t('player')}</th><th>${t('level', '')}</th><th>${t('activity')}</th><th>${t('ping')}</th></tr>
        ${d.players.map(p => `<tr class="${p.id === S.profile?.id ? 'me' : ''}"><td>${p.id}</td><td>${esc(p.name)}</td><td><span class="rk-mini">${p.level}</span></td><td class="muted">${esc(p.activity || '')}${p.team ? ` · ${esc(p.team)}` : ''}</td><td>${p.ping}</td></tr>`).join('')}</table>`;
    el.classList.add('show');
}

let queueTimer = null;
function queuePill(d) {
    clearInterval(queueTimer);
    const el = $('#queue');
    if (!d) return el.classList.remove('show');
    const at = Date.now();
    const text = () => d.state === 'countdown' ? t('queueCountdown', Math.max(0, Math.ceil(d.countdown - (Date.now() - at) / 1000)))
        : d.state === 'running' ? t('queueRunning') : `${t('queueWaiting', d.count, d.min)} · ${clock(d.waited + (Date.now() - at) / 1000)}`;
    el.innerHTML = `<b>${esc(d.name)}</b><span id="queue-text">${text()}</span><span class="muted small">${t('openHubHint')}</span><button class="btn danger" data-act="leaveQueue">${t('leaveQueue')}</button>`;
    el.classList.add('show');
    queueTimer = setInterval(() => { const x = $('#queue-text'); if (x) x.textContent = text(); }, 1000);
}

// Rank bar, rank-up shard, cash popup -----------------------------------------------------------------
let rankTimer = null;
function rankBar(old, p) {
    const el = $('#rankbar');
    const range = Math.max(1, p.xpNext - p.xpCur);
    const to = Math.min(1, (p.xp - p.xpCur) / range);
    const from = p.level > old.level ? 0 : Math.max(0, Math.min(1, (old.xp - p.xpCur) / range));
    el.innerHTML = `<span class="rk-badge">${p.level}</span><div class="rk-track"><i style="--v:${from}"></i><span class="rk-gain">+${(p.xp - old.xp).toLocaleString()} ${t('xp')}</span></div><span class="rk-badge next">${p.level + 1}</span>`;
    el.classList.add('show');
    setTimeout(() => el.querySelector('i')?.style.setProperty('--v', to), 80);
    clearTimeout(rankTimer);
    rankTimer = setTimeout(() => el.classList.remove('show'), 5000);
}

let cashTimer = null;
// GTA Online top-right money: cash (green), bank below, and the change. old = null just shows the balances (Z key).
function cashPop(old, p) {
    const el = $('#cash'), d = old ? p.money - old.money : 0;
    el.innerHTML = `<b>${money(p.cash ?? p.money)}</b><small>${t('bankShort')} ${money(p.bank ?? 0)}</small>${d ? `<span class="${d > 0 ? 'good' : 'bad'}">${d > 0 ? '+' : '-'}${money(Math.abs(d))}</span>` : ''}`;
    el.classList.add('show');
    clearTimeout(cashTimer);
    cashTimer = setTimeout(() => el.classList.remove('show'), 4500);
}

let shardTimer = null;
function shard(title, big, sub) {
    const el = $('#shard');
    el.innerHTML = `<div class="shard-band"><small>${esc(title)}</small><b>${esc(big)}</b>${sub ? `<span>${esc(sub)}</span>` : ''}</div>`;
    el.classList.remove('show');
    void el.offsetWidth;
    el.classList.add('show');
    clearTimeout(shardTimer);
    shardTimer = setTimeout(() => el.classList.remove('show'), 4500);
}

// Drift chain popup (Forza style): {chain, mult, grade, angle, fill} live, {banked, label, grade}, {lost, label}, false = hide.
let driftTimer = null;
function drift(d) {
    const el = $('#drift');
    clearTimeout(driftTimer);
    if (!d) { el.className = ''; return; }
    if (d.banked != null || d.lost) {
        el.className = `show ${d.lost ? 'lost' : 'banked'}`;
        el.innerHTML = `<small>${esc(d.lost ? '' : d.grade)}</small><b>${d.lost ? esc(d.label) : `+${d.banked.toLocaleString()}`}</b>${d.lost ? '' : `<span>${esc(d.label)}</span>`}`;
        driftTimer = setTimeout(() => el.className = '', 1800);
        return;
    }
    el.className = 'show live';
    el.innerHTML = `<small>${esc(d.grade)}</small><b>${d.chain.toLocaleString()}</b>
        <span><i>x${d.mult.toFixed(1)}</i> ${d.angle}°</span><div class="drift-bar"><i style="--v:${1 - d.fill}"></i></div>`;
}

// Character creator ------------------------------------------------------------------------------------
const FATHERS = [...Array(21).keys(), 42, 43, 44];
const MOTHERS = [...Array(21).keys()].map(i => i + 21).concat([45]);
const FEATURES = ['Nose width', 'Nose peak height', 'Nose peak length', 'Nose bone height', 'Nose peak lowering', 'Nose bone twist',
    'Brow height', 'Brow depth', 'Cheekbone height', 'Cheekbone width', 'Cheek width', 'Eye opening', 'Lip thickness',
    'Jaw width', 'Jaw depth', 'Chin height', 'Chin depth', 'Chin width', 'Chin cleft', 'Neck thickness'];
const EYES = ['Green', 'Emerald', 'Light blue', 'Ocean blue', 'Light brown', 'Dark brown', 'Hazel', 'Dark gray', 'Light gray', 'Pink',
    'Yellow', 'Purple', 'Blackout', 'Shades of gray', 'Tequila sunrise', 'Atomic', 'Warp', 'ECola', 'Space ranger', 'Ying yang',
    'Bullseye', 'Lizard', 'Dragon', 'Extra terrestrial', 'Goat', 'Smiley', 'Possessed', 'Demon', 'Infected', 'Alien', 'Undead', 'Zombie'];
// [overlay index, label, palette, male only]
const OVERLAYS = [[2, 'Eyebrows', 'hair'], [1, 'Facial hair', 'hair', true], [10, 'Chest hair', 'hair', true], [0, 'Blemishes'], [3, 'Ageing'],
    [6, 'Complexion'], [7, 'Sun damage'], [9, 'Freckles'], [4, 'Makeup'], [5, 'Blush', 'makeup'], [8, 'Lipstick', 'makeup']];
const CLOTHES = [[11, 'Tops'], [8, 'Undershirt'], [3, 'Arms / gloves'], [4, 'Legs'], [6, 'Shoes'], [7, 'Accessories'], [1, 'Mask'], [5, 'Bag']];
const PROPS = [[0, 'Hat'], [1, 'Glasses'], [2, 'Earrings'], [6, 'Watch'], [7, 'Bracelet']];
const CR_TABS = { identity: 'Identity', heritage: 'Heritage', features: 'Features', looks: 'Appearance', hair: 'Hair', apparel: 'Apparel' };
const getPath = (o, p) => p.split('.').reduce((x, k) => x?.[k], o);
function setPath(o, p, v) {
    const ks = p.split('.');
    let x = o;
    for (const k of ks.slice(0, -1)) { if (x[k] == null) x[k] = {}; x = x[k]; }
    x[ks[ks.length - 1]] = v;
}

Views.creator = {
    locked: true,
    open(d) {
        this.a = d.appearance;
        this.a.overlays = this.a.overlays || {}; this.a.clothes = this.a.clothes || {}; this.a.props = this.a.props || {};
        this.L = d.limits;
        this.P = d.palettes || { hair: [], makeup: [] };
        this.first = d.first;
        this.tabs = d.tabs || (d.first ? ['identity', 'heritage', 'features', 'looks', 'hair', 'apparel'] : ['heritage', 'features', 'looks', 'hair', 'apparel']);
        this.tab = this.tabs[0];
        this.fn = this.fn || ''; this.ln = this.ln || '';
        this.render();
        this.camFor();
    },
    camFor() { local('creator:cam', { mode: this.tab === 'apparel' ? 'body' : 'face' }); },
    slider(path, label, min, max, step, fmt) {
        const v = getPath(this.a, path) ?? min;
        return `<label class="ctl"><span>${esc(label)}</span><b>${fmt ? fmt(v) : v}</b>
            <input type="range" data-path="${path}" data-fmt="${fmt ? fmt.kind || '' : ''}" min="${min}" max="${max}" step="${step}" value="${v}" ${max <= min ? 'disabled' : ''}></label>`;
    },
    list(path, label, n, names, none) {
        const min = none ? -1 : 0;
        return this.slider(path, label, min, Math.max(min, n - 1), 1, v => v < 0 ? t('none') : names ? (names[v] ?? v + 1) : `${v + 1} / ${n}`);
    },
    swatches(path, label, pal) {
        const v = getPath(this.a, path) ?? 0;
        return `<div class="ctl"><span>${esc(label)}</span><div class="swatches small">${pal.map((h, i) =>
            `<button class="swatch ${i === v ? 'sel' : ''}" style="background:${h}" data-path="${path}" data-v="${i}"></button>`).join('')}</div></div>`;
    },
    body() {
        const a = this.a, L = this.L;
        if (this.tab === 'identity') return `
            <div class="ctl"><span>${t('sex')}</span><div class="row"><button class="chip ${a.sex === 'm' ? 'on' : ''}" data-cact="sex" data-v="m">${t('male')}</button><button class="chip ${a.sex === 'f' ? 'on' : ''}" data-cact="sex" data-v="f">${t('female')}</button></div></div>
            <label class="ctl"><span>${t('firstName')}</span><input id="cr-fn" maxlength="14" value="${esc(this.fn)}" placeholder="${t('firstName')}"></label>
            <label class="ctl"><span>${t('lastName')}</span><input id="cr-ln" maxlength="14" value="${esc(this.ln)}" placeholder="${t('lastName')}"></label>
            <p class="muted small">${t('nameRules')}</p>`;
        if (this.tab === 'heritage') {
            const mi = Math.max(0, MOTHERS.indexOf(a.mother)), fi = Math.max(0, FATHERS.indexOf(a.father));
            return `<label class="ctl"><span>${t('mother')}</span><b>${mi + 1} / ${MOTHERS.length}</b><input type="range" data-pick="mother" min="0" max="${MOTHERS.length - 1}" step="1" value="${mi}"></label>
                <label class="ctl"><span>${t('father')}</span><b>${fi + 1} / ${FATHERS.length}</b><input type="range" data-pick="father" min="0" max="${FATHERS.length - 1}" step="1" value="${fi}"></label>
                ${this.slider('shape', t('resemblance'), 0, 1, 0.01, Object.assign(v => `${Math.round((1 - v) * 100)}% ${t('mother')} · ${Math.round(v * 100)}% ${t('father')}`, { kind: 'mix' }))}
                ${this.slider('skin', t('skinTone'), 0, 1, 0.01, Object.assign(v => `${Math.round(v * 100)}%`, { kind: 'pct' }))}
                ${this.list('eyes', t('eyeColor'), 32, EYES)}`;
        }
        if (this.tab === 'features') return FEATURES.map((f, i) => this.slider('face.' + i, f, -1, 1, 0.05, Object.assign(v => Math.round(v * 100), { kind: 'signed' }))).join('');
        if (this.tab === 'looks') return OVERLAYS.filter(o => !o[3] || a.sex === 'm').map(([i, label, pal]) => {
            const o = a.overlays[i] || {};
            const on = o.v != null && o.v !== 255;
            return `<div class="grpbox"><h4>${esc(label)}</h4>
                <label class="ctl"><span>${t('style')}</span><b>${on ? `${o.v + 1} / ${L.overlays[i] || 1}` : t('none')}</b>
                    <input type="range" data-ov="${i}" min="-1" max="${(L.overlays[i] || 1) - 1}" step="1" value="${on ? o.v : -1}"></label>
                ${on ? this.slider(`overlays.${i}.o`, t('opacity'), 0, 1, 0.05, Object.assign(v => Math.round(v * 100) + '%', { kind: 'pct' })) : ''}
                ${pal && on ? this.swatches(`overlays.${i}.c`, t('color'), this.P[pal]) : ''}</div>`;
        }).join('');
        if (this.tab === 'hair') return `${this.list('hair.style', t('hairStyle'), L.hair)}
            ${this.swatches('hair.color', t('hairColor'), this.P.hair)}${this.swatches('hair.hl', t('highlight'), this.P.hair)}`;
        if (this.tab === 'apparel') return CLOTHES.map(([c, label]) => {
            const l = L.clothes[c] || { d: 1, t: 1 };
            return `<div class="grpbox"><h4>${esc(label)}</h4>${this.list(`clothes.${c}.d`, t('style'), l.d)}${l.t > 1 ? this.list(`clothes.${c}.t`, t('texture'), l.t) : ''}</div>`;
        }).join('') + PROPS.map(([p, label]) => {
            const l = L.props[p] || { d: 0, t: 0 };
            const cur = a.props[p]?.d ?? -1;
            return `<div class="grpbox"><h4>${esc(label)}</h4>${this.list(`props.${p}.d`, t('style'), l.d, null, true)}${cur >= 0 && l.t > 1 ? this.list(`props.${p}.t`, t('texture'), l.t) : ''}</div>`;
        }).join('');
        return '';
    },
    render() {
        const scroll = $('#cr-body')?.scrollTop || 0;
        $('#creator-panel').innerHTML = `<div class="cr-head"><small>${this.first ? t('crNew') : t('crEdit')}</small><h2>${esc(CR_TABS[this.tab])}</h2></div>
            <div class="cr-tabs">${this.tabs.map(x => `<button class="chip ${x === this.tab ? 'on' : ''}" data-cact="tab" data-v="${x}">${esc(CR_TABS[x])}</button>`).join('')}</div>
            <div class="cr-body" id="cr-body">${this.body()}</div>
            <div class="cr-foot"><button data-cact="random">🎲 ${t('randomize')}</button>${this.first ? '' : `<button data-cact="cancel">${t('cancel')}</button>`}<button class="btn primary" data-cact="save">${this.first ? t('crFinish') : t('save')}</button></div>`;
        $('#cr-body').scrollTop = scroll;
    },
    push() {
        clearTimeout(this.pt);
        this.pt = setTimeout(async () => {
            const r = await local('creator:set', { appearance: this.a });
            if (r?.limits && JSON.stringify(r.limits) !== JSON.stringify(this.L)) {
                this.L = r.limits;
                if (this.dragging) this.dirty = true; else this.render();
            }
        }, 50);
    },
    random() {
        const a = this.a, r = n => Math.floor(Math.random() * n), L = this.L;
        a.mother = MOTHERS[r(MOTHERS.length)]; a.father = FATHERS[r(FATHERS.length)];
        a.shape = a.sex === 'm' ? 0.5 + Math.random() * 0.5 : Math.random() * 0.5; a.skin = Math.random();
        a.face = a.face.map(() => Math.round((Math.random() - 0.5) * 0.8 * 20) / 20);
        a.eyes = r(8);
        const hc = r(Math.min(20, this.P.hair.length || 1));
        a.hair = { style: r(Math.max(1, Math.min(L.hair, 30))), color: hc, hl: hc };
        a.overlays['2'] = { v: r(Math.max(1, L.overlays['2'] || 1)), o: 0.8, c: hc };
        if (a.sex === 'm') a.overlays['1'] = Math.random() < 0.6 ? { v: r(Math.max(1, L.overlays['1'] || 1)), o: 0.9, c: hc } : { v: 255, o: 0, c: 0 };
        this.render();
        this.push();
    },
    async save() {
        const fn = ($('#cr-fn')?.value ?? this.fn).trim(), ln = ($('#cr-ln')?.value ?? this.ln).trim();
        this.fn = fn; this.ln = ln;
        const ok = s => /^[A-Za-z][A-Za-z'-]{1,13}$/.test(s);
        if (this.first && (!ok(fn) || !ok(ln))) {
            this.tab = 'identity'; this.render(); this.camFor();
            toast(t('nameRules'), 'error');
            return sound('error');
        }
        const r = await local('creator:save', { first: fn, last: ln, appearance: this.a });
        if (r?.ok) { sound('buy'); this.fn = this.ln = ''; closeLayer('creator'); } else sound('error');
    },
};
const CR_FMT = {
    mix: v => `${Math.round((1 - v) * 100)}% ${t('mother')} · ${Math.round(v * 100)}% ${t('father')}`,
    pct: v => Math.round(v * 100) + '%',
    signed: v => Math.round(v * 100),
};
$('#creator-panel').addEventListener('input', e => {
    const C = Views.creator, el = e.target;
    if (el.id === 'cr-fn') { C.fn = el.value; return; }
    if (el.id === 'cr-ln') { C.ln = el.value; return; }
    const v = Number(el.value), lab = el.closest('.ctl')?.querySelector('b');
    if (el.dataset.pick) {
        C.a[el.dataset.pick] = (el.dataset.pick === 'mother' ? MOTHERS : FATHERS)[v];
        if (lab) lab.textContent = `${v + 1} / ${Number(el.max) + 1}`;
    } else if (el.dataset.ov) {
        const i = el.dataset.ov, o = C.a.overlays[i] || { v: 255, o: 1, c: 0 };
        const wasNone = o.v === 255;
        o.v = v < 0 ? 255 : v;
        if (wasNone && o.v !== 255 && !o.o) o.o = 1;
        C.a.overlays[i] = o;
        if (wasNone !== (o.v === 255)) C.dirty = true;
        if (lab) lab.textContent = v < 0 ? t('none') : `${v + 1} / ${Number(el.max) + 1}`;
    } else if (el.dataset.path) {
        const path = el.dataset.path;
        setPath(C.a, path, v);
        if (/\.d$/.test(path)) { setPath(C.a, path.replace(/d$/, 't'), 0); C.dirty = true; }
        if (lab) {
            const fmt = CR_FMT[el.dataset.fmt];
            lab.textContent = fmt ? fmt(v) : v < 0 ? t('none') : path === 'eyes' ? EYES[v] : `${v + 1} / ${Number(el.max) + 1}`;
        }
    }
    if (!C.dragging && C.dirty) { C.dirty = false; C.render(); }
    C.push();
});
$('#creator-panel').addEventListener('pointerdown', e => { if (e.target.type === 'range') Views.creator.dragging = true; });
document.addEventListener('pointerup', () => {
    const C = Views.creator;
    if (!C.dragging) return;
    C.dragging = false;
    if (C.dirty) { C.dirty = false; C.render(); }
});
$('#creator-panel').addEventListener('click', async e => {
    const C = Views.creator, sw = e.target.closest('.swatch[data-path]'), b = e.target.closest('[data-cact]');
    if (sw) { setPath(C.a, sw.dataset.path, Number(sw.dataset.v)); sound('click'); C.render(); C.push(); return; }
    if (!b) return;
    sound('click');
    const a = b.dataset.cact;
    if (a === 'tab') { C.tab = b.dataset.v; C.render(); C.camFor(); }
    if (a === 'sex' && b.dataset.v !== C.a.sex) {
        const d = await local('creator:default', { sex: b.dataset.v });
        if (d) { C.a = d; C.render(); C.push(); }
    }
    if (a === 'random') C.random();
    if (a === 'save') C.save();
    if (a === 'cancel' && await local('creator:cancel')) closeLayer('creator');
});
$('#creator-cams').addEventListener('click', e => {
    const b = e.target.closest('[data-mode]');
    if (b) { sound('click'); local('creator:cam', { mode: b.dataset.mode }); }
});

// Boot ---------------------------------------------------------------------------------------------
post('ready').then(cfg => {
    if (!cfg) return;
    STR = cfg.strings || {};
    S.keys = cfg.keys || {};
    S.mapImage = cfg.mapImage;
    if (cfg.accent) document.documentElement.style.setProperty('--accent', cfg.accent);
    $('#brand').textContent = t('brand');
});
