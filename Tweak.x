#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <objc/runtime.h>

@interface __NSURLSessionLocal : NSURLSession
@end

static NSString * const kSafari165UA =
    @"Mozilla/5.0 (iPhone; CPU iPhone OS 16_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.5 Mobile/15E148 Safari/604.1";

static NSString * const kHighVersionPolyfillsJS =
    @"(function(){"
    @"if(window.__s165Poly)return;window.__s165Poly=1;"
    @"function def(obj,key,val){try{if(obj&&!(key in obj)){Object.defineProperty(obj,key,{configurable:true,writable:true,value:val});}}catch(e){}}"
    // 1. Promise.withResolvers (iOS 17.4)
    @"try{if(typeof Promise==='function'&&!Promise.withResolvers){"
    @"Promise.withResolvers=function(){var r,j;var p=new this(function(res,rej){r=res;j=rej;});return{promise:p,resolve:r,reject:j};};"
    @"}}catch(e){}"
    // 2. Object.groupBy & Map.groupBy (iOS 17.4)
    @"try{if(!Object.groupBy){Object.groupBy=function(items,cb){var o=Object.create(null),i=0;for(var it of items){var k=cb(it,i++);if(o[k])o[k].push(it);else o[k]=[it];}return o;};}}catch(e){}"
    @"try{if(typeof Map==='function'&&!Map.groupBy){Map.groupBy=function(items,cb){var m=new Map(),i=0;for(var it of items){var k=cb(it,i++);var a=m.get(k);if(a)a.push(it);else m.set(k,[it]);}return m;};}}catch(e){}"
    // 3. Array.fromAsync (iOS 16.4)
    @"try{if(!Array.fromAsync){Array.fromAsync=async function(items,mapFn,thisArg){var res=[],i=0;"
    @"if(items&&(items[Symbol.asyncIterator]||items[Symbol.iterator])){for await(var v of items){res.push(mapFn?await mapFn.call(thisArg,v,i):v);i++;}}"
    @"else if(items&&typeof items.length==='number'){for(var j=0;j<items.length;j++){var val=await items[j];res.push(mapFn?await mapFn.call(thisArg,val,j):val);}}"
    @"return res;};}}catch(e){}"
    // 4. Array & TypedArray immutable/search methods (iOS 16.0-16.4)
    @"try{var ap=Array.prototype;"
    @"def(ap,'toReversed',function(){return Array.prototype.slice.call(this).reverse();});"
    @"def(ap,'toSorted',function(fn){return Array.prototype.slice.call(this).sort(fn);});"
    @"def(ap,'toSpliced',function(){var a=Array.prototype.slice.call(this);a.splice.apply(a,arguments);return a;});"
    @"def(ap,'with',function(idx,val){var a=Array.prototype.slice.call(this),i=idx<0?a.length+idx:idx;if(i<0||i>=a.length)throw new RangeError('Invalid index');a[i]=val;return a;});"
    @"def(ap,'findLast',function(fn,t){for(var i=this.length-1;i>=0;i--){if(fn.call(t,this[i],i,this))return this[i];}});"
    @"def(ap,'findLastIndex',function(fn,t){for(var i=this.length-1;i>=0;i--){if(fn.call(t,this[i],i,this))return i;}return -1;});"
    @"}catch(e){}"
    // 5. Set methods (iOS 17.0)
    @"try{if(typeof Set==='function'){var sp=Set.prototype;"
    @"def(sp,'union',function(o){var r=new Set(this);for(var v of o)r.add(v);return r;});"
    @"def(sp,'intersection',function(o){var r=new Set(),s=o instanceof Set?o:new Set(o);for(var v of this)if(s.has(v))r.add(v);return r;});"
    @"def(sp,'difference',function(o){var r=new Set(this);for(var v of o)r.delete(v);return r;});"
    @"def(sp,'symmetricDifference',function(o){var r=new Set(this);for(var v of o){if(r.has(v))r.delete(v);else r.add(v);}return r;});"
    @"def(sp,'isSubsetOf',function(o){var s=o instanceof Set?o:new Set(o);for(var v of this)if(!s.has(v))return false;return true;});"
    @"def(sp,'isSupersetOf',function(o){for(var v of o)if(!this.has(v))return false;return true;});"
    @"def(sp,'isDisjointFrom',function(o){for(var v of o)if(this.has(v))return false;return true;});"
    @"}}catch(e){}"
    // 6. URL.canParse (iOS 17.0) & URL.parse (iOS 18.0)
    @"try{if(typeof URL==='function'){"
    @"if(!URL.canParse){URL.canParse=function(u,b){try{new URL(u,b);return true;}catch(e){return false;}};}"
    @"if(!URL.parse){URL.parse=function(u,b){try{return new URL(u,b);}catch(e){return null;}};}"
    @"}}catch(e){}"
    // 7. AbortSignal.any (iOS 17.4) & AbortSignal.timeout
    @"try{if(typeof AbortSignal==='function'){"
    @"if(!AbortSignal.any){AbortSignal.any=function(sigs){var c=new AbortController(),arr=Array.from(sigs||[]);"
    @"for(var i=0;i<arr.length;i++){if(arr[i]&&arr[i].aborted){c.abort(arr[i].reason);return c.signal;}}"
    @"arr.forEach(function(s){if(s&&s.addEventListener){s.addEventListener('abort',function(){if(!c.signal.aborted)c.abort(s.reason);},{once:true});}});"
    @"return c.signal;};}"
    @"if(!AbortSignal.timeout){AbortSignal.timeout=function(ms){var c=new AbortController();setTimeout(function(){c.abort(new DOMException('TimeoutError','TimeoutError'));},ms);return c.signal;};}"
    @"}}catch(e){}"
    // 8. String.prototype.isWellFormed & toWellFormed (iOS 16.4)
    @"try{def(String.prototype,'isWellFormed',function(){var s=String(this);for(var i=0;i<s.length;i++){var c=s.charCodeAt(i);if((c&0xF800)===0xD800){if(c>=0xDC00||i+1>=s.length||(s.charCodeAt(i+1)&0xFC00)!==0xDC00)return false;i++;}}return true;});"
    @"def(String.prototype,'toWellFormed',function(){var s=String(this),out='';for(var i=0;i<s.length;i++){var c=s.charCodeAt(i);if((c&0xF800)===0xD800){if(c<0xDC00&&i+1<s.length&&(s.charCodeAt(i+1)&0xFC00)===0xDC00){out+=s[i]+s[i+1];i++;}else{out+='\\uFFFD';}}else{out+=s[i];}}return out;});"
    @"}catch(e){}"
    // 9. RegExp.escape (iOS 18.2)
    @"try{if(typeof RegExp==='function'&&!RegExp.escape){RegExp.escape=function(s){if(typeof s!=='string')throw new TypeError('Expected string');"
    @"var sp='.*+?^${}()|[]\\\\',o='';for(var i=0;i<s.length;i++){var ch=s[i];o+=(sp.indexOf(ch)!==-1?'\\\\'+ch:ch);}return o;};}}catch(e){}"
    // 10. requestIdleCallback / cancelIdleCallback (missing in iOS 16.2)
    @"try{if(!window.requestIdleCallback){"
    @"window.requestIdleCallback=function(cb){var st=Date.now();return setTimeout(function(){cb({didTimeout:false,timeRemaining:function(){return Math.max(0,50-(Date.now()-st));}});},1);};"
    @"window.cancelIdleCallback=function(id){clearTimeout(id);};"
    @"}}catch(e){}"
    // 11. Element.prototype.checkVisibility (iOS 17.4)
    @"try{if(typeof Element==='function'){def(Element.prototype,'checkVisibility',function(opts){"
    @"if(!this.isConnected)return false;var cs=getComputedStyle(this);if(cs.display==='none')return false;"
    @"if(opts&&opts.checkOpacity&&parseFloat(cs.opacity)===0)return false;"
    @"if(opts&&opts.checkVisibilityCSS&&(cs.visibility==='hidden'||cs.visibility==='collapse'))return false;"
    @"return true;});}}catch(e){}"
    // 12. Constructable Stylesheets & adoptedStyleSheets (iOS 16.4, CSP nonce aware)
    @"try{if(!window.CSSStyleSheet||!('replaceSync'in CSSStyleSheet.prototype)){"
    @"function PolyCSS(){this._cssText='';this._els=[];}"
    @"PolyCSS.prototype.replaceSync=function(t){this._cssText=String(t||'');for(var i=0;i<this._els.length;i++)this._els[i].textContent=this._cssText;};"
    @"PolyCSS.prototype.replace=function(t){this.replaceSync(t);return Promise.resolve(this);};"
    @"try{window.CSSStyleSheet=PolyCSS;}catch(e){}"
    @"var instAdopted=function(proto){if(!proto||('adoptedStyleSheets'in proto))return;"
    @"Object.defineProperty(proto,'adoptedStyleSheets',{configurable:true,"
    @"get:function(){return this.__adSheets||[];},"
    @"set:function(list){var old=this.__adEls||[];for(var i=0;i<old.length;i++){if(old[i].parentNode)old[i].parentNode.removeChild(old[i]);}"
    @"this.__adSheets=Array.isArray(list)?list:[];this.__adEls=[];"
    @"var tgt=(this===document)?(document.head||document.documentElement):this;if(!tgt)return;"
    @"var nEl=document.querySelector('style[nonce],script[nonce]'),nv=nEl?(nEl.nonce||nEl.getAttribute('nonce')):'';"
    @"for(var j=0;j<this.__adSheets.length;j++){var sh=this.__adSheets[j];if(!sh||typeof sh._cssText!=='string')continue;"
    @"var el=document.createElement('style');if(nv)el.setAttribute('nonce',nv);el.textContent=sh._cssText;tgt.appendChild(el);"
    @"if(sh._els)sh._els.push(el);this.__adEls.push(el);}}});};"
    @"instAdopted(Document.prototype);if(typeof ShadowRoot==='function')instAdopted(ShadowRoot.prototype);"
    @"}}catch(e){}"
    @"})();";

