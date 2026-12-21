// UTCA 출력일보 v003 (2026-12-22): 설치용 최소 서비스워커 (저장본 안 씀, 항상 새 화면)
// 캐시 이름을 판마다 올려 옛 화면이 남지 않게 함. 같은 주소(lee1812-oss.github.io)의 다른 앱 캐시는 건드리지 않음.
const CACHE='utca-daily-v003';
self.addEventListener('install',e=>self.skipWaiting());
self.addEventListener('activate',e=>e.waitUntil(caches.keys().then(ks=>Promise.all(ks.filter(k=>k.indexOf('utca-daily-')===0&&k!==CACHE).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));
self.addEventListener('fetch',()=>{});
