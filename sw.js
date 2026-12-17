/* FlashBack Movies: keeps small posters on the phone so they download only once.
   If posters are replaced under the same file names, change v1 to v2 below. */
var C='fb-thumbs-v2',D='fb-data-v1';
self.addEventListener('install',function(){self.skipWaiting()});
self.addEventListener('activate',function(e){
  e.waitUntil(caches.keys().then(function(ks){
    return Promise.all(ks.filter(function(k){return k.indexOf('fb-thumbs-')===0&&k!==C}).map(function(k){return caches.delete(k)}));
  }).then(function(){return self.clients.claim()}));
});
self.addEventListener('fetch',function(e){
  var u=new URL(e.request.url);
  if(e.request.method==='GET'&&u.origin===location.origin&&/\/catalog\.json$/.test(u.pathname)){
    /* show the saved catalogue at once, refresh it in the background for next time */
    e.respondWith(caches.open(D).then(function(c){
      return c.match(e.request).then(function(r){
        var up=fetch(e.request).then(function(n){if(n&&n.ok)c.put(e.request,n.clone()).catch(function(){});return n});
        e.waitUntil(up.catch(function(){}));
        return r||up;
      });
    }));return;
  }
  if(e.request.method!=='GET'||u.origin!==location.origin||u.pathname.indexOf('/thumbs/')<0)return;
  e.respondWith(caches.open(C).then(function(c){
    return c.match(e.request,{ignoreVary:true}).then(function(r){
      return r||fetch(e.request).then(function(n){if(n&&n.ok)c.put(e.request,n.clone()).catch(function(){});return n});
    });
  }));
});