static NSString * const kPayPalDebugJS =
    @"(function(){"
    @"if(window.__ppDbg||!/paypal\\.com$/i.test(location.hostname))return;"
    @"window.__ppDbg=1;var logs=window.__ppLogs=[];"
    @"function add(t,m){try{var s=t+': '+String(m).slice(0,220);if(logs.length<60&&logs.indexOf(s)===-1)logs.push(s);upd();}catch(e){}}"
    @"window.addEventListener('error',function(e){"
    @"  if(e&&e.message){add('ERR',e.message+' @'+(e.filename||'').split('/').pop()+':'+e.lineno);}"
    @"  else if(e&&e.target&&(e.target.src||e.target.href)){add('RES_FAIL',(e.target.tagName||'')+' '+(e.target.src||e.target.href));}"
    @"},true);"
    @"window.addEventListener('unhandledrejection',function(e){"
    @"  var r=e&&e.reason;add('REJ',(r&&r.message)?r.message:r);"
    @"});"
    @"var ce=console.error;console.error=function(){"
    @"  try{var a=[].slice.call(arguments).map(function(x){return(x&&x.message)?x.message:String(x);}).join(' ');add('CERR',a);}catch(e){}"
    @"  if(ce)return ce.apply(this,arguments);"
    @"};"
    @"var of=window.fetch;if(of){window.fetch=function(u,o){"
    @"  var url=typeof u==='string'?u:(u&&u.url)||'';"
    @"  return of.apply(this,arguments).then(function(res){"
    @"    if(res&&res.status>=400&&!/rum|tealeaf|telemetry/i.test(url))add('HTTP'+res.status,url.replace(/^https?:\\/\\/[^\\/]+/,''));"
    @"    return res;"
    @"  },function(err){"
    @"    if(!/rum|tealeaf|telemetry/i.test(url))add('FETCH_ERR',url.replace(/^https?:\\/\\/[^\\/]+/,'')+' '+err);"
    @"    throw err;"
    @"  });"
    @"};}"
    @"var oxo=XMLHttpRequest.prototype.open,oxs=XMLHttpRequest.prototype.send;"
    @"XMLHttpRequest.prototype.open=function(m,u){this.__ppUrl=String(u||'');return oxo.apply(this,arguments);};"
    @"XMLHttpRequest.prototype.send=function(){"
    @"  this.addEventListener('loadend',function(){"
    @"    var u=this.__ppUrl||'';"
    @"    if((this.status===0||this.status>=400)&&!/rum|tealeaf|telemetry/i.test(u)){"
    @"      add('XHR'+this.status,u.replace(/^https?:\\/\\/[^\\/]+/,''));"
    @"    }"
    @"  });"
    @"  return oxs.apply(this,arguments);"
    @"};"
    @"var btn=null;"
    @"function upd(){try{if(btn)btn.textContent='ERR('+logs.length+')';}catch(e){}}"
    @"function mount(){try{"
    @"  if(btn||!document.documentElement)return;"
    @"  btn=document.createElement('button');"
    @"  btn.type='button';btn.textContent='ERR('+logs.length+')';"
    @"  btn.style.position='fixed';btn.style.left='8px';btn.style.bottom='90px';"
    @"  btn.style.zIndex='2147483647';btn.style.background='#d93025';btn.style.color='#fff';"
    @"  btn.style.border='none';btn.style.borderRadius='6px';btn.style.padding='6px 10px';"
    @"  btn.style.fontSize='12px';btn.style.fontWeight='bold';"
    @"  btn.onclick=function(){alert(logs.length?logs.join('\\n\\n'):'NO_ERRORS_CAPTURED');};"
    @"  document.documentElement.appendChild(btn);"
    @"}catch(e){}}"
    @"if(document.readyState==='loading'){document.addEventListener('DOMContentLoaded',mount);}else{mount();}"
    @"setTimeout(mount,1500);"
    @"})();";

