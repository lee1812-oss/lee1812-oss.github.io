/* 접속 기록·무단 복제 안내 v002 (2026-12-07, 2026-12-22 앱 공통 길잡이 appnav.js 같이 불러옴) */
(function () {
  /* 0) 앱 공통 길잡이: 제목 누르면 첫 화면, ← 누르면 바로 전 단계 (끄기: <meta name="appnav" content="off">) */
  try {
    if (!window.__appnavLoaded && !/(^|\/)(test|privacy|404)(\.html|\/|$)/i.test(location.pathname || '/')) {
      var an = document.createElement('script'); an.src = 'https://lee1812-oss.github.io/appnav.js?v=001'; an.async = true;
      (document.head || document.documentElement).appendChild(an);
    }
  } catch (e) {}
  try {
    var EP = 'https://script.google.com/macros/s/AKfycbw9QUjsre50e4r8SsKjWdcYElbyEX4pL7TF2lrW000QJIjBIEIyzcIenAvQs97v69zXmA/exec';
    var path = location.pathname || '/';
    if (/(^|\/)(test|privacy|404)(\.html|\/|$)/i.test(path)) return;
    var ls = null; try { ls = window.localStorage; ls.setItem('vl_t', '1'); } catch (e) { ls = null; }
    var get = function (k) { try { return ls ? ls.getItem(k) : null; } catch (e) { return null; } };
    var set = function (k, v) { try { if (ls) ls.setItem(k, v); } catch (e) {} };

    /* 1) 처음 여는 기기에만 한 번 안내 */
    if (!get('vl_notice_v1')) {
      var show = function () {
        if (!document.body) return;
        var b = document.createElement('div');
        b.setAttribute('role', 'status');
        b.style.cssText = 'position:fixed;left:50%;bottom:20px;transform:translateX(-50%);z-index:2147483647;max-width:92vw;width:560px;box-sizing:border-box;background:#0D1C42;color:#FCF1D0;padding:16px 20px;border-radius:12px;box-shadow:0 6px 24px rgba(0,0,0,.35);font:600 17px/1.5 -apple-system,"Pretendard","Malgun Gothic",sans-serif;word-break:keep-all;cursor:pointer';
        b.innerHTML = '이 앱의 화면과 코드는 무단 복제·배포·이용을 금지합니다.<br>보안을 위해 접속 기록(시각·기기·접속 주소)이 저장됩니다.<div style="margin-top:6px;font-weight:400;font-size:15px;opacity:.85">누르면 닫힙니다</div>';
        b.onclick = function () { if (b.parentNode) b.parentNode.removeChild(b); };
        document.body.appendChild(b);
        setTimeout(function () { if (b.parentNode) b.parentNode.removeChild(b); }, 8000);
        set('vl_notice_v1', String(Date.now()));
      };
      if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', show); else show();
    }

    /* 2) 접속 기록 (같은 기기·같은 화면은 30분에 한 번) */
    var app = location.host + path;
    var key = 'vl_last_' + app;
    var now = Date.now();
    if (now - (+get(key) || 0) < 30 * 60 * 1000) return;
    set(key, String(now));
    var did = get('vl_dev');
    if (!did) { did = Math.random().toString(36).slice(2, 10); set('vl_dev', did); }
    var ua = navigator.userAgent || '';
    var os = (/iPad/.test(ua) || (/Macintosh/.test(ua) && 'ontouchend' in document)) ? 'iPad' : /iPhone/.test(ua) ? 'iPhone' : /Android/.test(ua) ? ('Android' + (/Mobile/.test(ua) ? ' 폰' : ' 태블릿')) : /Windows/.test(ua) ? 'Windows PC' : /Mac OS X/.test(ua) ? 'Mac' : /Linux/.test(ua) ? 'Linux' : '기타';
    var br = /SamsungBrowser/.test(ua) ? '삼성 인터넷' : /KAKAOTALK/.test(ua) ? '카카오톡 안' : /NAVER/.test(ua) ? '네이버 앱' : /Edg\//.test(ua) ? 'Edge' : /Whale/.test(ua) ? '웨일' : /CriOS|Chrome/.test(ua) ? 'Chrome' : /Safari/.test(ua) ? 'Safari' : /Firefox/.test(ua) ? 'Firefox' : '기타';
    var ref = ''; try { if (document.referrer) { var a = document.createElement('a'); a.href = document.referrer; ref = a.host + a.pathname; } } catch (e) {}
    var enc = encodeURIComponent;
    var send = function (ip) {
      var q = 'u=' + enc(location.protocol + '//' + app) + '&t=' + enc((document.title || '').slice(0, 120)) + '&d=' + enc(did) + '&os=' + enc(os) + '&br=' + enc(br) + '&sc=' + enc(screen.width + 'x' + screen.height) + '&ip=' + enc(ip || '') + '&r=' + enc(ref) + '&l=' + enc(navigator.language || '');
      try { fetch(EP + '?' + q, { mode: 'no-cors', keepalive: true }).catch(function () {}); } catch (e) { try { new Image().src = EP + '?' + q; } catch (e2) {} }
    };
    var done = false;
    var fin = function (ip) { if (done) return; done = true; send(ip); };
    try {
      fetch('https://api.ipify.org?format=json').then(function (r) { return r.json(); }).then(function (j) { fin(j && j.ip); }).catch(function () { fin(''); });
      setTimeout(function () { fin(''); }, 4000);
    } catch (e) { fin(''); }
  } catch (e) {}
})();
