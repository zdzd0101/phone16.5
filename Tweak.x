#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <objc/runtime.h>

@interface __NSURLSessionLocal : NSURLSession
@end

static NSString * const kSafari165UA =
    @"Mozilla/5.0 (iPhone; CPU iPhone OS 16_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.5 Mobile/15E148 Safari/604.1";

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

static char kDebugScriptAddedKey;

static void AttachDebugScriptIfNeeded(WKUserContentController *ucc) {
    if (!ucc) return;
    if (objc_getAssociatedObject(ucc, &kDebugScriptAddedKey)) return;
    WKUserScript *dbgScript = [[WKUserScript alloc] initWithSource:kPayPalDebugJS
                                                     injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                                  forMainFrameOnly:YES];
    [ucc addUserScript:dbgScript];
    objc_setAssociatedObject(ucc, &kDebugScriptAddedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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
        AttachDebugScriptIfNeeded(configuration.userContentController);
    }
    WKWebView *wv = %orig;
    if (wv) {
        [wv setCustomUserAgent:kSafari165UA];
        AttachDebugScriptIfNeeded(wv.configuration.userContentController);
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