static char kScriptsAddedKey;

static void AttachScriptsIfNeeded(WKUserContentController *ucc) {
    if (!ucc) return;
    if (objc_getAssociatedObject(ucc, &kScriptsAddedKey)) return;
    WKUserScript *polyScript = [[WKUserScript alloc] initWithSource:kHighVersionPolyfillsJS
                                                      injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                                   forMainFrameOnly:NO];
    WKUserScript *dbgScript = [[WKUserScript alloc] initWithSource:kPayPalDebugJS
                                                     injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                                  forMainFrameOnly:YES];
    [ucc addUserScript:polyScript];
    [ucc addUserScript:dbgScript];
    objc_setAssociatedObject(ucc, &kScriptsAddedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static NSString *Patched165UA(NSString *ua) {
    if (!ua || ua.length == 0) {
        return kSafari165UA;
    }
    if ([ua containsString:@"Macintosh"]) {
        return ua;
    }
    if ([ua containsString:@"iPhone OS 16_2"] || [ua containsString:@"Version/16.2"]) {
        return kSafari165UA;
    }
    return ua;
}

static NSInteger EffectivePort(NSURL *url) {
    if (url.port) {
        return url.port.integerValue;
    }
    NSString *scheme = url.scheme.lowercaseString;
    if ([scheme isEqualToString:@"https"]) return 443;
    if ([scheme isEqualToString:@"http"]) return 80;
    return -1;
}

static NSString *RegistrableSite(NSString *host) {
    NSString *lower = host.lowercaseString;
    NSArray<NSString *> *parts = [lower componentsSeparatedByString:@"."];
    if (parts.count <= 2) {
        return lower;
    }
    NSString *lastTwo = [NSString stringWithFormat:@"%@.%@", parts[parts.count - 2], parts[parts.count - 1]];
    NSSet<NSString *> *twoLevelSuffixes = [NSSet setWithObjects:
        @"co.uk", @"org.uk", @"com.cn", @"net.cn", @"com.hk", @"com.tw", @"com.au", @"co.jp", nil];
    if ([twoLevelSuffixes containsObject:lastTwo] && parts.count >= 3) {
        return [NSString stringWithFormat:@"%@.%@", parts[parts.count - 3], lastTwo];
    }
    return lastTwo;
}

static BOOL IsTrustworthyURL(NSURL *url) {
    NSString *scheme = url.scheme.lowercaseString;
    if ([scheme isEqualToString:@"https"]) {
        return YES;
    }
    NSString *host = url.host.lowercaseString;
    return [host isEqualToString:@"localhost"] || [host isEqualToString:@"127.0.0.1"] || [host isEqualToString:@"::1"];
}

static NSURLRequest *AddSecFetchHeaders(NSURLRequest *request) {
    if (!request || !request.URL || !IsTrustworthyURL(request.URL)) {
        return request;
    }
    if ([request valueForHTTPHeaderField:@"Sec-Fetch-Site"] != nil) {
        return request;
    }

    NSString *accept = [[request valueForHTTPHeaderField:@"Accept"] lowercaseString] ?: @"";
    NSString *origin = [request valueForHTTPHeaderField:@"Origin"];
    NSString *ext = request.URL.pathExtension.lowercaseString ?: @"";

    NSString *dest = @"empty";
    NSString *mode = @"cors";

    if ([accept containsString:@"text/html"]) {
        dest = @"document";
        mode = @"navigate";
    } else if ([accept containsString:@"text/css"] || [ext isEqualToString:@"css"]) {
        dest = @"style";
        mode = @"no-cors";
    } else if ([accept containsString:@"image/"] ||
               [@[@"png", @"jpg", @"jpeg", @"gif", @"webp", @"svg", @"ico", @"avif"] containsObject:ext]) {
        dest = @"image";
        mode = @"no-cors";
    } else if ([accept containsString:@"font/"] ||
               [@[@"woff2", @"woff", @"ttf", @"otf"] containsObject:ext]) {
        dest = @"font";
        mode = @"cors";
    } else if ([accept containsString:@"video/"]) {
        dest = @"video";
        mode = @"no-cors";
    } else if ([accept containsString:@"audio/"]) {
        dest = @"audio";
        mode = @"no-cors";
    } else if ([@[@"js", @"mjs"] containsObject:ext]) {
        dest = @"script";
        mode = (origin.length > 0) ? @"cors" : @"no-cors";
    }

    NSString *initiatorStr = nil;
    if (origin.length > 0 && ![origin isEqualToString:@"null"]) {
        initiatorStr = origin;
    } else {
        NSString *referer = [request valueForHTTPHeaderField:@"Referer"];
        if (referer.length > 0) {
            initiatorStr = referer;
        }
    }

    NSString *site = @"none";
    if (!initiatorStr) {
        site = [dest isEqualToString:@"document"] ? @"none" : @"same-origin";
    } else {
        NSURL *initURL = [NSURL URLWithString:initiatorStr];
        NSString *initScheme = initURL.scheme.lowercaseString;
        NSString *reqScheme = request.URL.scheme.lowercaseString;
        NSString *initHost = initURL.host.lowercaseString;
        NSString *reqHost = request.URL.host.lowercaseString;

        if (!initHost || !reqHost) {
            site = @"cross-site";
        } else if ([initScheme isEqualToString:reqScheme] &&
                   [initHost isEqualToString:reqHost] &&
                   EffectivePort(initURL) == EffectivePort(request.URL)) {
            site = @"same-origin";
        } else if ([initScheme isEqualToString:reqScheme] &&
                   [RegistrableSite(initHost) isEqualToString:RegistrableSite(reqHost)]) {
            site = @"same-site";
        } else {
            site = @"cross-site";
        }
    }

    NSMutableURLRequest *mutableReq = [request mutableCopy];
    [mutableReq setValue:dest forHTTPHeaderField:@"Sec-Fetch-Dest"];
    [mutableReq setValue:mode forHTTPHeaderField:@"Sec-Fetch-Mode"];
    [mutableReq setValue:site forHTTPHeaderField:@"Sec-Fetch-Site"];
    return mutableReq;
}

%group UIHooks

%hook WKWebView

- (instancetype)initWithFrame:(CGRect)frame configuration:(WKWebViewConfiguration *)configuration {
    if (configuration && configuration.userContentController) {
        AttachScriptsIfNeeded(configuration.userContentController);
    }
    WKWebView *wv = %orig;
    if (wv) {
        [wv setCustomUserAgent:kSafari165UA];
        AttachScriptsIfNeeded(wv.configuration.userContentController);
    }
    return wv;
}

- (void)setCustomUserAgent:(NSString *)ua {
    %orig(Patched165UA(ua));
}

- (void)_setCustomUserAgent:(NSString *)ua {
    %orig(Patched165UA(ua));
}

%end

%hook WKWebpagePreferences

- (void)_setCustomUserAgent:(NSString *)ua {
    if (self.preferredContentMode == WKContentModeDesktop) {
        %orig;
        return;
    }
    %orig(Patched165UA(ua));
}

%end

%end

%group NetworkingHooks

%hook NSURLSession

- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request {
    return %orig(AddSecFetchHeaders(request));
}

- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request
                            completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))completionHandler {
    return %orig(AddSecFetchHeaders(request), completionHandler);
}

