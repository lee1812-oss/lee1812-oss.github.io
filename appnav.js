/* 앱 공통 길잡이 appnav v004 (2026-12-22, v002 제목 카드형 효과, v003 구글 앱스 스크립트 화면 지원, v004 homeClick 숨은 단추도 누름, v005 육안검사일지 제목 지정, v006 로고도 누르면 첫 화면·휴대폰 눌림 표시)
   1. 화면 맨 위 제목을 누르면 → 새로고침하면서 그 앱의 첫 화면
   2. 브라우저 ←(뒤로)를 누르면 → 사이트를 나가지 않고 바로 전 작업 단계로 (첫 화면에서만 사이트를 나감)
   끄기: <meta name="appnav" content="off|notitle|noback"> 또는 window.APPNAV = {off:true}
   원본: 사무실 PC aside_tools\appnav\appnav.js → https://lee1812-oss.github.io/appnav.js */
(function () {
  'use strict';
  if (window.__appnavLoaded) return; window.__appnavLoaded = 1;
  /* 구글 앱스 스크립트 화면(조조 상황실 등)은 window.APPNAV = {gas:1, home:'…/exec'} 를 넣으면 google.script.history로 동작 */
  var GAS = !!(window.APPNAV && window.APPNAV.gas && window.google && google.script && google.script.history);
  /* 화면 전체를 감싼 틀(건강일지 health/ 처럼 같은 주소의 iframe#fr 하나로 앱을 띄우는 곳) 안에서는 동작, 다른 틀 안(본부 등)에서는 꺼짐 */
  var WRAP = null;
  try {
    if (window.top !== window.self && !GAS) {
      var fe = window.frameElement, tw = window.top;
      if (!fe || tw.location.host !== location.host) return;
      var fr = fe.getBoundingClientRect();
      if (!(fe.id === 'fr' || (tw.APPNAV && tw.APPNAV.wrap)) || fr.width < tw.innerWidth * 0.9 || fr.height < tw.innerHeight * 0.75) return;
      if (tw.__appnavLoaded && tw.__appnav && tw.__appnav.title && tw.__appnav.title()) return;
      WRAP = tw;
    }
  } catch (e) { if (!GAS) return; }
  var H = location.host, P = location.pathname;
  if (/(^|\/)(test|privacy|404)(\.html|\/|$)/i.test(P)) return;

  /* 앱별 설정 (주소 → 설정). title: 제목 선택자, home: 첫 화면 주소, back:false 뒤로 기능 끔, clear: 첫 화면으로 갈 때 지울 기억 이름 */
  var CFG = {
    'lee1812-oss.github.io/drawbread/dash.html': { title: '.tt' },
    'lee1812-oss.github.io/wonryo/inspect.html': { title: '.sb-brand-name' },
    'lee1812-oss.github.io/wonryo/index.html': { title: '#brandHome', logo: false },
    'lee1812-oss.github.io/wonryo/': { title: '#brandHome', logo: false }
  };
  var C = {}, k;
  var key = H + P, key2 = H + P.replace(/index\.html$/, '');
  var cf = CFG[key] || CFG[key2] || {};
  for (k in cf) C[k] = cf[k];
  var W = window.APPNAV || {}; for (k in W) C[k] = W[k];
  var mEl = document.querySelector('meta[name="appnav"]'); var mc = mEl ? (mEl.getAttribute('content') || '') : '';
  if (/off/.test(mc) || C.off) return;
  var noTitle = /notitle/.test(mc) || C.title === false;
  var noBack = /noback/.test(mc) || C.back === false;

  var KEY = Math.random().toString(36).slice(2, 9);
  var pending = 0, cur = 0, stack = [], busy = false, appHist = false, lastNative = 0, goingHome = false, dirty = false;
  var _push = history.pushState, _replace = history.replaceState;
  function hPush(st) { if (GAS) { try { google.script.history.push(st); } catch (e) {} } else _push.call(history, st, ''); }
  function hReplace(st) { if (GAS) { try { google.script.history.replace(st); } catch (e) {} } else _replace.call(history, st, ''); }
  function goTo(u) { if (WRAP) { try { WRAP.location.replace(u); } catch (e) { location.replace(u); } return; } if (GAS) { try { window.top.location.href = u; } catch (e) { window.open(u, '_top'); } } else location.replace(u); }

  function tagState(s, n) {
    if (s === null || s === undefined) s = {};
    if (typeof s !== 'object') return null;
    var o = {}; for (var x in s) o[x] = s[x];
    o.__an = n; o.__ak = KEY; return o;
  }
  /* 앱이 스스로 뒤로 기능을 갖고 있는지 */
  function detectAppHist() {
    if (window.onpopstate || window.onhashchange) return true;
    var s = '', ss = document.scripts;
    for (var i = 0; i < ss.length; i++) if (!ss[i].src) s += ss[i].textContent;
    return /addEventListener\(\s*['"](popstate|hashchange)['"]|onpopstate\s*=|onhashchange\s*=/.test(s);
  }
  history.pushState = function (s, t, u) {
    if (!busy) { appHist = true; lastNative = Date.now(); }
    return _push.apply(history, arguments);
  };
  history.replaceState = function (s, t, u) {
    var a = Array.prototype.slice.call(arguments);
    var hs = history.state;
    if (hs && hs.__ak === KEY) { var ts = tagState(s, hs.__an); if (ts) a[0] = ts; }
    return _replace.apply(history, a);
  };
  window.addEventListener('hashchange', function () { lastNative = Date.now(); });

  /* ---------- 공통 도구 ---------- */
  function rectOf(el) {
    if (!el || !el.getBoundingClientRect) return null;
    var r = el.getBoundingClientRect();
    if (r.width < 4 || r.height < 4) return null;
    var cs = getComputedStyle(el);
    if (cs.visibility === 'hidden' || cs.display === 'none' || +cs.opacity === 0) return null;
    return r;
  }
  function ownText(el) {
    var t = ''; for (var n = el.firstChild; n; n = n.nextSibling) if (n.nodeType === 3) t += n.nodeValue;
    return t.replace(/\s+/g, ' ').trim();
  }
  function navLike(p) { return (clsOf(p) + ' ' + (p.id || '')).split(/\s+/).some(function (k) { return k && /nav|menu|gnb|lnb|bnb|dock|sidebar|^side|^tabs?$|tabbar|tab-bar|tablist|^tab-|-tabs?$/i.test(k); }); }
  function clsOf(el) { var c = el.className; return typeof c === 'string' ? c : (c && c.baseVal) || ''; }
  function isCtl(el) {
    for (var i = 0, e = el; e && e !== document.body && i < 5; i++, e = e.parentElement) {
      var tg = e.tagName;
      if (tg === 'BUTTON' || tg === 'INPUT' || tg === 'SELECT' || tg === 'TEXTAREA' || tg === 'LABEL' || tg === 'OPTION') return true;
      if (e.getAttribute('role') === 'button' || e.hasAttribute('onclick') || e.isContentEditable) return true;
    }
    return false;
  }
  function homeUrl() {
    if (C.home) return C.home;
    var LC = WRAP ? WRAP.location : location;
    var sp; try { sp = new URLSearchParams(LC.search); } catch (e) { return LC.origin + LC.pathname + LC.search; }
    ['tab', 'view', 'page', 'screen', 'scr', 'step', 'menu', 'sec', 'section', 'q'].forEach(function (x) { sp['delete'](x); });
    var s = sp.toString();
    return LC.origin + LC.pathname + (s ? '?' + s : '');
  }
  function dirtyNow() {
    if (!dirty) return false;
    var f = document.querySelectorAll('input:not([type=hidden]):not([type=checkbox]):not([type=radio]):not([type=search]):not([type=password]),textarea');
    for (var i = 0; i < f.length; i++) if (f[i].value && f[i].value !== f[i].defaultValue && rectOf(f[i])) return true;
    return false;
  }
  document.addEventListener('input', function (e) { var t = e.target; if (t && (t.tagName === 'INPUT' || t.tagName === 'TEXTAREA') && t.type !== 'search' && t.type !== 'password') dirty = true; }, true);

  /* ---------- 1. 제목 → 첫 화면 ---------- */
  var titleEl = null;
  function findTitle() {
    if (C.title) return document.querySelector(C.title);
    var best = null, bs = 0, sy = window.scrollY || 0, vw = window.innerWidth, dt = document.title || '';
    var all = document.body ? document.body.getElementsByTagName('*') : [];
    var n = Math.min(all.length, 6000);
    for (var i = 0; i < n; i++) {
      var el = all[i], tg = el.tagName;
      if (tg === 'SCRIPT' || tg === 'STYLE' || tg === 'svg' || tg === 'path' || tg === 'OPTION') continue;
      var txt = ownText(el);
      if (txt.length < 2 || txt.length > 40 || !/[가-힣A-Za-z]/.test(txt)) continue;
      if (/^(v|ver\.?)\s?\d|^\d[\d:.\-\/ ]*$|업데이트|updated/i.test(txt)) continue;
      var r = el.getBoundingClientRect();
      if (r.width < 4 || r.height < 4) continue;
      var top = r.top + sy;
      if (top > 150 || top < -5 || r.left > vw * 0.62) continue;
      var cs = getComputedStyle(el);
      if (cs.visibility === 'hidden' || cs.display === 'none' || +cs.opacity === 0) continue;
      if (cs.position === 'fixed' && r.top > 150) continue;
      var fs = parseFloat(cs.fontSize) || 0; if (fs < 13) continue;
      if (isCtl(el)) continue;
      var a = el.closest('a[href]');
      if (a) { var hr = a.getAttribute('href') || ''; if (/^(https?:)?\/\//.test(hr) && a.host !== H) continue; }
      var inNav = false;
      for (var pp = el.parentElement, dd = 0; pp && pp !== document.body && dd < 4; pp = pp.parentElement, dd++) if (pp.tagName === 'NAV' || pp.getAttribute('role') === 'tablist' || navLike(pp)) { inNav = true; break; }
      if (inNav) continue;
      var cn = (clsOf(el) + ' ' + el.id + ' ' + clsOf(el.parentElement || el)).toLowerCase();
      var tt = txt.replace(/[^\w가-힣]/g, ''), dtt = dt.replace(/[^\w가-힣]/g, '');
      var inDt = tt.length >= 2 && dtt.indexOf(tt.slice(0, 12)) >= 0;
      var hdr = !!el.closest('header,[class*="header"],[class*="Header"],[class*="topbar"],[class*="top-bar"],[class*="appbar"],[id*="header"],[id="top"]');
      var sc = fs * ((parseInt(cs.fontWeight, 10) || 400) >= 600 ? 1.25 : 1) + (tg === 'H1' ? 12 : tg === 'H2' ? 6 : 0) + (/title|brand|logo|appname|app-name|hd-name/.test(cn) ? 10 : 0) + (inDt ? 16 : 0) + (hdr ? 8 : 0) - (txt.length > 22 ? 12 : 0) - top / 25 - r.left / 80;
      if (sc > bs) { bs = sc; best = el; }
    }
    return bs >= 24 ? best : null;
  }
  /* v006 로고: 제목 옆(같은 묶음 안) 그림, 또는 제목이 없을 때 왼쪽 위 로고 그림 */
  var logoEl = null;
  function logoOk(e, vw) {
    var r = rectOf(e); if (!r) return false;
    if (r.top + (window.scrollY || 0) > 160 || r.left > vw * 0.62) return false;
    if (r.width < 14 || r.height < 14 || r.width > 170 || r.height > 170) return false;
    if (e.closest('[data-appnav-title]') && e.closest('[data-appnav-title]') !== e) return false;
    var a = e.closest('a[href]'); if (a) { var hr = a.getAttribute('href') || ''; if (/^(https?:)?\/\//.test(hr) && a.host !== H) return false; }
    for (var p = e.parentElement, d = 0; p && p !== document.body && d < 4; p = p.parentElement, d++) if (p.tagName === 'NAV' || navLike(p)) return false;
    return true;
  }
  function findLogo(t) {
    if (C.logo) return document.querySelector(C.logo);
    var vw = window.innerWidth, SEL = 'img,svg,picture,[class*="logo"],[class*="Logo"],[id*="logo"],[id*="Logo"],[class*="brand-ic"],[class*="app-ic"]';
    if (t) {
      var tr = t.getBoundingClientRect(), best = null, bd = 1e9;
      for (var p = t.parentElement, d = 0; p && p !== document.body && d < 3; p = p.parentElement, d++) {
        var cs = p.querySelectorAll(SEL);
        for (var i = 0; i < cs.length && i < 40; i++) {
          var e = cs[i]; if (e === t || t.contains(e) || e.contains(t)) continue;
          if (e.tagName !== 'IMG' && e.tagName !== 'SVG' && e.tagName !== 'svg' && e.tagName !== 'PICTURE' && !e.querySelector('img,svg') && !/logo/i.test(clsOf(e) + e.id)) continue;
          if (!logoOk(e, vw)) continue;
          var r = e.getBoundingClientRect(), dist = Math.abs(r.top + r.height / 2 - (tr.top + tr.height / 2)) + Math.max(0, tr.left - r.right, r.left - tr.right);
          if (dist < 220 && dist < bd) { bd = dist; best = e; }
        }
        if (best) break;
      }
      return best;
    }
    var all = document.querySelectorAll('header img,header svg,[class*="logo"],[id*="logo"],[class*="brand"] img');
    for (var j = 0; j < all.length && j < 30; j++) if (logoOk(all[j], vw)) return all[j];
    return null;
  }
  function markEl(el) {
    el.setAttribute('data-appnav-title', '1');
    if (!el.getAttribute('aria-label')) el.setAttribute('aria-label', ((el.textContent || el.getAttribute('alt') || '').trim().slice(0, 40) || '로고') + ' · 누르면 처음 화면');
    if (!el.hasAttribute('tabindex') && !/^(A|BUTTON)$/.test(el.tagName)) el.setAttribute('tabindex', '0');
  }
  function markLogo() {
    if (noTitle || C.logo === false) return;
    if (logoEl && logoEl.isConnected && rectOf(logoEl)) return;
    if (logoEl) logoEl.removeAttribute('data-appnav-title');
    logoEl = findLogo(titleEl);
    if (logoEl) { markEl(logoEl); addStyle(); }
  }
  function markTitle() {
    if (noTitle) return;
    if (titleEl && titleEl.isConnected && rectOf(titleEl)) { markLogo(); return; }
    var el = findTitle();
    if (titleEl && titleEl !== el) titleEl.removeAttribute('data-appnav-title');
    if (tip) tip.className = '';
    titleEl = el;
    if (el) { markEl(el); addStyle(); }
    markLogo();
  }
  /* 제목 카드형 효과 (밑줄 없이: 마우스를 올리면 옅은 카드 배경·테두리·그림자 + 금색 「↻ 처음 화면」) */
  var styled = false, tip = null;
  function addStyle() {
    if (styled) return; styled = true;
    var st = document.createElement('style');
    st.textContent = '[data-appnav-title]{cursor:pointer;border-radius:10px;text-decoration:none!important;transition:background-color .18s,box-shadow .18s,transform .18s}' +
      '@media(hover:hover){[data-appnav-title]:hover{background-color:color-mix(in srgb,currentColor 9%,transparent);box-shadow:0 0 0 6px color-mix(in srgb,currentColor 9%,transparent),0 0 0 7px color-mix(in srgb,currentColor 24%,transparent),0 8px 18px rgba(0,0,0,.18);transform:translateY(-1px)}}' +
      '[data-appnav-title]:focus-visible{outline:3px solid #BF913C;outline-offset:4px}[data-appnav-title]:active{transform:none}' +
      '[data-appnav-title]{-webkit-tap-highlight-color:transparent;touch-action:manipulation;-webkit-touch-callout:none;-webkit-user-select:none;user-select:none}' +
      '@media(hover:none){[data-appnav-title]:active{background-color:color-mix(in srgb,currentColor 14%,transparent);box-shadow:0 0 0 6px color-mix(in srgb,currentColor 14%,transparent);transform:scale(.97)}}' +
      '#appnav-toast{position:fixed;left:50%;top:14px;transform:translateX(-50%);z-index:2147483647;font:800 16px/1 Pretendard,"Malgun Gothic",sans-serif;color:#FCF1D0;background:rgba(13,28,66,.94);border:1px solid rgba(191,145,60,.8);border-radius:99px;padding:11px 18px;box-shadow:0 6px 20px rgba(0,0,0,.3);pointer-events:none}' +
      '#appnav-tip{position:fixed;z-index:2147483646;font:700 13px/1 Pretendard,"Malgun Gothic",sans-serif;color:#FCF1D0;background:rgba(191,145,60,.95);border-radius:99px;padding:6px 10px;pointer-events:none;opacity:0;transform:translateX(-4px);transition:opacity .18s,transform .18s;white-space:nowrap;box-shadow:0 2px 8px rgba(0,0,0,.2)}' +
      '#appnav-tip.on{opacity:1;transform:none}@media(hover:none){#appnav-tip{display:none}}';
    (document.head || document.documentElement).appendChild(st);
    tip = document.createElement('div'); tip.id = 'appnav-tip'; tip.textContent = '↻ 처음 화면'; tip.setAttribute('aria-hidden', 'true');
    document.body.appendChild(tip);
    document.addEventListener('mouseover', function (e) {
      var t = e.target && e.target.closest ? e.target.closest('[data-appnav-title]') : null;
      if (!t) { tip.className = ''; return; }
      var r = t.getBoundingClientRect(), x = r.right + 14, y = r.top + r.height / 2 - 12;
      if (x + 110 > window.innerWidth) { x = Math.max(8, r.left); y = r.bottom + 10; }
      tip.style.left = x + 'px'; tip.style.top = y + 'px'; tip.className = 'on';
    }, true);
    document.addEventListener('keydown', function (e) { if (e.key === 'Enter' && e.target && e.target.hasAttribute && e.target.hasAttribute('data-appnav-title')) { e.preventDefault(); goHome(); } }, true);
  }
  function goHome() {
    if (dirtyNow() && !window.confirm('입력 중인 내용이 지워질 수 있습니다.\n처음 화면으로 갈까요?')) return;
    try { var to = document.createElement('div'); to.id = 'appnav-toast'; to.textContent = '↻ 처음 화면으로'; document.body.appendChild(to); } catch (e) {}
    try { (C.clear || []).forEach(function (x) { try { localStorage.removeItem(x); sessionStorage.removeItem(x); } catch (e) {} }); } catch (e) {}
    var u = homeUrl();
    try { sessionStorage.setItem('appnav_home', String(Date.now())); } catch (e) {}
    if (GAS || WRAP) { goTo(u); return; }
    if (cur > 0 && !appHist) {
      goingHome = true;
      history.go(-cur);
      setTimeout(function () { goTo(u); }, 900);
    } else goTo(u);
  }
  document.addEventListener('click', function (e) {
    if (noTitle) return;
    var t = e.target && e.target.closest ? e.target.closest('[data-appnav-title]') : null;
    if (!t) return;
    e.preventDefault(); e.stopPropagation(); e.stopImmediatePropagation();
    goHome();
  }, true);

  /* ---------- 2. ← 뒤로 → 바로 전 단계 ---------- */
  var VIEW_SEL = 'dialog[open],section,[id],[class*="page"],[class*="Page"],[class*="screen"],[class*="Screen"],[class*="view"],[class*="View"],[class*="pane"],[class*="panel"],[class*="Panel"],[class*="modal"],[class*="Modal"],[class*="sheet"],[class*="overlay"],[class*="dialog"],[class*="popup"],[class*="pop"],[class*="layer"],[class*="detail"],[class*="step"],[class*="drawer"],[class*="tab"],[class*="scr"]';
  var NAV_RE = /tab|nav|menu|side|seg|gnb|lnb|bnb|dock|footer|bottom/i;
  var ACT_SEL = '[aria-selected="true"],[aria-current]:not([aria-current="false"]),.active,.on,.sel,.selected,.current,.cur,.is-active';
  var VIEW_CLS = /page|screen|view|pane|panel|modal|sheet|overlay|dialog|popup|pop|layer|detail|step|drawer|tab|scr/i;
  function isOverlay(el, r) {
    var cs = getComputedStyle(el);
    return (cs.position === 'fixed' || el.tagName === 'DIALOG') && r.width * r.height > window.innerWidth * window.innerHeight * 0.2;
  }
  function viewToken(el) {
    var id = el.id ? '#' + el.id : '';
    var c = clsOf(el).trim().split(/\s+/).filter(function (x) { return VIEW_CLS.test(x); })[0] || '';
    if (!id && !c && el.tagName !== 'SECTION' && el.tagName !== 'DIALOG') return null;
    if (!id && el.parentElement) { var sib = el.parentElement.children, ix = 0; for (var j = 0; j < sib.length; j++) if (sib[j] === el) { ix = j; break; } id = ':' + ix; }
    return el.tagName.toLowerCase() + id + (c ? '.' + c : '');
  }
  function sig() {
    var vw = window.innerWidth, vh = window.innerHeight, minA = vw * vh * 0.1, out = [];
    var els = document.querySelectorAll(VIEW_SEL), n = Math.min(els.length, 4000);
    for (var i = 0; i < n; i++) {
      var el = els[i];
      if (el === document.body || el === document.documentElement || el.hasAttribute('data-appnav-title')) continue;
      var r = el.getBoundingClientRect();
      if (r.width * r.height < minA) continue;
      if (!el.id && !VIEW_CLS.test(clsOf(el)) && el.tagName !== 'SECTION' && el.tagName !== 'DIALOG') continue;
      var cs = getComputedStyle(el);
      if (cs.visibility === 'hidden' || +cs.opacity === 0) continue;
      var tk = viewToken(el); if (tk) out.push(tk);
    }
    var acts = document.querySelectorAll(ACT_SEL), m = Math.min(acts.length, 300);
    for (var a = 0; a < m; a++) {
      var ae = acts[a]; if (!rectOf(ae)) continue;
      var ok = ae.getAttribute('role') === 'tab' || ae.hasAttribute('aria-selected');
      for (var p = ae.parentElement, d = 0; !ok && p && p !== document.body && d < 4; p = p.parentElement, d++)
        if (p.tagName === 'NAV' || p.tagName === 'HEADER' || p.getAttribute('role') === 'tablist' || NAV_RE.test(clsOf(p) + ' ' + p.id)) ok = true;
      if (ok) out.push('*' + ((ae.textContent || '').replace(/\s+/g, '').slice(0, 14) || ae.tagName));
    }
    return out.join('|');
  }
  function activeNav() {
    var acts = document.querySelectorAll(ACT_SEL);
    for (var a = 0; a < acts.length && a < 300; a++) {
      var ae = acts[a]; if (!rectOf(ae)) continue;
      for (var p = ae.parentElement, d = 0; p && p !== document.body && d < 4; p = p.parentElement, d++)
        if (p.tagName === 'NAV' || p.getAttribute('role') === 'tablist' || NAV_RE.test(clsOf(p) + ' ' + p.id)) return ae;
    }
    return null;
  }
  function desc(el) {
    if (!el) return null;
    var c = el.closest('button,a,[role=button],[role=tab],[onclick],li,label,[data-tab],[data-go],[data-view],[data-page]') || el;
    return { el: c, id: c.id || '', tag: c.tagName, txt: (c.textContent || '').replace(/\s+/g, ' ').trim().slice(0, 40) };
  }
  function findDesc(d) {
    if (!d) return null;
    if (d.el && d.el.isConnected && rectOf(d.el)) return d.el;
    if (d.id) { var x = document.getElementById(d.id); if (x && rectOf(x)) return x; }
    if (!d.txt) return null;
    var cs = document.getElementsByTagName(d.tag);
    for (var i = 0; i < cs.length; i++) if ((cs[i].textContent || '').replace(/\s+/g, ' ').trim().slice(0, 40) === d.txt && rectOf(cs[i])) return cs[i];
    return null;
  }
  function wait(ms) { return new Promise(function (r) { setTimeout(r, ms); }); }
  async function reach(goal, act) {
    try { act(); } catch (e) { return false; }
    for (var i = 0; i < 6; i++) { await wait(150); if (sig() === goal) return true; }
    return false;
  }
  function overlaysNow() {
    var out = [], els = document.querySelectorAll('dialog[open],[class*="modal"],[class*="Modal"],[class*="overlay"],[class*="popup"],[class*="sheet"],[class*="dialog"],[class*="layer"],[class*="drawer"],[role="dialog"],[aria-modal="true"]');
    for (var i = 0; i < els.length; i++) { var r = rectOf(els[i]); if (r && isOverlay(els[i], r)) out.push(els[i]); }
    return out;
  }
  var BACK_TXT = /^(←|⬅|‹|〈|<|＜|◀|◁|❮|뒤로|이전|목록|처음|메인|홈|닫기|✕|✖|×|x|X|취소)(\s|$|으로|화면|가기)/;
  function backButtons(scope) {
    var out = [], els = (scope || document).querySelectorAll('button,a,[role=button],[onclick],span,div,i');
    for (var i = 0; i < els.length && out.length < 6; i++) {
      var el = els[i], t = (el.textContent || '').replace(/\s+/g, ' ').trim(), al = el.getAttribute('aria-label') || el.getAttribute('title') || '';
      if (t.length > 8 && !/뒤로|닫기|close|back/i.test(al)) continue;
      if (!(BACK_TXT.test(t) || /^(뒤로|닫기|close|back)/i.test(al))) continue;
      if (el.tagName !== 'BUTTON' && el.tagName !== 'A' && !el.hasAttribute('onclick') && el.getAttribute('role') !== 'button' && getComputedStyle(el).cursor !== 'pointer') continue;
      if (el.tagName === 'A') { var hr = el.getAttribute('href') || ''; if (hr && !/^(#|javascript:)/i.test(hr)) continue; }
      if (el.closest('[data-appnav-title]')) continue;
      if (/history\.(back|go)/.test(el.getAttribute('onclick') || '')) continue;
      if (rectOf(el)) out.push(el);
    }
    return out;
  }
  async function restoreTo(t) {
    if (t < 0 || t >= stack.length) { cur = Math.max(0, Math.min(t, stack.length - 1)); return; }
    busy = true;
    try {
      var goal = stack[t].sig;
      if (sig() === goal) return;
      if (t > cur) { for (var f = cur + 1; f <= t; f++) { var fe = findDesc(stack[f].trig); if (fe) { fe.click(); await wait(350); } } return; }
      /* 가) 새로 뜬 창(팝업)을 닫아 본다 */
      var ov = overlaysNow();
      for (var o = ov.length - 1; o >= 0; o--) {
        var bb = backButtons(ov[o]);
        for (var b = 0; b < bb.length; b++) if (await reach(goal, function () { bb[b].click(); })) return;
      }
      if (ov.length && await reach(goal, function () { document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', keyCode: 27, bubbles: true })); })) return;
      /* 나) 그 단계로 들어올 때 누른 것을 다시 누른다 */
      if (t > 0) { var te = findDesc(stack[t].trig); if (te && await reach(goal, function () { te.click(); })) return; }
      else {
        if (C.homeClick) { var hk = document.querySelector(C.homeClick); if (hk && await reach(goal, function () { hk.click(); })) return; }
        var he = findDesc(stack[0].nav); if (he && await reach(goal, function () { he.click(); })) return;
      }
      /* 다) 화면 안의 ← 뒤로·목록·닫기 단추 */
      var bk = backButtons(document);
      for (var q = 0; q < bk.length; q++) if (await reach(goal, function () { bk[q].click(); })) return;
      /* 라) 첫 화면이면 새로 불러온다 */
      if (t === 0) {
        if (dirtyNow() && !window.confirm('입력 중인 내용이 지워질 수 있습니다.\n처음 화면으로 갈까요?')) { cur = t; push(sig(), null); return; }
        goTo(homeUrl());
      }
    } finally { cur = Math.min(t, stack.length - 1); busy = false; }
  }
  function push(s, trig) {
    cur++; stack.length = cur; stack[cur] = { sig: s, trig: trig };
    hPush(tagState(null, cur));
  }
  function afterAct(trig) {
    if (noBack || busy || appHist) return;
    var t0 = Date.now();
    if (!pending) { var pre = sig(); if (stack[cur] && stack[cur].sig !== pre) stack[cur].sig = pre; }
    pending++;
    var check = function (late) {
      if (late) pending = Math.max(0, pending - 1);
      if (busy || appHist || lastNative >= t0) return;
      var now = sig();
      if (now === stack[cur].sig) return;
      if (cur > 0 && now === stack[cur - 1].sig) { history.back(); return; }
      if (late && stack[cur].trig === trig && stack.length - 1 === cur && cur > 0) { stack[cur].sig = now; return; }
      push(now, trig);
    };
    setTimeout(function () { check(false); }, 450);
    setTimeout(function () { check(true); }, 1300);
  }
  function onAct(e) {
    if (noBack || busy || appHist || !stack.length) return;
    var t = e.target; if (!t || !t.closest) return;
    if (t.closest('[data-appnav-title]')) return;
    if (e.type === 'keydown' && e.key !== 'Enter') return;
    if (e.type === 'change' && t.tagName !== 'SELECT') return;
    var a = t.closest('a[href]');
    if (a && e.type === 'click') { var hr = a.getAttribute('href') || ''; if (hr && !/^(#|javascript:)/i.test(hr) && a.target !== '_blank') return; }
    afterAct(desc(t));
  }
  document.addEventListener('click', onAct, true);
  document.addEventListener('keydown', onAct, true);
  document.addEventListener('change', onAct, true);
  function onPop(s) {
    if (goingHome) { if (!s || !s.__an) { goingHome = false; goTo(homeUrl()); } return; }
    if (noBack || appHist) return;
    if (!s || s.__ak !== KEY) return;
    var t = s.__an | 0;
    if (t === cur) return;
    restoreTo(t);
  }
  if (GAS) { try { google.script.history.setChangeHandler(function (e) { onPop(e && e.state); }); } catch (e) {} }
  else window.addEventListener('popstate', function (ev) { onPop(ev.state); });

  /* 첫 화면으로 새로고침했는데 앱이 마지막 탭을 기억해 다른 탭이 열렸으면, 처음 HTML에 켜져 있던 탭을 눌러 준다 */
  function navText(e) { return (e.textContent || '').replace(/\s+/g, '').slice(0, 14); }
  function navOf(list) {
    var out = [];
    for (var a = 0; a < list.length && a < 300; a++) {
      var ae = list[a];
      for (var p = ae.parentElement, d = 0; p && p.tagName !== 'BODY' && d < 4; p = p.parentElement, d++)
        if (p.tagName === 'NAV' || p.getAttribute('role') === 'tablist' || NAV_RE.test(clsOf(p) + ' ' + p.id)) { out.push(ae); break; }
    }
    return out;
  }
  async function homeFix() {
    busy = true;
    try {
      if (C.homeClick) { var hc = document.querySelector(C.homeClick); if (hc) { hc.click(); await wait(400); } return; }
      var html = await (await fetch(location.href, { cache: 'force-cache' })).text();
      var doc = new DOMParser().parseFromString(html, 'text/html');
      var defs = navOf(doc.querySelectorAll(ACT_SEL)).map(navText).filter(Boolean);
      if (!defs.length) return;
      var live = navOf(document.querySelectorAll(ACT_SEL)).filter(function (e) { return rectOf(e); });
      for (var i = 0; i < live.length; i++) {
        if (defs.indexOf(navText(live[i])) >= 0) continue;
        var par = live[i].parentElement; if (!par) continue;
        var sib = par.querySelectorAll(live[i].tagName);
        for (var j = 0; j < sib.length; j++) if (defs.indexOf(navText(sib[j])) >= 0 && rectOf(sib[j])) { sib[j].click(); await wait(400); break; }
      }
    } catch (e) { } finally { busy = false; if (stack[0]) { stack[0].sig = sig(); stack[0].nav = desc(activeNav()); } }
  }

  /* ---------- 시작 ---------- */
  function boot() {
    var hf = 0; try { hf = +sessionStorage.getItem('appnav_home') || 0; sessionStorage.removeItem('appnav_home'); } catch (e) {}
    if (hf && Date.now() - hf < 20000) setTimeout(homeFix, 700);
    if (!noBack) {
      appHist = detectAppHist();
      var hs = history.state;
      if (hs && hs.__ak && hs.__ak !== KEY && hs.__an > 0) hs = null; /* 예전 화면에서 남은 기록 */
      if (GAS) hs = null;
      if (!appHist) { var ts = tagState(hs && hs.__ak ? null : hs, 0); if (ts) hReplace(ts); }
      stack = [{ sig: sig(), nav: desc(activeNav()) }];
      setTimeout(function () { if (cur === 0 && !busy) { stack[0].sig = sig(); stack[0].nav = desc(activeNav()) || stack[0].nav; } }, 1500);
    }
    markTitle();
    setTimeout(markTitle, 1200);
    setTimeout(markTitle, 3500);
    setTimeout(markTitle, 7000);
    document.addEventListener('click', function () { setTimeout(markTitle, 600); }, false);
  }
  window.__appnav = { sig: sig, stack: function () { return stack; }, cur: function () { return cur; }, title: function () { return titleEl; }, appHist: function () { return appHist; }, home: homeUrl, ver: 'v006' };
  if (document.readyState === 'complete') setTimeout(boot, 300);
  else window.addEventListener('load', function () { setTimeout(boot, 300); });
})();
