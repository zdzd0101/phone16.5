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
    // 1. Promise.withResolvers (17.4) & Promise.try (18.2)
    @"try{if(typeof Promise==='function'){"
    @"if(!Promise.withResolvers){Promise.withResolvers=function(){var r,j;var p=new this(function(res,rej){r=res;j=rej;});return{promise:p,resolve:r,reject:j};};}"
    @"if(!Promise.try){Promise.try=function(fn){var a=[].slice.call(arguments,1);return new this(function(res){res(fn.apply(undefined,a));});};}"
    @"}}catch(e){}"
    // 2. Object.groupBy & Map.groupBy (17.4) & Map.getOrInsert
    @"try{if(!Object.groupBy){Object.groupBy=function(items,cb){var o=Object.create(null),i=0;for(var it of items){var k=cb(it,i++);if(o[k])o[k].push(it);else o[k]=[it];}return o;};}}catch(e){}"
    @"try{if(typeof Map==='function'){"
    @"if(!Map.groupBy){Map.groupBy=function(items,cb){var m=new Map(),i=0;for(var it of items){var k=cb(it,i++);var a=m.get(k);if(a)a.push(it);else m.set(k,[it]);}return m;};}"
    @"def(Map.prototype,'getOrInsert',function(k,v){if(!this.has(k))this.set(k,v);return this.get(k);});"
    @"def(Map.prototype,'getOrInsertComputed',function(k,fn){if(!this.has(k))this.set(k,fn(k));return this.get(k);});"
    @"}}catch(e){}"
    // 3. Array.fromAsync (16.4) & Error.isError (18.4)
    @"try{if(!Array.fromAsync){Array.fromAsync=async function(items,mapFn,thisArg){var res=[],i=0;"
    @"if(items&&(items[Symbol.asyncIterator]||items[Symbol.iterator])){for await(var v of items){res.push(mapFn?await mapFn.call(thisArg,v,i):v);i++;}}"
    @"else if(items&&typeof items.length==='number'){for(var j=0;j<items.length;j++){var val=await items[j];res.push(mapFn?await mapFn.call(thisArg,val,j):val);}}"
    @"return res;};}}catch(e){}"
    @"try{if(typeof Error==='function'&&!Error.isError){Error.isError=function(v){return v instanceof Error||Object.prototype.toString.call(v)==='[object Error]';};}}catch(e){}"
    // 4. Array & TypedArray immutable/search methods
    @"try{var ap=Array.prototype;"
    @"def(ap,'toReversed',function(){return Array.prototype.slice.call(this).reverse();});"
    @"def(ap,'toSorted',function(fn){return Array.prototype.slice.call(this).sort(fn);});"
    @"def(ap,'toSpliced',function(){var a=Array.prototype.slice.call(this);a.splice.apply(a,arguments);return a;});"
    @"def(ap,'with',function(idx,val){var a=Array.prototype.slice.call(this),i=idx<0?a.length+idx:idx;if(i<0||i>=a.length)throw new RangeError('Invalid index');a[i]=val;return a;});"
    @"def(ap,'findLast',function(fn,t){for(var i=this.length-1;i>=0;i--){if(fn.call(t,this[i],i,this))return this[i];}});"
    @"def(ap,'findLastIndex',function(fn,t){for(var i=this.length-1;i>=0;i--){if(fn.call(t,this[i],i,this))return i;}return -1;});"
    @"var tp=typeof Uint8Array==='function'?Object.getPrototypeOf(Uint8Array.prototype):null;"
    @"if(tp){"
    @"def(tp,'toReversed',function(){return new this.constructor(this).reverse();});"
    @"def(tp,'toSorted',function(fn){return new this.constructor(this).sort(fn);});"
    @"def(tp,'with',function(idx,val){var a=new this.constructor(this),i=idx<0?a.length+idx:idx;if(i<0||i>=a.length)throw new RangeError('Invalid index');a[i]=val;return a;});"
    @"def(tp,'findLast',function(fn,t){for(var i=this.length-1;i>=0;i--){if(fn.call(t,this[i],i,this))return this[i];}});"
    @"def(tp,'findLastIndex',function(fn,t){for(var i=this.length-1;i>=0;i--){if(fn.call(t,this[i],i,this))return i;}return -1;});"
    @"}"
    @"if(typeof Uint8Array==='function'){"
    @"if(!Uint8Array.fromBase64){Uint8Array.fromBase64=function(s){var b=atob(String(s).replace(/\\s+/g,''));var u=new Uint8Array(b.length);for(var i=0;i<b.length;i++)u[i]=b.charCodeAt(i);return u;};}"
    @"def(Uint8Array.prototype,'toBase64',function(){var s='';for(var i=0;i<this.length;i++)s+=String.fromCharCode(this[i]);return btoa(s);});"
    @"}"
    @"}catch(e){}"
    // 5. Set methods (17.0)
    @"try{if(typeof Set==='function'){var sp=Set.prototype;"
    @"def(sp,'union',function(o){var r=new Set(this);for(var v of o)r.add(v);return r;});"
    @"def(sp,'intersection',function(o){var r=new Set(),s=o instanceof Set?o:new Set(o);for(var v of this)if(s.has(v))r.add(v);return r;});"
    @"def(sp,'difference',function(o){var r=new Set(this);for(var v of o)r.delete(v);return r;});"
    @"def(sp,'symmetricDifference',function(o){var r=new Set(this);for(var v of o){if(r.has(v))r.delete(v);else r.add(v);}return r;});"
    @"def(sp,'isSubsetOf',function(o){var s=o instanceof Set?o:new Set(o);for(var v of this)if(!s.has(v))return false;return true;});"
    @"def(sp,'isSupersetOf',function(o){for(var v of o)if(!this.has(v))return false;return true;});"
    @"def(sp,'isDisjointFrom',function(o){for(var v of o)if(this.has(v))return false;return true;});"
    @"}}catch(e){}"
    // 6. URL.canParse (17.0), URL.parse (18.0) & URLSearchParams 2-arg has/delete (17.0)
    @"try{if(typeof URL==='function'){"
    @"if(!URL.canParse){URL.canParse=function(u,b){try{new URL(u,b);return true;}catch(e){return false;}};}"
    @"if(!URL.parse){URL.parse=function(u,b){try{return new URL(u,b);}catch(e){return null;}};}"
    @"}"
    @"if(typeof URLSearchParams==='function'){var usp=URLSearchParams.prototype,oh=usp.has,od=usp.delete;"
    @"usp.has=function(k,v){if(arguments.length<2||v===undefined)return oh.call(this,k);return this.getAll(k).indexOf(String(v))!==-1;};"
    @"usp.delete=function(k,v){if(arguments.length<2||v===undefined)return od.call(this,k);var keep=this.getAll(k).filter(function(x){return x!==String(v);});od.call(this,k);for(var i=0;i<keep.length;i++)this.append(k,keep[i]);};"
    @"}}catch(e){}"
    // 7. AbortSignal.any (17.4) & AbortSignal.timeout
    @"try{if(typeof AbortSignal==='function'){"
    @"if(!AbortSignal.any){AbortSignal.any=function(sigs){var c=new AbortController(),arr=Array.from(sigs||[]);"
    @"for(var i=0;i<arr.length;i++){if(arr[i]&&arr[i].aborted){c.abort(arr[i].reason);return c.signal;}}"
    @"arr.forEach(function(s){if(s&&s.addEventListener){s.addEventListener('abort',function(){if(!c.signal.aborted)c.abort(s.reason);},{once:true});}});"
    @"return c.signal;};}"
    @"if(!AbortSignal.timeout){AbortSignal.timeout=function(ms){var c=new AbortController();setTimeout(function(){c.abort(new DOMException('TimeoutError','TimeoutError'));},ms);return c.signal;};}"
    @"}}catch(e){}"
    // 8. String.prototype.isWellFormed & toWellFormed (16.4)
    @"try{def(String.prototype,'isWellFormed',function(){var s=String(this);for(var i=0;i<s.length;i++){var c=s.charCodeAt(i);if((c&0xF800)===0xD800){if(c>=0xDC00||i+1>=s.length||(s.charCodeAt(i+1)&0xFC00)!==0xDC00)return false;i++;}}return true;});"
    @"def(String.prototype,'toWellFormed',function(){var s=String(this),out='';for(var i=0;i<s.length;i++){var c=s.charCodeAt(i);if((c&0xF800)===0xD800){if(c<0xDC00&&i+1<s.length&&(s.charCodeAt(i+1)&0xFC00)===0xDC00){out+=s[i]+s[i+1];i++;}else{out+='\\uFFFD';}}else{out+=s[i];}}return out;});"
    @"}catch(e){}"
    // 9. RegExp.escape (18.2) & ReadableStream asyncIterator (16.4)
    @"try{if(typeof RegExp==='function'&&!RegExp.escape){RegExp.escape=function(s){if(typeof s!=='string')throw new TypeError('Expected string');"
    @"var sp='.*+?^${}()|[]\\\\',o='';for(var i=0;i<s.length;i++){var ch=s[i];o+=(sp.indexOf(ch)!==-1?'\\\\'+ch:ch);}return o;};}}catch(e){}"
    @"try{if(typeof ReadableStream==='function'&&typeof Symbol==='function'&&Symbol.asyncIterator&&!(Symbol.asyncIterator in ReadableStream.prototype)){"
    @"ReadableStream.prototype[Symbol.asyncIterator]=async function*(){var r=this.getReader();try{while(true){var c=await r.read();if(c.done)return;yield c.value;}}finally{r.releaseLock();}};"
    @"}}catch(e){}"
    // 10. requestIdleCallback / cancelIdleCallback
    @"try{if(!window.requestIdleCallback){"
    @"window.requestIdleCallback=function(cb){var st=Date.now();return setTimeout(function(){cb({didTimeout:false,timeRemaining:function(){return Math.max(0,50-(Date.now()-st));}});},1);};"
    @"window.cancelIdleCallback=function(id){clearTimeout(id);};"
    @"}}catch(e){}"
    // 11. checkVisibility (17.4), CSS.registerProperty (16.4) & Popover API (17.0)
    @"try{if(typeof Element==='function'){def(Element.prototype,'checkVisibility',function(opts){"
    @"if(!this.isConnected)return false;var cs=getComputedStyle(this);if(cs.display==='none')return false;"
    @"if(opts&&opts.checkOpacity&&parseFloat(cs.opacity)===0)return false;"
    @"if(opts&&opts.checkVisibilityCSS&&(cs.visibility==='hidden'||cs.visibility==='collapse'))return false;"
    @"return true;});}"
    @"if(typeof CSS==='object'&&CSS&&!CSS.registerProperty){CSS.registerProperty=function(){};}"
    @"if(typeof HTMLElement==='function'){var hp=HTMLElement.prototype;"
    @"def(hp,'showPopover',function(){try{this.style.display='';this.setAttribute('data-popover-open','');}catch(e){}});"
    @"def(hp,'hidePopover',function(){try{this.style.display='none';this.removeAttribute('data-popover-open');}catch(e){}});"
    @"def(hp,'togglePopover',function(f){var o=this.hasAttribute('data-popover-open');var n=(typeof f==='boolean')?f:!o;if(n)this.showPopover();else this.hidePopover();return n;});"
    @"}}catch(e){}"
    // 12. Constructable Stylesheets & adoptedStyleSheets (16.4, CSP nonce aware)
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
    @"window.__ppDbg=1;var logs=window.__ppLogs=[],probed=window.__ppProbed={};"
    @"var btn=null;"
    @"function upd(){try{if(btn)btn.textContent='ERR('+logs.length+')';}catch(e){}}"
    @"function add(t,m){try{var s=t+': '+String(m).slice(0,360);if(logs.length<60&&logs.indexOf(s)===-1)logs.push(s);upd();}catch(e){}}"
    @"window.__ppAddLog=add;"
    @"function probeUrl(u){try{"
    @"  if(!u||probed[u]||Object.keys(probed).length>=5)return;"
    @"  probed[u]=1;"
    @"  if(window.webkit&&window.webkit.messageHandlers&&window.webkit.messageHandlers.__ppProbe){"
    @"    window.webkit.messageHandlers.__ppProbe.postMessage(u);"
    @"  }"
    @"}catch(e){}}"
    @"window.addEventListener('error',function(e){"
    @"  if(e&&e.message){add('ERR',e.message+' @'+(e.filename||'').split('/').pop()+':'+e.lineno);}"
    @"  else if(e&&e.target&&(e.target.src||e.target.href)){add('RES_FAIL',(e.target.tagName||'')+' '+(e.target.src||e.target.href));}"
    @"},true);"
    @"window.addEventListener('unhandledrejection',function(e){"
    @"  var r=e&&e.reason;add('REJ',(r&&r.message)?r.message:r);"
    @"});"
    @"var ce=console.error;console.error=function(){"
    @"  try{"
    @"    var a=[].slice.call(arguments).map(function(x){return(x&&x.message)?x.message:String(x);}).join(' ');"
    @"    add('CERR',a);"
    @"    var m=a.match(/https:\\/\\/[^\\s),'\"`]+\\.js(?:\\?[^\\s),'\"`]+)?/gi);"
    @"    if(m){for(var i=0;i<m.length;i++)probeUrl(m[i]);}"
    @"  }catch(e){}"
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