- (NSURLSessionUploadTask *)uploadTaskWithRequest:(NSURLRequest *)request fromData:(NSData *)bodyData {
    return %orig(AddSecFetchHeaders(request), bodyData);
}

- (NSURLSessionUploadTask *)uploadTaskWithRequest:(NSURLRequest *)request
                                         fromData:(NSData *)bodyData
                                completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))completionHandler {
    return %orig(AddSecFetchHeaders(request), bodyData, completionHandler);
}

- (NSURLSessionUploadTask *)uploadTaskWithStreamedRequest:(NSURLRequest *)request {
    return %orig(AddSecFetchHeaders(request));
}

%end

%hook __NSURLSessionLocal

- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request {
    return %orig(AddSecFetchHeaders(request));
}

- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request
                            completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))completionHandler {
    return %orig(AddSecFetchHeaders(request), completionHandler);
}

- (NSURLSessionUploadTask *)uploadTaskWithRequest:(NSURLRequest *)request fromData:(NSData *)bodyData {
    return %orig(AddSecFetchHeaders(request), bodyData);
}

- (NSURLSessionUploadTask *)uploadTaskWithRequest:(NSURLRequest *)request
                                         fromData:(NSData *)bodyData
                                completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))completionHandler {
    return %orig(AddSecFetchHeaders(request), bodyData, completionHandler);
}

- (NSURLSessionUploadTask *)uploadTaskWithStreamedRequest:(NSURLRequest *)request {
    return %orig(AddSecFetchHeaders(request));
}

%end

%end

%ctor {
    NSString *bundleID = [NSBundle mainBundle].bundleIdentifier;
    NSString *procName = [NSProcessInfo processInfo].processName;
    if ([bundleID isEqualToString:@"com.apple.WebKit.Networking"] ||
        [procName containsString:@"WebKit.Networking"]) {
        %init(NetworkingHooks);
    } else {
        %init(UIHooks);
    }
}
