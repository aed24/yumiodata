<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Yumio admin</title>
<style>
@font-face{font-family:Gabarito;src:url(/fonts/Gabarito-400.ttf);font-weight:400}
@font-face{font-family:Gabarito;src:url(/fonts/Gabarito-600.ttf);font-weight:600}
@font-face{font-family:Gabarito;src:url(/fonts/Gabarito-800.ttf);font-weight:800}
:root{--cobalt:#1d3fbb;--ink:#14204a;--muted:#5a6488;--line:#d7def2;--wash:#eff3fc;--tomato:#c7331f;--butter:#ffd65a}
*{box-sizing:border-box}
body{margin:0;font:16px/1.4 Gabarito,system-ui,sans-serif;color:var(--ink);background:#fff}
h1{font-size:34px;line-height:1.05;font-weight:800;letter-spacing:-.02em;margin:0 0 22px}
h2{font-size:21px;font-weight:600;margin:34px 0 8px}
button,input,select{font:inherit;color:inherit}
:focus-visible{outline:3px solid var(--butter);outline-offset:2px;box-shadow:0 0 0 2px var(--ink)}
.shell{display:grid;grid-template-columns:200px 1fr;min-height:100vh}
nav{background:var(--cobalt);padding:24px 12px;position:sticky;top:0;height:100vh;display:flex;flex-direction:column;gap:2px}
nav strong{color:var(--butter);font-size:28px;font-weight:800;padding:0 12px 18px}
nav button{background:none;border:0;color:#fff;text-align:left;padding:10px 12px;border-radius:10px;cursor:pointer}
nav button:hover{background:rgba(255,255,255,.13)}
nav button[aria-current]{background:#fff;color:var(--cobalt);font-weight:600}
nav .out{margin-top:auto}
main{padding:30px 36px 60px;min-width:0;max-width:1240px}
.scroll{overflow-x:auto}
table{border-collapse:collapse;width:100%}
th,td{text-align:left;padding:10px 16px 10px 0;border-bottom:1px solid var(--line);vertical-align:middle}
th{color:var(--muted);font-weight:400;font-size:14px;border-bottom:2px solid var(--cobalt);white-space:nowrap}
.num{text-align:right;font-variant-numeric:tabular-nums}
.btn{background:var(--cobalt);color:#fff;border:1.5px solid var(--cobalt);border-radius:10px;padding:8px 15px;font-weight:600;cursor:pointer;white-space:nowrap}
.btn:hover{background:#16329a}.btn:disabled{opacity:.5;cursor:default}
.btn.line{background:#fff;color:var(--cobalt)}.btn.line:hover{background:var(--wash)}
.btn.bad{background:#fff;color:var(--tomato);border-color:var(--tomato)}.btn.bad:hover{background:#fdf0ed}
.row{display:flex;gap:10px;align-items:center;flex-wrap:wrap}
.head{display:flex;justify-content:space-between;align-items:start;gap:16px;flex-wrap:wrap}
.muted{color:var(--muted)}
.chip{display:inline-block;padding:3px 10px;border-radius:8px;font-size:14px;font-weight:600;background:#dce5fd;color:var(--cobalt);white-space:nowrap}
.chip.good{background:#ddf0dc;color:#1c5c2b}.chip.off{background:#fbe0db;color:#8f2113}.chip.wait{background:#ffedb8;color:#5e4600}
label{display:block;font-size:14px;color:var(--muted)}
input,select{display:block;width:100%;margin-top:4px;padding:9px 11px;border:1.5px solid #8a95bc;border-radius:10px;background:#fff;color:var(--ink);font-size:16px}
input[type=checkbox]{display:inline;width:18px;height:18px;margin:0 8px 0 0;vertical-align:-3px}
.stock{width:96px;margin:0 0 0 auto;text-align:right}
dialog{border:0;border-top:6px solid var(--cobalt);border-radius:6px 6px 16px 16px;padding:24px;width:min(440px,92vw);color:var(--ink)}
dialog::backdrop{background:rgba(20,32,74,.45)}
dialog form{display:grid;gap:14px}dialog h2{margin:0}
.error{color:var(--tomato);min-height:1.4em;margin:0}
.recipe{display:grid;grid-template-columns:minmax(0,1fr) auto;gap:6px 24px;padding:18px 0;border-bottom:1px solid var(--line)}
.recipe h3{margin:0;font-size:20px;font-weight:600}.recipe ul{margin:8px 0 0;padding-left:20px;columns:2;max-width:640px}
.recipe video{max-height:260px;border-radius:12px;margin-top:10px}
.kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px 28px;margin:22px 0 8px}
.kpi b{display:block;font-size:29px;line-height:1.15;font-weight:600;letter-spacing:-.01em}.kpi small{font-size:14px;color:var(--muted)}
.charts{display:grid;grid-template-columns:minmax(0,3fr) minmax(0,2fr);gap:0 44px}
.chart{position:relative}.chart svg{display:block;width:100%;height:auto;overflow:visible}.chart text{font:13px Gabarito,sans-serif;fill:var(--muted)}.chart text.v{fill:var(--ink)}
.tip{position:absolute;pointer-events:none;background:var(--ink);color:#fff;border-radius:8px;padding:6px 10px;font-size:14px;white-space:nowrap;transform:translate(-50%,-115%)}
summary{cursor:pointer;color:var(--cobalt);margin-top:8px;width:max-content}
.now{background:var(--butter);border-radius:14px;padding:16px 20px;font-size:19px;font-weight:600}
#toast{position:fixed;left:50%;bottom:26px;transform:translateX(-50%);background:var(--ink);color:#fff;padding:12px 20px;border-radius:12px}
.login{min-height:100vh;display:grid;place-items:center;background:var(--butter)}
.login form{background:#fff;border-top:6px solid var(--cobalt);padding:30px;width:min(380px,92vw);display:grid;gap:14px;border-radius:6px 6px 18px 18px}
.login h1{margin:0 0 4px;color:var(--cobalt)}
@media(max-width:1000px){.charts{grid-template-columns:minmax(0,1fr)}.kpis{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:760px){.shell{grid-template-columns:minmax(0,1fr)}nav{position:static;height:auto;flex-direction:row;overflow-x:auto;padding:10px}nav strong{padding:4px 10px}nav .out{margin:0}main{padding:22px 18px}.recipe{grid-template-columns:1fr}.recipe ul{columns:1}}
</style>
</head>
<body>
<div id="app"></div><div id="toast" role="status" hidden></div>
<script>
'use strict';
const $ = (s, r = document) => r.querySelector(s);
const esc = v => String(v ?? '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const money = v => Number(v).toLocaleString('en', {minimumFractionDigits: 2, maximumFractionDigits: 2}) + ' TRY';
const time = v => new Date(v).toLocaleString('en-GB', {day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit'});
const STATUS = {PENDING_PAYMENT:['Waiting for payment','wait'],CONFIRMED:['Confirmed',''],PICKING:['Being packed',''],OUT_FOR_DELIVERY:['On the way',''],DELIVERED:['Delivered','good'],CANCELLED:['Cancelled','off'],EXPIRED:['Expired','off'],
  DRAFT:['Draft',''],PENDING_REVIEW:['Waiting for review','wait'],APPROVED:['Published','good'],REJECTED:['Rejected','off'],CAPTURED:['Paid','good'],REFUNDED:['Refunded','off'],AUTHORIZED:['Authorized','wait'],FAILED:['Failed','off']};
const CATEGORY = {PRODUCE:'Fruit & veg',DAIRY:'Dairy & eggs',MEAT:'Meat',DRY_GOODS:'Pantry',SPICES:'Spices',BEVERAGE:'Drinks',FROZEN:'Frozen',OTHER:'Other'};
const ROLE = {CUSTOMER:'Customer',CREATOR:'Creator',PICKER:'Picker',COURIER:'Courier',ADMIN:'Admin'};
const chip = s => s ? `<span class="chip ${STATUS[s]?.[1] ?? ''}">${esc(STATUS[s]?.[0] ?? s)}</span>` : '';
const active = on => on ? '<span class="chip good">Active</span>' : '<span class="chip off">Inactive</span>';
const table = (heads, rows) => `<div class="scroll"><table><thead><tr>${heads.map(h => h[0] === '#' ? `<th class="num">${h.slice(1)}</th>` : `<th>${h}</th>`).join('')}</tr></thead><tbody>${rows.join('')}</tbody></table></div>`;
const options = (map, v) => Object.entries(map).map(([k, t]) => `<option value="${esc(k)}" ${String(k) === String(v ?? '') ? 'selected' : ''}>${esc(t)}</option>`).join('');

let token = sessionStorage.getItem('token'), view = 'overview', toastTimer;
function toast(text) { const t = $('#toast'); t.textContent = text; t.hidden = false; clearTimeout(toastTimer); toastTimer = setTimeout(() => t.hidden = true, 4000); }
async function api(method, path, body) {
  let r;
  try {
    r = await fetch('/api' + path, {method, headers: {Accept: 'application/json', ...(token && {Authorization: 'Bearer ' + token}), ...(body && {'Content-Type': 'application/json'})}, body: body && JSON.stringify(body)});
  } catch { throw new Error("Can't reach the server. Check that it is running."); }
  const data = await r.json().catch(() => null);
  if (r.ok) return data;
  if (r.status === 401 && token) signOut();
  throw new Error((data?.message ?? 'The server could not complete this request.') + (data?.mysql_error ? ` (MySQL error ${data.mysql_error}${data.rule ? ', ' + data.rule : ''})` : ''));
}
function signOut() { token = null; sessionStorage.removeItem('token'); login(); }

function login() {
  $('#app').innerHTML = `<div class="login"><form><h1>Yumio admin</h1>
    <label>Email<input name="email" type="email" autocomplete="username" required></label>
    <label>Password<input name="password" type="password" autocomplete="current-password" required></label>
    <p class="error" role="alert"></p><button class="btn">Sign in</button></form></div>`;
  $('form').onsubmit = async e => {
    e.preventDefault();
    try {
      const r = await api('POST', '/auth/login', Object.fromEntries(new FormData(e.target)));
      if (r.user.role !== 'ADMIN') throw new Error('This page is for admins. Use the Yumio app instead.');
      token = r.token; sessionStorage.setItem('token', token); shell();
    } catch (x) { $('.error').textContent = x.message; }
  };
}

function shell() {
  $('#app').innerHTML = `<div class="shell"><nav aria-label="Main"><strong>Yumio</strong>${Object.entries(VIEWS).map(([k, v]) => `<button data-view="${k}">${v[0]}</button>`).join('')}<button class="out">Sign out</button></nav><main></main></div>`;
  $('nav').onclick = e => { const b = e.target.closest('button'); if (!b) return; b.dataset.view ? show(b.dataset.view) : signOut(); };
  show(view);
}
let ticket = 0;
async function show(name) {
  view = name; const mine = ++ticket;
  document.querySelectorAll('nav [data-view]').forEach(b => b.dataset.view === name ? b.setAttribute('aria-current', 'page') : b.removeAttribute('aria-current'));
  const el = document.createElement('div'); // a fresh node, so old event handlers go away
  try { await VIEWS[name][1](el); } catch (x) { el.innerHTML = `<h1>${VIEWS[name][0]}</h1><p class="error">${esc(x.message)}</p><button class="btn">Try again</button>`; $('button', el).onclick = () => show(name); }
  if (mine === ticket && $('main')) $('main').replaceChildren(el);
}

// Opens a form in a dialog. The save callback may throw; the message is shown in the form.
function form(title, html, save, done, remove) {
  const d = document.createElement('dialog');
  d.innerHTML = `<form><h2>${esc(title)}</h2>${html}<p class="error" role="alert"></p><div class="row"><button class="btn">Save</button><button type="button" class="btn line">Go back</button>${remove ? '<button type="button" class="btn bad" style="margin-left:auto">Delete</button>' : ''}</div></form>`;
  document.body.append(d); d.showModal(); d.onclose = () => d.remove(); $('.line', d).onclick = () => d.close();
  if (remove) $('.bad', d).onclick = async e => { if (!confirm('Delete this record for good?')) return; e.target.disabled = true;
    try { await api('DELETE', remove); d.close(); toast('Deleted.'); show(view); } catch (x) { $('.error', d).textContent = x.message; e.target.disabled = false; } };
  $('form', d).onsubmit = async e => {
    e.preventDefault(); const b = $('.btn', d); b.disabled = true;
    const f = Object.fromEntries(new FormData(e.target)); d.querySelectorAll('[type=checkbox]').forEach(c => f[c.name] = c.checked);
    try { await save(f); d.close(); toast(done); show(view); } catch (x) { $('.error', d).textContent = x.message; b.disabled = false; }
  };
  return d;
}
const check = (on, text) => `<label style="color:inherit;font-size:16px"><input type="checkbox" name="is_active" ${on ? 'checked' : ''}>${text}</label>`;

// ---------- Charts: one series each, so one color and no legend ----------
const short = v => v >= 10000 ? Math.round(v / 1000) + 'K' : Number(v).toLocaleString('en');
const day = v => new Date(v + 'T12:00').toLocaleString('en-GB', {day: 'numeric', month: 'short'});
function ticks(max) { const raw = max / 4 || 1, p = 10 ** Math.floor(Math.log10(raw)), step = [1, 2, 2.5, 5, 10].map(k => k * p).find(s => s >= raw); return Array.from({length: Math.ceil(max / step) + 1}, (_, i) => i * step); }
function tooltip(box, marks) { // marks: {x, y, text} in viewBox units; the nearest one answers the pointer
  const svg = $('svg', box), tip = document.createElement('div'), dot = $('.cursor', svg); tip.className = 'tip'; tip.hidden = true; box.append(tip);
  svg.onpointermove = e => { const r = svg.getBoundingClientRect(), k = svg.viewBox.baseVal.width / r.width, x = (e.clientX - r.left) * k, y = (e.clientY - r.top) * k;
    const m = marks.reduce((a, b) => (b.row ? Math.abs(b.y - y) < Math.abs(a.y - y) : Math.abs(b.x - x) < Math.abs(a.x - x)) ? b : a);
    tip.hidden = false; tip.textContent = m.text; tip.style.left = m.x / k + 'px'; tip.style.top = m.y / k + 'px';
    if (dot) { dot.setAttribute('transform', `translate(${m.x},0)`); $('circle', dot).setAttribute('cy', m.y); dot.style.display = ''; } };
  svg.onpointerleave = () => { tip.hidden = true; if (dot) dot.style.display = 'none'; };
}
const frame = (w, h, body, name) => `<svg viewBox="0 0 ${w} ${h}" role="img" aria-label="${name}">${body}</svg>`;
function lineChart(box, rows) {
  const W = 640, H = 250, L = 48, B = 26, T = 14, t = ticks(Math.max(...rows.map(r => +r.revenue), 1)), top = t.at(-1);
  const x = i => L + i * (W - L - 12) / (rows.length - 1), y = v => T + (H - T - B) * (1 - v / top), pts = rows.map((r, i) => `${x(i)},${y(r.revenue)}`);
  box.innerHTML = frame(W, H, t.map(v => `<line x1="${L}" x2="${W - 12}" y1="${y(v)}" y2="${y(v)}" stroke="var(--line)"/><text x="${L - 8}" y="${y(v) + 4}" text-anchor="end">${short(v)}</text>`).join('') +
    rows.map((r, i) => i % 6 === 0 ? `<text x="${x(i)}" y="${H - 6}" text-anchor="middle">${day(r.day)}</text>` : '').join('') +
    `<polygon points="${L},${y(0)} ${pts.join(' ')} ${x(rows.length - 1)},${y(0)}" fill="var(--cobalt)" opacity=".1"/><polyline points="${pts.join(' ')}" fill="none" stroke="var(--cobalt)" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>
     <g class="cursor" style="display:none"><line y1="${T}" y2="${y(0)}" stroke="var(--muted)"/><circle r="5" fill="var(--cobalt)" stroke="#fff" stroke-width="2"/></g>`, 'Revenue per day, last 30 days');
  tooltip(box, rows.map((r, i) => ({x: x(i), y: y(r.revenue), text: `${day(r.day)}: ${money(r.revenue)}, ${r.orders} orders`})));
}
function columnChart(box, rows) {
  const by = Object.fromEntries(rows.map(r => [r.hour_of_day, +r.orders])), hours = Array.from({length: 15}, (_, i) => i + 9), max = Math.max(...Object.values(by), 1), W = 420, H = 250, B = 26, T = 22, slot = W / hours.length;
  const y = v => T + (H - T - B) * (1 - v / max);
  box.innerHTML = frame(W, H, hours.map((h, i) => { const v = by[h] ?? 0, x = i * slot + slot / 2 - 9, t = y(v), b = y(0);
    return (v ? `<path d="M${x},${b}V${t + 4}q0,-4 4,-4h10q4,0 4,4V${b}z" fill="var(--cobalt)"/>` : '') + (v === max ? `<text class="v" x="${x + 9}" y="${t - 6}" text-anchor="middle">${v}</text>` : '') + (i % 2 ? '' : `<text x="${x + 9}" y="${H - 6}" text-anchor="middle">${h}:00</text>`); }).join('') + `<line x1="0" x2="${W}" y1="${y(0)}" y2="${y(0)}" stroke="var(--line)"/>`, 'Delivered orders by hour of day');
  tooltip(box, hours.map((h, i) => ({x: i * slot + slot / 2, y: y(by[h] ?? 0), text: `${h}:00 to ${h + 1}:00: ${by[h] ?? 0} orders`})));
}
function barChart(box, rows) {
  const W = 640, row = 38, L = 130, max = Math.max(...rows.map(r => +r.revenue), 1), w = v => (W - L - 120) * v / max;
  box.innerHTML = frame(W, rows.length * row, rows.map((r, i) => { const y = i * row + 9, v = Math.max(w(r.revenue), 4);
    return `<text class="v" x="0" y="${y + 15}">${esc(r.store_name)}</text><path d="M${L},${y}h${v - 4}q4,0 4,4v12q0,4 -4,4h${4 - v}z" fill="var(--cobalt)"/><text class="v" x="${L + v + 8}" y="${y + 15}">${money(r.revenue)}</text>`; }).join(''), 'Revenue per store');
  tooltip(box, rows.map((r, i) => ({row: true, x: L + w(r.revenue) / 2, y: i * row + 12, text: `${r.delivered_orders} delivered, ${r.lost_orders} cancelled or expired, ${r.avg_minutes ?? 0} min on average`})));
}
let live; // the dashboard reads MySQL again every 5 seconds while it is open
async function overview(el) {
  let last = '';
  const draw = async () => { const d = await api('GET', '/admin/overview'), text = JSON.stringify(d); if (text !== last) { last = text; paint(el, d); } };
  await draw();
  clearInterval(live); live = setInterval(() => view === 'overview' && token ? draw().catch(() => {}) : clearInterval(live), 5000);
}
function paint(el, d) {
  const now = d.kpis.find(k => k.period === 'now') ?? {}, old = d.kpis.find(k => k.period === 'before');
  const delta = (a, b) => b && a ? `${a >= b ? 'Up' : 'Down'} ${Math.abs(100 * (a / b - 1)).toFixed(0)}% on the 30 days before` : 'No earlier data';
  const kpi = (name, value, key) => `<div class="kpi"><span>${name}</span><b>${value}</b><small>${delta(+now[key], +old?.[key])}</small></div>`;
  const running = d.active_orders.map(o => `${o.orders} ${STATUS[o.status][0].toLowerCase()}`).join(', ');
  el.innerHTML = `<h1>Overview</h1><p class="now" role="status">${running ? 'Orders right now: ' + running : 'No orders in progress.'}</p>
    <div class="kpis">${kpi('Revenue, 30 days', money(now.revenue ?? 0), 'revenue')}${kpi('Delivered orders', now.orders ?? 0, 'orders')}${kpi('Average order', money(now.avg_order ?? 0), 'avg_order')}${kpi('Delivery time', (now.avg_minutes ?? 0) + ' min', 'avg_minutes')}</div>
    ${d.pending_recipes ? `<p>${d.pending_recipes} ${d.pending_recipes === 1 ? 'recipe is' : 'recipes are'} waiting for review. <button class="btn line">Review recipes</button></p>` : ''}
    <div class="charts"><section><h2>Revenue per day (TRY)</h2><div class="chart" id="c1"></div><details><summary>Show as table</summary>${table(['Day', '#Orders', '#Revenue'], d.daily.map(r => `<tr><td>${day(r.day)}</td><td class="num">${r.orders}</td><td class="num">${money(r.revenue)}</td></tr>`))}</details></section>
    <section><h2>Delivered orders by hour</h2><div class="chart" id="c2"></div></section>
    <section><h2>Revenue per store</h2><div class="chart" id="c3"></div></section>
    <section><h2>Sold out</h2>${d.sold_out.length ? table(['Product', 'Store'], d.sold_out.map(s => `<tr><td>${esc(s.product_name)}</td><td>${esc(s.store_name)}</td></tr>`)) : '<p>Every product is in stock.</p>'}</section></div>
    <h2>Creator earnings</h2>${table(['Creator', '#Delivered sales', '#Earned (3%)'], d.creators.map(c => `<tr><td>${esc(c.creator)}</td><td class="num">${money(c.delivered_sales)}</td><td class="num">${money(c.earnings)}</td></tr>`))}`;
  lineChart($('#c1', el), d.daily); columnChart($('#c2', el), d.hourly); barChart($('#c3', el), d.stores);
  const b = $('button', el); if (b) b.onclick = () => show('recipes');
}
async function invoices(el) {
  const {audit, data} = await api('GET', '/admin/invoices');
  el.innerHTML = `<h1>Invoices</h1><p>${audit.invoices} invoices this year, ${Number(audit.gaps) === 0 ? 'no missing numbers' : audit.gaps + ' missing numbers'}.</p>` + table(['Invoice', 'Issued', 'Order', '#Products', '#Delivery', '#VAT included', '#Total'], data.map(i =>
    `<tr><td>${i.invoice_no}</td><td>${time(i.issued_at)}</td><td>${i.order_id}</td><td class="num">${money(i.subtotal)}</td><td class="num">${money(i.delivery_fee)}</td><td class="num">${money(i.vat_included)}</td><td class="num">${money(i.total)}</td></tr>`));
}
async function orders(el) {
  const d = await api('GET', '/admin/orders');
  el.innerHTML = `<h1>Orders</h1>` + table(['Order', 'Placed', 'Customer', 'Store', 'Status', 'Payment', '#Total'], d.map(o =>
    `<tr><td>${o.order_id}</td><td>${time(o.placed_at)}</td><td>${esc(o.customer)}</td><td>${esc(o.store_name)}</td><td>${chip(o.status)}</td><td>${chip(o.payment_status)}</td><td class="num">${money(o.total)}</td></tr>`));
}
async function recipes(el) {
  const d = await api('GET', '/admin/recipes');
  el.innerHTML = `<h1>Recipes</h1>${d.length ? '' : '<p>Submitted recipes appear here.</p>'}` + d.map(r => `<section class="recipe"><div><h3>${esc(r.title)}</h3>
    <div class="muted">${esc(r.creator)}, ${r.servings} servings, ${r.prep_minutes} min</div>${r.description ? `<p style="margin:8px 0 0">${esc(r.description)}</p>` : ''}
    <ul>${r.ingredients.map(i => `<li>${esc(i.display_text)} <span class="muted">(${esc(i.product_name)})</span></li>`).join('')}</ul>
    ${r.video_url.startsWith('/api/') ? `<video controls preload="metadata" src="${esc(r.video_url)}"></video>` : ''}</div>
    <div class="row" style="align-self:start">${chip(r.status)}${r.status === 'PENDING_REVIEW' ? `<button class="btn" data-id="${r.recipe_id}" data-to="APPROVED">Approve</button>` : ''}${r.status !== 'REJECTED' ? `<button class="btn bad" data-id="${r.recipe_id}" data-to="REJECTED">${r.status === 'APPROVED' ? 'Take down' : 'Reject'}</button>` : ''}</div></section>`).join('');
  el.onclick = async e => { const b = e.target.closest('[data-to]'); if (!b) return; b.disabled = true;
    try { await api('PATCH', '/admin/recipes/' + b.dataset.id, {status: b.dataset.to}); toast(b.dataset.to === 'APPROVED' ? 'Recipe approved.' : 'Recipe rejected.'); } catch (x) { toast(x.message); } show('recipes'); };
}
async function products(el) {
  const d = await api('GET', '/admin/products');
  el.innerHTML = `<div class="head"><h1>Products</h1><button class="btn" data-i="-1">Add product</button></div>` + table(['Product', 'Category', 'Barcode', '#Pack', '#Price', 'Status', ''], d.map((p, i) =>
    `<tr><td>${esc(p.product_name)}</td><td>${CATEGORY[p.category]}</td><td>${esc(p.barcode)}</td><td class="num">${Number(p.pack_size)} ${p.pack_unit}</td><td class="num">${money(p.price)}</td><td>${active(p.is_active)}</td><td class="num"><button class="btn line" data-i="${i}" aria-label="Edit ${esc(p.product_name)}">Edit</button></td></tr>`));
  el.onclick = e => { const b = e.target.closest('[data-i]'); if (!b) return; const p = d[b.dataset.i] ?? {is_active: 1, pack_unit: 'g'};
    form(p.product_id ? 'Edit product' : 'Add product', `<label>Name<input name="product_name" maxlength="120" required value="${esc(p.product_name)}"></label>
      <label>Barcode<input name="barcode" maxlength="14" required value="${esc(p.barcode)}"></label><label>Category<select name="category">${options(CATEGORY, p.category)}</select></label>
      <label>Pack size<input name="pack_size" type="number" step="0.01" min="0.01" required value="${esc(p.pack_size)}"></label><label>Unit<select name="pack_unit">${options({g: 'g', ml: 'ml', pcs: 'pcs'}, p.pack_unit)}</select></label>
      <label>Price (TRY)<input name="price" type="number" step="0.01" required value="${esc(p.price)}"></label>${check(p.is_active, 'Sold on Yumio')}`,
      f => api(p.product_id ? 'PUT' : 'POST', '/admin/products' + (p.product_id ? '/' + p.product_id : ''), f), 'Product saved. Past orders keep their price.', p.product_id && '/admin/products/' + p.product_id); };
}
let stockStore;
async function stock(el) {
  const stores = (await api('GET', '/admin/stores')).filter(s => s.is_active);
  stockStore = stores.some(s => s.store_id === stockStore) ? stockStore : stores[0]?.store_id;
  if (!stockStore) { el.innerHTML = '<h1>Stock</h1><p>Add an active store first.</p>'; return; }
  const d = await api('GET', `/stores/${stockStore}/inventory`);
  el.innerHTML = `<div class="head"><h1>Stock</h1><label>Store<select id="store">${options(Object.fromEntries(stores.map(s => [s.store_id, s.store_name])), stockStore)}</select></label></div>` +
    table(['Product', 'Category', '#Packs'], d.map(p => `<tr><td>${esc(p.product_name)}</td><td>${CATEGORY[p.category]}</td><td><input class="stock" type="number" min="0" data-id="${p.product_id}" value="${p.stock_qty}" aria-label="Packs of ${esc(p.product_name)}"></td></tr>`));
  el.onchange = async e => { if (e.target.id === 'store') { stockStore = Number(e.target.value); return show('stock'); }
    try { await api('PUT', `/stores/${stockStore}/inventory/${e.target.dataset.id}`, {stock_qty: e.target.value}); toast('Stock saved.'); } catch (x) { toast(x.message); show('stock'); } };
}
async function stores(el) {
  const d = await api('GET', '/admin/stores');
  el.innerHTML = `<div class="head"><h1>Stores</h1><button class="btn" data-i="-1">Add store</button></div>` + table(['Store', 'District', 'Address', 'Status', ''], d.map((s, i) =>
    `<tr><td>${esc(s.store_name)}</td><td>${esc(s.district)}</td><td>${esc(s.address_line)}</td><td>${active(s.is_active)}</td><td class="num"><button class="btn line" data-i="${i}" aria-label="Edit ${esc(s.store_name)}">Edit</button></td></tr>`));
  el.onclick = e => { const b = e.target.closest('[data-i]'); if (!b) return; const s = d[b.dataset.i] ?? {is_active: 1};
    form(s.store_id ? 'Edit store' : 'Add store', `<label>Name<input name="store_name" maxlength="100" required value="${esc(s.store_name)}"></label><label>District (one store per district)<input name="district" maxlength="50" required value="${esc(s.district)}"></label>
      <label>Address<input name="address_line" maxlength="255" required value="${esc(s.address_line)}"></label>${check(s.is_active, 'Takes orders')}`, f => api(s.store_id ? 'PUT' : 'POST', '/admin/stores' + (s.store_id ? '/' + s.store_id : ''), f), 'Store saved.', s.store_id && '/admin/stores/' + s.store_id); };
}
async function people(el) {
  const [d, st] = await Promise.all([api('GET', '/admin/users'), api('GET', '/admin/stores')]);
  const storeOptions = {'': 'No store', ...Object.fromEntries(st.map(s => [s.store_id, s.store_name]))};
  el.innerHTML = `<div class="head"><h1>People</h1><button class="btn" data-i="-1">Add person</button></div>` + table(['Name', 'Email', 'Role', 'Store', 'Status', ''], d.map((u, i) =>
    `<tr><td>${esc(u.full_name)}</td><td>${esc(u.email)}</td><td>${ROLE[u.role]}</td><td>${esc(u.store_name)}</td><td>${active(u.is_active)}</td><td class="num"><button class="btn line" data-i="${i}" aria-label="Edit ${esc(u.full_name)}">Edit</button></td></tr>`));
  el.onclick = e => { const b = e.target.closest('[data-i]'); if (!b) return; const u = d[b.dataset.i];
    const role = `<label>Role<select name="role">${options(ROLE, u?.role)}</select></label><label>Store (pickers and couriers only)<select name="store_id">${options(storeOptions, u?.store_id)}</select></label>`;
    const fix = f => ({...f, store_id: f.store_id || null});
    u ? form(u.full_name, role + check(u.is_active, 'Can sign in'), f => api('PATCH', '/admin/users/' + u.user_id, fix(f)), 'Person saved.', '/admin/users/' + u.user_id)
      : form('Add person', `<label>Full name<input name="full_name" maxlength="100" required></label><label>Email<input name="email" type="email" required></label><label>Phone<input name="phone" required></label>
        <label>Password (8 or more characters)<input name="password" type="password" minlength="8" autocomplete="new-password" required></label>${role}`, f => api('POST', '/admin/users', fix(f)), 'Person added.'); };
}
async function audit(el) {
  const d = await api('GET', '/admin/audit'), what = {PRICE_CHANGE: 'Price', STATUS_CHANGE: 'Status', ACTIVE_CHANGE: 'Active'}, thing = {orders: 'Order', recipes: 'Recipe', products: 'Product'};
  const value = (l, v) => l.action === 'PRICE_CHANGE' ? money(v) : l.action === 'ACTIVE_CHANGE' ? (v === '1' ? 'Yes' : 'No') : STATUS[v]?.[0] ?? v;
  el.innerHTML = `<h1>Change log</h1>` + table(['When', 'Who', 'What', 'Before', 'After'], d.map(l =>
    `<tr><td>${time(l.created_at)}</td><td>${esc(l.actor)}</td><td>${what[l.action]} of ${thing[l.entity].toLowerCase()} ${l.entity_id}</td><td>${esc(value(l, l.old_value))}</td><td>${esc(value(l, l.new_value))}</td></tr>`));
}
const VIEWS = {overview: ['Overview', overview], orders: ['Orders', orders], invoices: ['Invoices', invoices], recipes: ['Recipes', recipes], products: ['Products', products], stock: ['Stock', stock], stores: ['Stores', stores], people: ['People', people], audit: ['Change log', audit]};
token ? shell() : login();
</script>
</body>
</html>