static void SendProbeLog(WKWebView *wv, NSString *tag, NSString *detail) {
    if (!wv || !tag || !detail) return;
    NSData *payload = [NSJSONSerialization dataWithJSONObject:@[tag, detail] options:0 error:nil];
    if (!payload) return;
    NSString *json = [[NSString alloc] initWithData:payload encoding:NSUTF8StringEncoding];
    NSString *notifyJS = [NSString stringWithFormat:
        @"(function(a){if(window.__ppAddLog)window.__ppAddLog(a[0],a[1]);})(%@);", json];
    dispatch_async(dispatch_get_main_queue(), ^{
        [wv evaluateJavaScript:notifyJS completionHandler:nil];
    });
}

@interface PPProbeHandler : NSObject <WKScriptMessageHandler>
@end

@implementation PPProbeHandler

- (void)userContentController:(WKUserContentController *)userContentController
      didReceiveScriptMessage:(WKScriptMessage *)message {
    if (![message.body isKindOfClass:[NSString class]]) return;
    NSString *urlStr = (NSString *)message.body;
    NSURL *url = [NSURL URLWithString:urlStr];
    if (!url || ![url.scheme.lowercaseString isEqualToString:@"https"]) return;
    WKWebView *wv = message.webView;
    if (!wv) return;
    NSString *fileName = url.lastPathComponent ?: urlStr;

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
    [req setValue:kSafari165UA forHTTPHeaderField:@"User-Agent"];
    req.timeoutInterval = 15.0;

    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:req
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            if (error || !data || data.length == 0) {
                NSString *msg = error ? error.localizedDescription : @"empty response";
                SendProbeLog(wv, @"PROBE_DL_ERR", [NSString stringWithFormat:@"%@ => %@", fileName, msg]);
                return;
            }
            NSString *code = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
            if (!code) {
                code = [[NSString alloc] initWithData:data encoding:NSISOLatin1StringEncoding];
            }
            if (!code) return;

            dispatch_async(dispatch_get_main_queue(), ^{
                [wv evaluateJavaScript:code completionHandler:^(id res, NSError *jsErr) {
                    if (!jsErr) {
                        SendProbeLog(wv, @"PROBE_OK", [NSString stringWithFormat:@"%@ (%luB)", fileName, (unsigned long)code.length]);
                        return;
                    }
                    NSString *excMsg = jsErr.userInfo[@"WKJavaScriptExceptionMessage"] ?: jsErr.localizedDescription;
                    NSNumber *ln = jsErr.userInfo[@"WKJavaScriptExceptionLineNumber"];
                    NSNumber *col = jsErr.userInfo[@"WKJavaScriptExceptionColumnNumber"];
                    NSString *seg = @"";
                    if (ln && ln.integerValue > 0) {
                        NSArray<NSString *> *lines = [code componentsSeparatedByString:@"\n"];
                        NSInteger idx = ln.integerValue - 1;
                        if (idx < 0 || idx >= (NSInteger)lines.count) idx = 0;
                        NSString *lineStr = lines.count > 0 ? lines[idx] : @"";
                        NSInteger c = col ? MAX(0, col.integerValue - 1) : 0;
                        NSInteger start = MAX(0, c - 40);
                        NSInteger len = MIN((NSInteger)lineStr.length - start, 95);
                        if (len > 0) seg = [lineStr substringWithRange:NSMakeRange(start, len)];
                    }
                    NSString *detail = [NSString stringWithFormat:@"%@ => %@ @L%@:C%@ | %@",
                                        fileName, excMsg, ln ?: @"?", col ?: @"?", seg];
                    SendProbeLog(wv, @"REAL_ERR", detail);
                }];
            });
        }];
    [task resume];
}

@end

static PPProbeHandler *SharedProbeHandler(void) {
    static PPProbeHandler *handler = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        handler = [[PPProbeHandler alloc] init];
    });
    return handler;
}

static char kScriptsAddedKey;

static void AttachScriptsIfNeeded(WKUserContentController *ucc) {
    if (!ucc) return;
    if (objc_getAssociatedObject(ucc, &kScriptsAddedKey)) return;
    @try {
        [ucc addScriptMessageHandler:SharedProbeHandler() name:@"__ppProbe"];
    } @catch (NSException *e) {}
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
    } else if (origin.length > 0 && [accept isEqualToString:@"*/*"]) {
        dest = @"empty";
        mode = @"cors";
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
