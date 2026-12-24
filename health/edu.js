/* 건강일지 v067 (2026-12-24): 교육 참석 확인 서명.
   건강상태 체크 서명과 완전히 따로 동작한다(화면·저장 시트·문구 모두 별도). 교육이 끝나 관리자가 「교육 종료」를 누른 뒤에만 열리고,
   참석자 본인이 이름 → 서명으로 1번만 한다. 건강상태 서명 데이터는 읽지도 옮기지도 않는다. */
(function () {
  "use strict";
  var EDU_TEST = /[?&]edutest=1/.test(location.search) || (function () { try { return /[?&]edutest=1/.test(window.parent.location.search) } catch (e) { return false } })();
  var st = { pid: "", name: "", list: [], face: null, cur: null, busy: false, adm: null };
  var pad = { cv: null, ctx: null, len: 0, drawing: false, lx: 0, ly: 0, sx: 1 };

  function $q(id) { return document.getElementById(id) }
  function E(s) { return typeof esc === "function" ? esc(s) : String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c] }) }
  function T(m) { try { toast(m) } catch (e) { alert(m) } }
  function FD(d) { var q = String(d || "").split("-"); if (q.length < 3) return E(d); var w = ["일", "월", "화", "수", "목", "금", "토"][new Date(+q[0], +q[1] - 1, +q[2]).getDay()]; return '<span class="nw">' + q[0] + "." + q[1] + "." + q[2] + "(" + w + ")</span>" }
  function FC(s) { return s === "이름 선택" ? "본인 직접 서명" : E(s) }
  function HM(s) { return s ? String(s).slice(11, 16) : "" }
  function DT(s) { return s ? '<span class="nw">' + E(String(s).slice(5, 16).replace("-", "/")) + "</span>" : "" }
  function css() {
    if ($q("eduCss")) return;
    var c = document.createElement("style"); c.id = "eduCss";
    c.textContent = ".nw{white-space:nowrap}" +
      ".eduEnt{margin:14px 0 4px}.eduEnt button,.eduTop{min-height:54px;padding:0 18px;border-radius:14px;border:2px solid var(--pri);background:var(--card);color:var(--pri);font:inherit;font-size:17px;font-weight:800;cursor:pointer;width:100%}" +
      ".eduTop{width:auto;margin-left:10px;white-space:nowrap}" +
      "#eduOv{position:fixed;inset:0;z-index:9000;background:rgba(17,24,39,.55);display:flex;align-items:flex-end;justify-content:center}" +
      "#eduOv .eb{background:var(--card);color:var(--ink);width:100%;max-width:720px;max-height:96vh;overflow:auto;border-radius:18px 18px 0 0;padding:16px 16px calc(18px + env(safe-area-inset-bottom));font-size:17px;line-height:1.6;font-weight:600}" +
      "@media(min-width:760px){#eduOv{align-items:center}#eduOv .eb{border-radius:18px;max-height:92vh}}" +
      "#eduOv h3{margin:0 0 6px;font-size:21px;font-weight:800;color:var(--ink)}#eduOv .ev{font-size:14px;color:var(--sub);font-weight:700;margin-bottom:8px}" +
      "#eduOv .en{border-radius:12px;padding:10px 12px;margin:8px 0;background:var(--warnbg);border:2px solid var(--warn);color:var(--ink);font-weight:700}" +
      "#eduOv .en.b{background:var(--chip);border-color:var(--line)}#eduOv .en.g{background:var(--okbg);border-color:var(--ok)}#eduOv .en.r{background:var(--badbg);border-color:var(--bad)}" +
      "#eduOv button{font:inherit;font-weight:800;min-height:54px;border-radius:14px;border:2px solid var(--line);background:var(--card);color:var(--ink);padding:0 16px;cursor:pointer;font-size:17px}" +
      "#eduOv button.p{background:var(--pri);border-color:var(--pri);color:#fff}#eduOv button.ok{background:var(--ok);border-color:var(--ok);color:#fff}#eduOv button.bd{border-color:var(--bad);color:var(--bad)}#eduOv button:disabled{opacity:.45}" +
      "#eduOv .nms{display:grid;grid-template-columns:repeat(2,1fr);gap:10px;margin:10px 0}#eduOv .nms button{min-height:60px;font-size:19px}#eduOv .nms button.on{border-color:var(--pri);background:var(--chip)}" +
      "#eduOv .rowb{display:flex;gap:10px;flex-wrap:wrap;margin-top:12px}#eduOv .rowb button{flex:1;min-width:140px}" +
      "#eduOv .card{border:2px solid var(--line);border-radius:14px;padding:12px;margin:10px 0;background:var(--card)}" +
      "#eduOv .card .t{font-size:19px;font-weight:800;line-height:1.4}#eduOv .card .m{font-size:15px;color:var(--sub);font-weight:700;margin:2px 0 6px}" +
      "#eduOv .chip{display:inline-block;border-radius:999px;padding:2px 12px;font-size:15px;font-weight:800;margin-right:6px;white-space:nowrap}" +
      "#eduOv .card .t .chip{display:table;margin:0 0 6px;line-height:1.5}#eduOv .chip.o{background:var(--warnbg);color:var(--ink);border:2px solid var(--warn)}#eduOv .chip.d{background:var(--okbg);color:var(--ink);border:2px solid var(--ok)}#eduOv .chip.x{background:var(--chip);color:var(--sub);border:2px solid var(--line)}" +
      "#eduOv label{display:block;font-size:16px;font-weight:800;margin:10px 0 4px}#eduOv input,#eduOv select,#eduOv textarea{font:inherit;font-size:17px;font-weight:700;min-height:50px;border-radius:12px;border:2px solid var(--line);padding:6px 12px;width:100%;background:var(--card);color:var(--ink)}" +
      "#eduOv .two{display:grid;grid-template-columns:1fr 1fr;gap:10px}#eduOv .chk{display:flex;align-items:center;gap:10px;min-height:48px;font-size:17px;font-weight:700;margin:2px 0}#eduOv .chk input{width:26px;min-height:26px;height:26px}" +
      "#eduOv .pad{position:relative;border:2px solid var(--ink);border-radius:14px;background:#fff;height:210px;margin:10px 0;touch-action:none}#eduOv .pad canvas{width:100%;height:100%;display:block;border-radius:12px;touch-action:none}" +
      "#eduOv .pad .ph{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;color:#778;font-size:19px;font-weight:700;pointer-events:none}" +
      "#eduOv table{width:100%;border-collapse:collapse;font-size:16px}#eduOv th,#eduOv td{border:1px solid var(--line);padding:6px 8px;text-align:left;vertical-align:middle}#eduOv th{background:var(--chip)}#eduOv td img{height:44px;max-width:150px;background:#fff;border-radius:4px}" +
      "#eduOv .stm{font-size:18px;line-height:1.7;font-weight:700;border-left:6px solid var(--pri);padding:6px 12px;margin:10px 0;background:var(--chip);border-radius:8px}";
    document.head.appendChild(c);
  }
  function ov(html) {
    css(); var o = $q("eduOv");
    if (!o) { o = document.createElement("div"); o.id = "eduOv"; document.body.appendChild(o) }
    o.innerHTML = '<div class="eb">' + html + "</div>"; return o;
  }
  function closeOv() { var o = $q("eduOv"); if (o) o.remove(); try { padOff() } catch (e) { } }
  function bind(map) { Object.keys(map).forEach(function (id) { var e = $q(id); if (e) e.onclick = map[id] }) }
  function sess() { return (typeof K !== "undefined") ? K : "" }
  function call(fn) { var a = [].slice.call(arguments, 1); return api.apply(null, [fn].concat(a)) }
  function fail() { try { unbusy() } catch (e) { } T("연결이 불안정해요. 잠시 후 다시 해 주세요") }

  /* ================= 직원: 교육 참석 확인 서명 ================= */
  function openStaff() {
    st.pid = ""; st.name = ""; st.face = null;
    var roster = (typeof S !== "undefined" && S.roster) ? S.roster.slice() : [];
    var last = ""; try { last = localStorage.getItem("hl_pid") || "" } catch (e) { }
    var h = '<h3>📝 교육 참석 확인 서명</h3><div class="ev">교육이 끝난 뒤에 하는 서명 · 건강상태 체크 서명과는 별개예요</div>' +
      '<div class="en b">교육에 <b>직접 참석한 본인</b>만 서명해 주세요. 교육이 끝나고 담당자가 「교육 종료」를 누르면 서명이 열려요.</div>' +
      '<div style="font-weight:800;margin-top:8px">1. 이름을 눌러 주세요</div><div class="nms">' +
      roster.map(function (p) { return '<button data-pid="' + E(p.id) + '"' + (p.id === last ? ' class="on"' : "") + ">" + E(p.name) + "</button>" }).join("") +
      (EDU_TEST ? '<button data-pid="ptest">시험자(가상)</button>' : "") + '</div><div class="rowb"><button id="eduX">닫기</button></div>';
    var o = ov(h);
    o.querySelectorAll("[data-pid]").forEach(function (b) { b.onclick = function () { pickName(b.getAttribute("data-pid")) } });
    bind({ eduX: closeOv });
  }
  function pickName(pid) {
    var p = (typeof person === "function") ? person(pid) : null;
    st.pid = pid; st.name = p ? p.name : (pid === "ptest" ? "시험자(가상)" : "");
    st.face = null;
    var go = function () {
      st.face = (typeof PH !== "undefined" && PH.face && PH.face.pid === pid) ? { ok: 1, d: Math.round(PH.face.d * 100) / 100, en: PH.face.en ? 1 : 0 } : null;
      loadList();
    };
    try {   // 이 휴대폰에 얼굴 확인이 설정된 분만 얼굴 확인(실패해도 평소처럼 진행). 새로 등록하라고 묻지 않는다
      if (pid !== "ptest" && typeof faceAvail === "function" && faceAvail() && typeof faceGet === "function" && faceGet(pid) && typeof faceGate === "function") { faceGate(pid, go); return }
    } catch (e) { }
    go();
  }
  function loadList() {
    busy("교육 목록 불러오는 중…");
    call("apiEduList", sess(), st.pid, EDU_TEST).then(function (r) {
      unbusy();
      if (!r || !r.ok) { T((r && r.msg) || "불러오지 못했어요"); return }
      st.list = r.list; drawList();
    }).catch(fail);
  }
  function drawList() {
    var h = '<h3>📝 ' + E(st.name) + ' 님 교육 목록</h3><div class="ev">최근 30일 · 교육 참석 확인 서명</div>';
    if (!st.list.length) h += '<div class="en b">아직 열린 교육이 없어요. 교육이 시작되면 담당자가 「교육 열기」를 해요.</div>';
    st.list.forEach(function (e, i) {
      var chip, act;
      if (e.mine) { chip = '<span class="chip d">✓ 서명 완료</span>'; act = '<div class="en g">서명 완료 · ' + DT(e.mine.at) + (e.mine.late ? " · 지연 서명" : "") + "</div>" }
      else if (e.status === "종료") { chip = '<span class="chip o">서명 필요</span>'; act = '<button class="p" data-i="' + i + '" style="width:100%">✍ 서명하러 가기</button>' }
      else { chip = '<span class="chip x">교육 진행 중</span>'; act = '<div class="en b">교육이 끝나고 「교육 종료」가 눌린 뒤에 서명할 수 있어요</div>' }
      h += '<div class="card"><div class="t">' + chip + E(e.title) + '</div><div class="m">' + FD(e.date) + ' · <span class="nw">' + E(e.start) + "~" + E(e.end) + "</span> · " + E(e.kind) + " · 서명 " + e.n + "/" + e.total + "명</div>" + act + "</div>";
    });
    h += '<div class="rowb"><button id="eduBk">← 이름 다시 고르기</button><button id="eduRf">새로고침</button><button id="eduX">닫기</button></div>';
    var o = ov(h);
    o.querySelectorAll("[data-i]").forEach(function (b) { b.onclick = function () { drawSign(st.list[+b.getAttribute("data-i")]) } });
    bind({ eduBk: openStaff, eduRf: loadList, eduX: closeOv });
  }
  function drawSign(e) {
    st.cur = e;
    var h = '<h3>✍ 교육 참석 확인 서명</h3><div class="ev">' + E(st.name) + " 님 · 건강상태 체크 서명이 아니에요</div>" +
      '<div class="card"><div class="t">' + E(e.title) + '</div><div class="m">' + FD(e.date) + ' · <span class="nw">' + E(e.start) + "~" + E(e.end) + "</span> · " + E(e.kind) + "</div></div>" +
      '<div class="stm">저는 위 교육에 <b>직접 참석</b>했음을 확인하며, 아래에 <b>제 서명</b>을 합니다.</div>' +
      '<div class="en r">참석하지 않았거나 본인이 아니면 서명하지 마세요. 저장된 서명은 고칠 수 없고, 정정은 담당자만 사유를 적어 할 수 있어요.</div>' +
      '<div class="pad" id="eduPad"><canvas id="eduCv"></canvas><div class="ph" id="eduPd">여기에 서명해 주세요</div></div>' +
      '<div class="rowb"><button id="eduClr">다시 쓰기</button><button id="eduSend" class="ok" disabled>서명하고 제출</button></div><div class="rowb"><button id="eduBk">← 목록으로</button></div>';
    ov(h); padOn();
    bind({ eduClr: function () { padReset() }, eduSend: send, eduBk: drawList });
  }
  /* 서명판 (건강상태 서명판과 따로 쓰는 자체 판) */
  function padOn() {
    var cv = $q("eduCv"); pad.cv = cv; padReset();
    cv.addEventListener("pointerdown", function (e) {
      e.preventDefault(); try { cv.setPointerCapture(e.pointerId) } catch (x) { }
      var p = pt(e); pad.drawing = true; pad.lx = p.x; pad.ly = p.y; pad.ctx.beginPath(); pad.ctx.arc(p.x, p.y, 1.5 * pad.sx, 0, 6.3); pad.ctx.fill(); var ph = $q("eduPd"); if (ph) ph.style.display = "none";
    });
    cv.addEventListener("pointermove", function (e) {
      if (!pad.drawing) return; e.preventDefault(); var p = pt(e);
      pad.ctx.beginPath(); pad.ctx.moveTo(pad.lx, pad.ly); pad.ctx.lineTo(p.x, p.y); pad.ctx.stroke();
      pad.len += Math.sqrt((p.x - pad.lx) * (p.x - pad.lx) + (p.y - pad.ly) * (p.y - pad.ly)) / pad.sx; pad.lx = p.x; pad.ly = p.y; var b = $q("eduSend"); if (b) b.disabled = !(pad.len >= 80) || st.busy;
    });
    var up = function () { if (!pad.drawing) return; pad.drawing = false; var b = $q("eduSend"); if (b) b.disabled = !(pad.len >= 80) || st.busy };
    cv.addEventListener("pointerup", up); cv.addEventListener("pointercancel", up);
  }
  function padOff() { pad.cv = null; pad.ctx = null; pad.len = 0 }
  function pt(e) { var r = pad.cv.getBoundingClientRect(); return { x: (e.clientX - r.left) * pad.sx, y: (e.clientY - r.top) * pad.sx } }
  function padReset() {
    var cv = pad.cv; if (!cv) return; var r = cv.getBoundingClientRect(), dpr = Math.min(window.devicePixelRatio || 1, 3);
    cv.width = Math.max(1, Math.round(r.width * dpr)); cv.height = Math.max(1, Math.round(r.height * dpr)); pad.sx = dpr;
    pad.ctx = cv.getContext("2d"); pad.ctx.lineWidth = 3.2 * dpr; pad.ctx.lineCap = "round"; pad.ctx.lineJoin = "round"; pad.ctx.strokeStyle = "#111"; pad.ctx.fillStyle = "#111";
    pad.len = 0; pad.drawing = false; var ph = $q("eduPd"); if (ph) ph.style.display = ""; var b = $q("eduSend"); if (b) b.disabled = true;
  }
  function sigData() {
    var W = 360, H = Math.round(360 * pad.cv.height / pad.cv.width), o = document.createElement("canvas"); o.width = W; o.height = H;
    var c = o.getContext("2d"); c.fillStyle = "#fff"; c.fillRect(0, 0, W, H); c.drawImage(pad.cv, 0, 0, W, H);
    var u = o.toDataURL("image/png"); if (u.length > 42000) u = o.toDataURL("image/jpeg", 0.6); return u;
  }
  function send() {
    if (st.busy || pad.len < 80) return; st.busy = true; var b = $q("eduSend"); if (b) { b.disabled = true; b.textContent = "제출 중…" }
    var ua = ("[" + (typeof VER !== "undefined" ? VER : "") + "] " + (navigator.userAgent || "")).slice(0, 120);
    call("apiEduSign", sess(), st.cur.id, st.pid, sigData(), ua, (typeof VER !== "undefined" ? VER : ""), st.face).then(function (r) {
      st.busy = false;
      if (r && r.ok) { done(r); return }
      T((r && r.msg) || "저장하지 못했어요");
      if (r && (r.dup || r.notEnded)) { loadList(); return }
      var b2 = $q("eduSend"); if (b2) { b2.textContent = "서명하고 제출"; b2.disabled = pad.len < 80 }
    }).catch(function () { st.busy = false; var b3 = $q("eduSend"); if (b3) { b3.textContent = "서명하고 제출"; b3.disabled = pad.len < 80 } T("연결이 불안정해요. 한 번 더 눌러 주세요") });
  }
  function done(r) {
    ov('<h3>✅ 교육 참석 서명 완료</h3><div class="en g">' + E(st.name) + " 님 · " + E(st.cur.title) + "<br>서명 시각 " + DT(r.at) + (r.late ? " · 지연 서명(교육 종료 다음 날 이후)" : "") + '</div>' +
      '<div class="en b">이 서명은 <b>교육 참석 기록</b>으로만 저장돼요. 오늘 건강상태 체크 기록과는 별개예요. 잘못 서명했으면 담당자에게 알려 주세요.</div>' +
      '<div class="rowb"><button id="eduBk" class="p">교육 목록으로</button><button id="eduX">닫기</button></div>');
    bind({ eduBk: loadList, eduX: closeOv });
  }

  /* ================= 관리자: 교육 열기·종료·명단 ================= */
  function tok() { return (typeof TOKEN !== "undefined") ? TOKEN : "" }
  function exp(r) { try { if (typeof expired === "function" && expired(r)) { closeOv(); return true } } catch (e) { } return !!(r && r.expired) }
  function openAdmin() {
    if (!tok()) { T("관리자 로그인 후 열 수 있어요"); return }
    busy("교육 목록 불러오는 중…");
    call("apiEduAdminList", sess(), tok()).then(function (r) {
      unbusy(); if (exp(r)) return; if (!r || !r.ok) { T((r && r.msg) || "불러오지 못했어요"); return }
      st.adm = r; drawAdmin();
    }).catch(fail);
  }
  function drawAdmin() {
    var r = st.adm, h = '<h3>📚 교육 참석 서명 관리</h3><div class="ev">교육 열기 → (교육 진행) → 교육 종료 → 참석자 본인 서명 → 참석 명단 인쇄 · 최근 60일</div>' +
      '<div class="rowb"><button id="eduNew" class="p">＋ 새 교육 열기</button><button id="eduRf">새로고침</button><button id="eduX">닫기</button></div>';
    if (!r.list.length) h += '<div class="en b">열어 둔 교육이 없어요. 교육을 시작할 때 「새 교육 열기」를 눌러 주세요.</div>';
    r.list.forEach(function (e, i) {
      var chip = e.status === "열림" ? '<span class="chip o">열림(교육 중)</span>' : e.status === "종료" ? '<span class="chip d">종료·서명 열림</span>' : '<span class="chip x">취소</span>';
      var bt = "";
      if (e.status === "열림") bt = '<button class="p" data-a="close" data-i="' + i + '">교육 종료 (서명 열기)</button><button class="bd" data-a="cancel" data-i="' + i + '">취소</button>';
      else if (e.status === "종료") bt = '<button class="p" data-a="roster" data-i="' + i + '">참석 명단 보기·인쇄</button>' + (e.n < e.total ? '<button data-a="makeup" data-i="' + i + '">미서명자 보충 교육</button>' : "");
      h += '<div class="card"><div class="t">' + chip + E(e.title) + (e.test ? "" : "") + '</div><div class="m">' + FD(e.date) + ' · <span class="nw">' + E(e.start) + "~" + E(e.end) + "</span> · " + E(e.kind) + " · 서명 " + e.n + "/" + e.total + "명" + (e.closedAt ? " · 종료 " + DT(e.closedAt) : "") + (e.ref ? " · 보충(" + E(e.ref) + ")" : "") + '</div><div class="rowb">' + bt + "</div></div>";
    });
    var o = ov(h);
    o.querySelectorAll("[data-a]").forEach(function (b) { b.onclick = function () { adminAct(b.getAttribute("data-a"), r.list[+b.getAttribute("data-i")]) } });
    bind({ eduNew: function () { drawForm() }, eduRf: openAdmin, eduX: closeOv });
  }
  function adminAct(a, e) {
    if (a === "close") {
      if (!confirm("「" + e.title + "」 교육이 끝났나요?\n종료하면 참석자들이 본인 서명을 할 수 있어요.\n교육 중이면 누르지 마세요.")) return;
      busy("종료 처리 중…");
      call("apiEduClose", sess(), tok(), e.id).then(function (r) { unbusy(); if (exp(r)) return; T(r && r.ok ? "교육을 종료했어요. 이제 서명할 수 있어요" : ((r && r.msg) || "실패")); openAdmin() }).catch(fail);
    } else if (a === "cancel") {
      var w = prompt("취소 사유를 적어 주세요 (예: 일정 변경)"); if (!w) return;
      busy("취소 중…"); call("apiEduCancel", sess(), tok(), e.id, w).then(function (r) { unbusy(); if (exp(r)) return; T(r && r.ok ? "취소했어요" : ((r && r.msg) || "실패")); openAdmin() }).catch(fail);
    } else if (a === "roster") showRoster(e.id);
    else if (a === "makeup") { busy("명단 확인 중…"); call("apiEduRoster", sess(), tok(), e.id).then(function (r) { unbusy(); if (exp(r)) return; if (!r || !r.ok) { T((r && r.msg) || "실패"); return } drawForm({ ref: e.id, title: "[보충] " + e.title.replace(/^\[보충\]\s*/, ""), kind: e.kind, targets: r.missing.map(function (x) { return x.pid }) }) }).catch(fail) }
  }
  function drawForm(pre) {
    pre = pre || {}; var t = st.adm.today, ro = st.adm.roster;
    var h = '<h3>＋ 새 교육 열기</h3><div class="ev">교육을 시작할 때 만들고, 끝나면 「교육 종료」를 눌러 주세요</div>' +
      '<label>교육 날짜</label><input type="date" id="fD" value="' + t + '" max="' + t + '">' +
      '<label>교육명</label><input type="text" id="fT" maxlength="60" placeholder="예: 2026년 12월 위생·HACCP 정기교육" value="' + E(pre.title || "") + '">' +
      '<label>종류</label><select id="fK">' + ["HACCP", "위생", "안전", "기타"].map(function (k) { return "<option" + (k === pre.kind ? " selected" : "") + ">" + k + "</option>" }).join("") + "</select>" +
      '<div class="two"><div><label>시작 예정</label><input type="time" id="fS" value="09:00"></div><div><label>종료 예정</label><input type="time" id="fN" value="10:00"></div></div>' +
      '<label>대상자</label><div class="chk"><input type="checkbox" id="fAll"' + (pre.targets ? "" : " checked") + '><span>전원</span></div><div id="fWho">' +
      ro.map(function (p) { return '<div class="chk"><input type="checkbox" data-w="' + E(p.id) + '"' + (pre.targets && pre.targets.indexOf(p.id) >= 0 ? " checked" : "") + "><span>" + E(p.name) + "</span></div>" }).join("") + "</div>" +
      (EDU_TEST ? '<div class="chk"><input type="checkbox" id="fTest" checked><span>[시험] 시험 교육으로 만들기</span></div>' : "") +
      '<div class="rowb"><button id="fBk">← 목록</button><button id="fOk" class="p">교육 열기</button></div>';
    ov(h);
    var all = $q("fAll"), who = $q("fWho"), sync = function () { who.style.display = all.checked ? "none" : "block" }; all.onchange = sync; sync();
    bind({
      fBk: drawAdmin, fOk: function () {
        var tg = all.checked ? [] : [].slice.call(document.querySelectorAll("#fWho [data-w]")).filter(function (x) { return x.checked }).map(function (x) { return x.getAttribute("data-w") });
        if (!all.checked && !tg.length) { T("대상자를 한 명 이상 골라 주세요"); return }
        var o = { date: $q("fD").value, title: $q("fT").value, kind: $q("fK").value, start: $q("fS").value, end: $q("fN").value, targets: tg, ref: pre.ref || "", test: !!($q("fTest") && $q("fTest").checked) };
        busy("교육 여는 중…");
        call("apiEduOpen", sess(), tok(), o).then(function (r) { unbusy(); if (exp(r)) return; if (!r || !r.ok) { T((r && r.msg) || "실패"); return } T("교육을 열었어요 (" + r.id + ")"); openAdmin() }).catch(fail);
      }
    });
  }
  function showRoster(id) {
    busy("참석 명단 불러오는 중…");
    call("apiEduRoster", sess(), tok(), id).then(function (r) {
      unbusy(); if (exp(r)) return; if (!r || !r.ok) { T((r && r.msg) || "실패"); return }
      st.ro = r; drawRoster();
    }).catch(fail);
  }
  function drawRoster() {
    var r = st.ro, e = r.edu;
    var h = '<h3>참석 명단 · ' + E(e.title) + '</h3><div class="ev">' + FD(e.date) + " · " + E(e.kind) + " · 서명 " + r.n + "/" + r.total + "명 · 종료 " + DT(e.closedAt) + "</div>" +
      '<table><tr><th>이름</th><th>서명</th><th>서명 일시</th><th>확인</th><th></th></tr>' +
      r.rows.map(function (s, i) { var ok = s.status === "정상"; return "<tr" + (ok ? "" : ' style="opacity:.6"') + "><td><b>" + E(s.name) + "</b></td><td>" + (s.sig ? '<img src="' + E(s.sig) + '" alt="서명">' : "") + "</td><td>" + DT(s.at) + (s.late ? "<br>지연" : "") + "</td><td>" + FC(s.face) + (ok ? "" : "<br>무효: " + E(s.why)) + "</td><td>" + (ok ? '<button class="bd" data-v="' + i + '" style="min-height:44px;font-size:15px;padding:0 8px">정정</button>' : "") + "</td></tr>" }).join("") + "</table>" +
      (r.missing.length ? '<div class="en">미서명 ' + r.missing.length + "명: <b>" + r.missing.map(function (x) { return E(x.name) }).join(", ") + "</b><br>서명이 없는 분은 보충 교육 대상이에요 (직원 대신 서명하지 않아요)</div>" : '<div class="en g">대상자 전원이 서명했어요</div>') +
      '<div class="rowb"><button id="rP" class="p">참석 명단 인쇄 / PDF 저장</button><button id="rF">HTML 파일로 저장</button></div><div class="rowb"><button id="rBk">← 목록</button><button id="eduX">닫기</button></div>';
    var o = ov(h);
    o.querySelectorAll("[data-v]").forEach(function (b) {
      b.onclick = function () {
        var s = r.rows[+b.getAttribute("data-v")], w = prompt(s.name + " 님 서명을 정정(무효 처리)합니다.\n앞 서명은 기록에 그대로 남고, 같은 분이 다시 서명할 수 있어요.\n정정 사유를 적어 주세요:"); if (!w) return;
        busy("정정 중…"); call("apiEduVoid", sess(), tok(), e.id, s.pid, w).then(function (x) { unbusy(); if (exp(x)) return; T(x && x.ok ? "정정(무효) 처리했어요" : ((x && x.msg) || "실패")); showRoster(e.id) }).catch(fail);
      };
    });
    bind({ rP: function () { printDoc(rosterDoc()) }, rF: function () { try { saveFile("교육참석명단_" + e.date.replace(/-/g, "") + "_" + e.id + ".html", rosterDoc(), "text/html") } catch (x) { T("파일 저장에 실패했어요") } }, rBk: openAdmin, eduX: closeOv });
  }
  function rosterDoc() {   /* 교육훈련 기록일지에 붙이는 참석 명단 (A4 세로) */
    var r = st.ro, e = r.edu, ok = r.rows.filter(function (s) { return s.status === "정상" }), bad = r.rows.filter(function (s) { return s.status !== "정상" });
    var cs = "@page{size:A4 portrait;margin:10mm}*{box-sizing:border-box}body{margin:0;color:#000;font-family:'Malgun Gothic','Apple SD Gothic Neo',sans-serif;font-size:14px;word-break:keep-all;line-break:strict;-webkit-print-color-adjust:exact;print-color-adjust:exact}" +
      ".np{padding:10px;background:#eef;text-align:center}.np button{font:inherit;font-size:16px;padding:10px 18px}@media print{.np{display:none}}" +
      "h1{margin:0 0 2px;font-size:22px;border-bottom:3px solid #2F72D6;padding-bottom:6px}.sub{color:#333;margin:4px 0 10px;font-size:13px}" +
      "table{width:100%;border-collapse:collapse;margin:8px 0;page-break-inside:auto}tr{page-break-inside:avoid}th,td{border:1px solid #222;padding:5px 7px;text-align:center;vertical-align:middle}th{background:#EDF1FB}" +
      "td.l{text-align:left}img{height:42px;max-width:160px}.nw{white-space:nowrap}.nt{font-size:12.5px;line-height:1.6;margin-top:8px}.sg td{height:50px}.sg th{width:33%}";
    var info = '<table><tr><th style="width:18%">교육명</th><td class="l" colspan="3"><b>' + E(e.title) + '</b></td></tr><tr><th>교육 일자</th><td>' + FD(e.date) + '</td><th style="width:18%">종류</th><td>' + E(e.kind) + '</td></tr>' +
      '<tr><th>예정 시간</th><td><span class="nw">' + E(e.start) + " ~ " + E(e.end) + '</span></td><th>교육 종료 처리</th><td><span class="nw">' + E(e.closedAt) + '</span></td></tr><tr><th>대상 / 서명</th><td colspan="3">대상 ' + r.total + "명 · 서명 " + r.n + "명 · 미서명 " + r.missing.length + "명 · 교육 ID " + E(e.id) + (e.ref ? " · 보충 교육(원본 " + E(e.ref) + ")" : "") + "</td></tr></table>";
    var tb = '<table><tr><th style="width:7%">번호</th><th style="width:17%">성명</th><th>참석자 본인 서명</th><th style="width:22%">서명 일시</th><th style="width:17%">본인 확인</th><th style="width:10%">비고</th></tr>' +
      (ok.length ? ok.map(function (s, i) { return "<tr><td>" + (i + 1) + "</td><td><b>" + E(s.name) + "</b></td><td>" + (s.sig ? '<img src="' + E(s.sig) + '" alt="">' : "") + '</td><td><span class="nw">' + E(s.at.slice(0, 16)) + "</span></td><td>" + FC(s.face) + "</td><td>" + (s.late ? "지연 서명" : "-") + "</td></tr>" }).join("") : '<tr><td colspan="6">서명 없음</td></tr>') + "</table>";
    var ms = r.missing.length ? '<table><tr><th style="width:7%">번호</th><th style="width:20%">미서명자</th><th>조치(보충 교육 일시 등 · 담당자 기재)</th></tr>' + r.missing.map(function (x, i) { return "<tr><td>" + (i + 1) + "</td><td>" + E(x.name) + '</td><td class="l">&nbsp;</td></tr>' }).join("") + "</table>" : "";
    var bd = bad.length ? '<div class="nt"><b>정정(무효) 처리된 서명</b>: ' + bad.map(function (s) { return E(s.name) + " (" + E(s.whyAt.slice(0, 16)) + " · 사유: " + E(s.why) + ")" }).join(" / ") + " — 앞 서명은 시트에 그대로 보관돼 있습니다.</div>" : "";
    var nt = '<div class="nt">※ 이 명단의 서명은 교육이 끝난 뒤(교육 종료 처리 후) 참석자 본인이 건강일지 앱의 「교육 참석 확인 서명」에서 직접 한 것입니다.<br>※ 건강상태 확인 서명과는 별도 화면·별도 시트에 저장되며, 건강상태 서명을 옮겨 쓰지 않았습니다.<br>※ 서명 일시·기기·앱 버전은 서버에 자동 저장되며 저장 후 수정할 수 없습니다(정정은 사유와 이력이 남습니다).</div>';
    var ap = '<table class="sg" style="margin-top:12px"><tr><th>작성(교육 담당)</th><th>검토</th><th>승인</th></tr><tr><td>&nbsp;</td><td>&nbsp;</td><td>&nbsp;</td></tr></table>';
    var ft = '<div class="nt">출력 ' + new Date().toLocaleString("ko-KR") + " · 건강일지 앱 " + E(typeof VER !== "undefined" ? VER : "") + " · 빵을그리다 주식회사</div>";
    return '<!doctype html><html lang="ko"><head><meta charset="utf-8"><title>교육 참석 명단 ' + E(e.id) + "</title><style>" + cs + '</style></head><body><div class="np"><button onclick="window.print()">인쇄 / PDF 저장</button></div><h1>교육 참석 명단</h1><div class="sub">교육훈련 기록일지 첨부 · 참석자 본인 서명(교육 종료 후 전산 서명)</div>' + info + tb + ms + bd + nt + ap + ft + "</body></html>";
  }

  /* ================= 연결: 단추 누르면 열기 ================= */
  document.addEventListener("click", function (ev) {
    var t = ev.target && ev.target.closest ? ev.target.closest("[data-edu]") : null; if (!t) return;
    ev.preventDefault(); ev.stopPropagation();
    var a = t.getAttribute("data-edu"); if (a === "staff") openStaff(); else if (a === "admin") openAdmin();
  }, true);
  try { css() } catch (e) { }
  window.EDU = { staff: openStaff, admin: openAdmin, version: "v067" };
})();
