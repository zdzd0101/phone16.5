#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <objc/runtime.h>
#import <stdlib.h>

@interface __NSURLSessionLocal : NSURLSession
@end

@interface WKNetworkSessionDelegate : NSObject <NSURLSessionDataDelegate>
@end

static NSString * const kSafari165UA =
    @"Mozilla/5.0 (iPhone; CPU iPhone OS 16_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.5 Mobile/15E148 Safari/604.1";

static NSString * const kCitiReSym = @"e7a3c91f4b02";
static NSString * const kCitiGuardSym = @"f4b8d20a9c31";

static NSString *gWorldName = nil;
static NSString *gHandlerName = nil;
static NSString *gSymName = nil;
static NSString *gReqEvt = nil;
static NSString *gCurEvt = nil;
static NSString *gDoneEvt = nil;
static NSString *gAttrName = nil;

static NSString *RandomToken(NSString *prefix, NSUInteger len) {
    static const char chars[] = "abcdefghijklmnopqrstuvwxyz0123456789";
    NSMutableString *s = [NSMutableString stringWithString:prefix];
    for (NSUInteger i = 0; i < len; i++) {
        [s appendFormat:@"%c", chars[arc4random_uniform(36)]];
    }
    return [s copy];
}

static void InitRuntimeTokens(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        gWorldName = RandomToken(@"w", 10);
        gHandlerName = RandomToken(@"h", 10);
        gSymName = RandomToken(@"s", 10);
        gReqEvt = RandomToken(@"rq", 10);
        gCurEvt = RandomToken(@"cr", 10);
        gDoneEvt = RandomToken(@"dn", 10);
        gAttrName = RandomToken(@"data-x", 8);
    });
}

static NSString * const kHighVersionPolyfillsJS =
    @"(function(){"
    @"function def(obj,key,val){try{if(obj&&!(key in obj)){Object.defineProperty(obj,key,{configurable:true,writable:true,value:val});}}catch(e){}}"
    // 1. Promise.withResolvers & Promise.try
    @"try{if(typeof Promise==='function'){"
    @"if(!Promise.withResolvers){Promise.withResolvers=function(){var r,j;var p=new this(function(res,rej){r=res;j=rej;});return{promise:p,resolve:r,reject:j};};}"
    @"if(!Promise.try){Promise.try=function(fn){var a=[].slice.call(arguments,1);return new this(function(res){res(fn.apply(undefined,a));});};}"
    @"}}catch(e){}"
    // 2. Object.groupBy & Map.groupBy
    @"try{if(!Object.groupBy){Object.groupBy=function(items,cb){var o=Object.create(null),i=0;for(var it of items){var k=cb(it,i++);if(o[k])o[k].push(it);else o[k]=[it];}return o;};}}catch(e){}"
    @"try{if(typeof Map==='function'&&!Map.groupBy){Map.groupBy=function(items,cb){var m=new Map(),i=0;for(var it of items){var k=cb(it,i++);var a=m.get(k);if(a)a.push(it);else m.set(k,[it]);}return m;};}}catch(e){}"
    // 3. Array.fromAsync & Error.isError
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
    @"}catch(e){}"
    // 5. Set methods
    @"try{if(typeof Set==='function'){var sp=Set.prototype;"
    @"def(sp,'union',function(o){var r=new Set(this);for(var v of o)r.add(v);return r;});"
    @"def(sp,'intersection',function(o){var r=new Set(),s=o instanceof Set?o:new Set(o);for(var v of this)if(s.has(v))r.add(v);return r;});"
    @"def(sp,'difference',function(o){var r=new Set(this);for(var v of o)r.delete(v);return r;});"
    @"def(sp,'symmetricDifference',function(o){var r=new Set(this);for(var v of o){if(r.has(v))r.delete(v);else r.add(v);}return r;});"
    @"def(sp,'isSubsetOf',function(o){var s=o instanceof Set?o:new Set(o);for(var v of this)if(!s.has(v))return false;return true;});"
    @"def(sp,'isSupersetOf',function(o){for(var v of o)if(!this.has(v))return false;return true;});"
    @"def(sp,'isDisjointFrom',function(o){for(var v of o)if(this.has(v))return false;return true;});"
    @"}}catch(e){}"
    // 6. URL.canParse & URL.parse
    @"try{if(typeof URL==='function'){"
    @"if(!URL.canParse){URL.canParse=function(u,b){try{new URL(u,b);return true;}catch(e){return false;}};}"
    @"if(!URL.parse){URL.parse=function(u,b){try{return new URL(u,b);}catch(e){return null;}};}"
    @"}}catch(e){}"
    // 7. AbortSignal.any & AbortSignal.timeout
    @"try{if(typeof AbortSignal==='function'){"
    @"if(!AbortSignal.any){AbortSignal.any=function(sigs){var c=new AbortController(),arr=Array.from(sigs||[]);"
    @"for(var i=0;i<arr.length;i++){if(arr[i]&&arr[i].aborted){c.abort(arr[i].reason);return c.signal;}}"
    @"arr.forEach(function(s){if(s&&s.addEventListener){s.addEventListener('abort',function(){if(!c.signal.aborted)c.abort(s.reason);},{once:true});}});"
    @"return c.signal;};}"
    @"if(!AbortSignal.timeout){AbortSignal.timeout=function(ms){var c=new AbortController();setTimeout(function(){c.abort(new DOMException('TimeoutError','TimeoutError'));},ms);return c.signal;};}"
    @"}}catch(e){}"
    // 8. String.prototype.isWellFormed & toWellFormed
    @"try{def(String.prototype,'isWellFormed',function(){var s=String(this);for(var i=0;i<s.length;i++){var c=s.charCodeAt(i);if((c&0xF800)===0xD800){if(c>=0xDC00||i+1>=s.length||(s.charCodeAt(i+1)&0xFC00)!==0xDC00)return false;i++;}}return true;});"
    @"def(String.prototype,'toWellFormed',function(){var s=String(this),out='';for(var i=0;i<s.length;i++){var c=s.charCodeAt(i);if((c&0xF800)===0xD800){if(c<0xDC00&&i+1<s.length&&(s.charCodeAt(i+1)&0xFC00)===0xDC00){out+=s[i]+s[i+1];i++;}else{out+='\\uFFFD';}}else{out+=s[i];}}return out;});"
    @"}catch(e){}"
    // 9. RegExp.escape, requestIdleCallback & checkVisibility
    @"try{if(typeof RegExp==='function'&&!RegExp.escape){RegExp.escape=function(s){if(typeof s!=='string')throw new TypeError('Expected string');"
    @"var sp='.*+?^${}()|[]\\\\',o='';for(var i=0;i<s.length;i++){var ch=s[i];o+=(sp.indexOf(ch)!==-1?'\\\\'+ch:ch);}return o;};}}catch(e){}"
    @"try{if(!window.requestIdleCallback){"
    @"window.requestIdleCallback=function(cb){var st=Date.now();return setTimeout(function(){cb({didTimeout:false,timeRemaining:function(){return Math.max(0,50-(Date.now()-st));}});},1);};"
    @"window.cancelIdleCallback=function(id){clearTimeout(id);};"
    @"}}catch(e){}"
    @"try{if(typeof Element==='function'){def(Element.prototype,'checkVisibility',function(opts){"
    @"if(!this.isConnected)return false;var cs=getComputedStyle(this);if(cs.display==='none')return false;"
    @"if(opts&&opts.checkOpacity&&parseFloat(cs.opacity)===0)return false;"
    @"if(opts&&opts.checkVisibilityCSS&&(cs.visibility==='hidden'||cs.visibility==='collapse'))return false;"
    @"return true;});}}catch(e){}"
    @"})();";

// ---- PayPal-Only Bridge (1.4.0 Unchanged) ----

static NSString * const kBridgeJSTemplate =
    @"(function(){"
    @"if(!/(^|\\.)paypal\\.com$/i.test(location.hostname))return;"
    @"document.addEventListener('__T_REQ__',function(ev){"
    @"  var raw=(ev&&typeof ev.data==='string'&&ev.data)?ev.data:'';"
    @"  if(!raw){"
    @"    var el=document.documentElement;"
    @"    if(el){raw=el.getAttribute('__T_ATTR__')||'';if(raw)el.removeAttribute('__T_ATTR__');}"
    @"  }"
    @"  if(!raw)return;"
    @"  try{"
    @"    var msg=JSON.parse(raw);"
    @"    if(window.webkit&&window.webkit.messageHandlers&&window.webkit.messageHandlers['__T_HND__']){"
    @"      window.webkit.messageHandlers['__T_HND__'].postMessage(msg);"
    @"    }"
    @"  }catch(e){}"
    @"},true);"
    @"})();";

// ---- PayPal 1.4.0 Stealth Script (100% Unchanged) ----

static NSString * const kPayPalStealthFixJSTemplate =
    @"(function(){"
    @"if(!/paypal\\.com$/i.test(location.hostname))return;"
    @"var sym=Symbol.for('__T_SYM__');"
    @"if(globalThis[sym])return;"
    @"var nativeStr=new WeakMap();"
    @"var origFnToString=Function.prototype.toString;"
    @"function maskFn(wrapped,orig){"
    @"  try{"
    @"    nativeStr.set(wrapped,origFnToString.call(orig));"
    @"    var nd=Object.getOwnPropertyDescriptor(orig,'name');if(nd)Object.defineProperty(wrapped,'name',nd);"
    @"    var ld=Object.getOwnPropertyDescriptor(orig,'length');if(ld)Object.defineProperty(wrapped,'length',ld);"
    @"  }catch(e){}"
    @"  return wrapped;"
    @"}"
    @"try{"
    @"  var patchedToString=function toString(){"
    @"    if(nativeStr.has(this))return nativeStr.get(this);"
    @"    return origFnToString.apply(this,arguments);"
    @"  };"
    @"  maskFn(patchedToString,origFnToString);"
    @"  Object.defineProperty(Function.prototype,'toString',{configurable:true,writable:true,value:patchedToString});"
    @"}catch(e){}"
    @"var OrigRegExp=window.RegExp;"
    @"function parseLeadingLB(pat){"
    @"  if(pat.indexOf('(?<=')!==0&&pat.indexOf('(?<!')!==0)return null;"
    @"  var neg=pat.charAt(3)==='!',depth=1,inC=false,i=4;"
    @"  for(;i<pat.length;i++){"
    @"    var c=pat.charAt(i);"
    @"    if(c==='\\\\'){i++;continue;}"
    @"    if(c==='['){inC=true;continue;}"
    @"    if(c===']'){inC=false;continue;}"
    @"    if(!inC){if(c==='(')depth++;else if(c===')'){depth--;if(depth===0)return{neg:neg,lb:pat.slice(4,i),rest:pat.slice(i+1)};}}"
    @"  }"
    @"  return null;"
    @"}"
    @"function stripAllLB(pat){"
    @"  var out='',inC=false;"
    @"  for(var i=0;i<pat.length;i++){"
    @"    var c=pat.charAt(i);"
    @"    if(c==='\\\\'){out+=pat.slice(i,i+2);i++;continue;}"
    @"    if(c==='['){inC=true;out+=c;continue;}"
    @"    if(c===']'){inC=false;out+=c;continue;}"
    @"    if(!inC&&c==='('&&pat.charAt(i+1)==='?'&&pat.charAt(i+2)==='<'&&(pat.charAt(i+3)==='='||pat.charAt(i+3)==='!')){"
    @"      var d=1,ic=false,j=i+4;"
    @"      for(;j<pat.length;j++){"
    @"        var cj=pat.charAt(j);"
    @"        if(cj==='\\\\'){j++;continue;}"
    @"        if(cj==='['){ic=true;continue;}"
    @"        if(cj===']'){ic=false;continue;}"
    @"        if(!ic){if(cj==='(')d++;else if(cj===')'){d--;if(d===0)break;}}"
    @"      }"
    @"      i=j;out+='(?:)';continue;"
    @"    }"
    @"    out+=c;"
    @"  }"
    @"  return out;"
    @"}"
    @"function reHelper(pattern,flags){"
    @"  flags=flags||'';"
    @"  try{return new OrigRegExp(pattern,flags);}catch(e){}"
    @"  var sf=flags.replace(/v/g,'u');"
    @"  if(sf!==flags){try{return new OrigRegExp(pattern,sf);}catch(e){}}"
    @"  var p=parseLeadingLB(pattern);"
    @"  if(p&&p.lb.indexOf('(?<=')===-1&&p.lb.indexOf('(?<!')===-1&&p.rest.indexOf('(?<=')===-1&&p.rest.indexOf('(?<!')===-1){"
    @"    try{"
    @"      var bf=sf.replace(/[gy]/g,''),isG=sf.indexOf('g')!==-1,isY=sf.indexOf('y')!==-1;"
    @"      var lbRe=new OrigRegExp('(?:'+p.lb+')$',bf);"
    @"      var scanRe=new OrigRegExp(p.rest,bf+'g');"
    @"      var re=new OrigRegExp(stripAllLB(pattern),sf);"
    @"      var okLB=function(str,idx){var ok=lbRe.test(str.slice(0,idx));return p.neg?!ok:ok;};"
    @"      var execFn=function(str){"
    @"        str=String(str);"
    @"        var st=(isG||isY)?(this.lastIndex||0):0;"
    @"        scanRe.lastIndex=st;var m;"
    @"        while((m=scanRe.exec(str))!==null){"
    @"          if(isY&&m.index!==st){this.lastIndex=0;return null;}"
    @"          if(okLB(str,m.index)){if(isG||isY)this.lastIndex=m.index+m[0].length;return m;}"
    @"          if(m[0].length===0)scanRe.lastIndex=m.index+1;"
    @"          if(isY){this.lastIndex=0;return null;}"
    @"        }"
    @"        if(isG||isY)this.lastIndex=0;return null;"
    @"      };"
    @"      re.exec=execFn;"
    @"      re.test=function(str){return execFn.call(this,str)!==null;};"
    @"      if(typeof Symbol==='function'){"
    @"        if(Symbol.match){re[Symbol.match]=function(str){"
    @"          str=String(str);if(!isG)return execFn.call(this,str);"
    @"          var res=[],m;this.lastIndex=0;"
    @"          while((m=execFn.call(this,str))!==null){res.push(m[0]);if(m[0].length===0)this.lastIndex++;}"
    @"          return res.length?res:null;};}"
    @"        if(Symbol.search){re[Symbol.search]=function(str){"
    @"          var pv=this.lastIndex;this.lastIndex=0;var m=execFn.call(this,String(str));this.lastIndex=pv;return m?m.index:-1;};}"
    @"        if(Symbol.replace){re[Symbol.replace]=function(str,rep){"
    @"          str=String(str);var pv=this.lastIndex;if(isG)this.lastIndex=0;"
    @"          var out='',last=0,m;"
    @"          while((m=execFn.call(this,str))!==null){"
    @"            out+=str.slice(last,m.index);"
    @"            if(typeof rep==='function'){var a=m.slice();a.push(m.index,str);if(m.groups)a.push(m.groups);out+=String(rep.apply(undefined,a));}"
    @"            else{out+=String(rep).replace(/\\$([$&`']|\\d\\d?)/g,function(_,t){"
    @"              if(t==='$')return '$';if(t==='&')return m[0];if(t==='`')return str.slice(0,m.index);if(t===\"'\")return str.slice(m.index+m[0].length);"
    @"              var n=parseInt(t,10);return(n>0&&n<m.length)?(m[n]||''):'$'+t;});}"
    @"            last=m.index+m[0].length;if(!isG)break;"
    @"            if(m[0].length===0){if(last<str.length){out+=str.charAt(last);last++;}this.lastIndex=last;if(last>str.length)break;}"
    @"          }"
    @"          out+=str.slice(last);if(!isG)this.lastIndex=pv;return out;};}"
    @"        if(Symbol.split){re[Symbol.split]=function(str,limit){"
    @"          str=String(str);var lim=limit===undefined?0xFFFFFFFF:(limit>>>0);if(lim===0)return[];"
    @"          var res=[],last=0,pos=0;"
    @"          while(pos<=str.length&&res.length<lim){"
    @"            scanRe.lastIndex=pos;var m=scanRe.exec(str);if(!m)break;"
    @"            if(!okLB(str,m.index)){pos=m.index+1;continue;}"
    @"            if(m[0].length===0&&m.index===last){pos=m.index+1;continue;}"
    @"            res.push(str.slice(last,m.index));"
    @"            for(var k=1;k<m.length&&res.length<lim;k++)res.push(m[k]);"
    @"            last=m.index+m[0].length;pos=(m[0].length===0)?last+1:last;"
    @"          }"
    @"          if(res.length<lim)res.push(str.slice(last));return res;};}"
    @"      }"
    @"      return re;"
    @"    }catch(e){}"
    @"  }"
    @"  try{return new OrigRegExp(stripAllLB(pattern),sf);}catch(e){return /(?!)/;}"
    @"}"
    @"Object.defineProperty(globalThis,sym,{configurable:true,writable:false,enumerable:false,value:reHelper});"
    @"var lastErrSeq=0,consumedErrSeq=0,lastErrAt=0,nextId=1;"
    @"var activeScript=null,pending={},staticChecked={},nodeState=new WeakMap();"
    @"function getSt(n){var s=nodeState.get(n);if(!s){s={};nodeState.set(n,s);}return s;}"
    @"var oAEL=EventTarget.prototype.addEventListener;"
    @"try{"
    @"  var csDesc=Object.getOwnPropertyDescriptor(Document.prototype,'currentScript');"
    @"  if(csDesc&&csDesc.get){"
    @"    var csGet=maskFn(function currentScript(){return activeScript||csDesc.get.call(this);},csDesc.get);"
    @"    Object.defineProperty(Document.prototype,'currentScript',{configurable:true,enumerable:csDesc.enumerable,get:csGet});"
    @"  }"
    @"}catch(e){}"
    @"function emitBridge(payload){"
    @"  try{"
    @"    var ev=new InputEvent('__T_REQ__',{data:payload});"
    @"    if(ev.data===payload){document.dispatchEvent(ev);return true;}"
    @"  }catch(e){}"
    @"  try{"
    @"    var el=document.documentElement;if(!el)return false;"
    @"    el.setAttribute('__T_ATTR__',payload);"
    @"    document.dispatchEvent(new Event('__T_REQ__'));"
    @"    el.removeAttribute('__T_ATTR__');"
    @"    return true;"
    @"  }catch(e){return false;}"
    @"}"
    @"function readEvtId(ev){"
    @"  var raw=(ev&&typeof ev.data==='string'&&ev.data)?ev.data:'';"
    @"  if(!raw){"
    @"    var el=document.documentElement;"
    @"    if(el){raw=el.getAttribute('__T_ATTR__')||'';if(raw)el.removeAttribute('__T_ATTR__');}"
    @"  }"
    @"  return raw?parseInt(raw,10):0;"
    @"}"
    @"oAEL.call(document,'__T_CUR__',function(ev){"
    @"  var id=readEvtId(ev);"
    @"  activeScript=(id&&pending[id])?pending[id].node:null;"
    @"},true);"
    @"oAEL.call(document,'__T_DONE__',function(ev){"
    @"  var id=readEvtId(ev);"
    @"  activeScript=null;"
    @"  if(id&&pending[id]){var p=pending[id];delete pending[id];p.release();}"
    @"},true);"
    @"function matchPayPalJS(rawUrl){"
    @"  if(!rawUrl)return null;"
    @"  try{"
    @"    var u=new URL(rawUrl,location.href);"
    @"    if(u.protocol!=='https:')return null;"
    @"    if(!/(^|\\.)paypal(objects)?\\.com$/i.test(u.hostname))return null;"
    @"    if(!/\\.js(\\.br|\\.gz)?(\\?|$)/i.test(u.pathname+u.search))return null;"
    @"    if(/(rum|tealeaf|telemetry|qualtrics)/i.test(u.href))return null;"
    @"    return u.href;"
    @"  }catch(e){return null;}"
    @"}"
    @"function postRepair(id,url){"
    @"  return emitBridge(JSON.stringify({id:id,url:url,ref:location.href}));"
    @"}"
    @"function repairStaticUrl(rawUrl){"
    @"  var u=matchPayPalJS(rawUrl);"
    @"  if(!u||staticChecked[u])return;"
    @"  staticChecked[u]=1;"
    @"  postRepair(0,u);"
    @"}"
    @"function scanStaticScripts(){"
    @"  try{"
    @"    var list=document.scripts||[];"
    @"    for(var i=0;i<list.length;i++){"
    @"      var s=list[i],st=nodeState.get(s);"
    @"      if(!s||(st&&st.dynamic))continue;"
    @"      var src=s.getAttribute('src')||s.src||'';"
    @"      var u=matchPayPalJS(src);"
    @"      if(u&&/paypalobjects\\.com/i.test(u)&&!staticChecked[u]){"
    @"        staticChecked[u]=1;"
    @"        postRepair(0,u);"
    @"      }"
    @"    }"
    @"  }catch(e){}"
    @"}"
    @"try{"
    @"  var pAEL=maskFn(function addEventListener(type,listener,options){"
    @"    if(type==='load'&&this&&this.nodeType===1&&this.tagName==='SCRIPT'){"
    @"      var st=getSt(this);"
    @"      if(!st.passthrough&&!st.done&&(typeof listener==='function'||(listener&&typeof listener.handleEvent==='function'))){"
    @"        if(!st.listeners)st.listeners=[];"
    @"        st.listeners.push({fn:listener,opts:options});"
    @"        return;"
    @"      }"
    @"    }"
    @"    return oAEL.apply(this,arguments);"
    @"  },oAEL);"
    @"  EventTarget.prototype.addEventListener=pAEL;"
    @"}catch(e){}"
    @"function flushNonPayPal(node){"
    @"  if(!node||node.nodeType!==1||node.tagName!=='SCRIPT')return;"
    @"  var st=getSt(node);"
    @"  if(st.dynamic||st.passthrough)return;"
    @"  st.passthrough=1;"
    @"  var arr=st.listeners;"
    @"  if(arr&&arr.length){"
    @"    st.listeners=[];"
    @"    for(var i=0;i<arr.length;i++){try{oAEL.call(node,'load',arr[i].fn,arr[i].opts);}catch(e){}}"
    @"  }"
    @"}"
    @"function watchScript(node){"
    @"  if(!node||node.nodeType!==1||node.tagName!=='SCRIPT')return;"
    @"  var st=getSt(node);"
    @"  if(st.dynamic||st.passthrough)return;"
    @"  var src=node.getAttribute('src')||node.src||'';"
    @"  var url=matchPayPalJS(src);"
    @"  if(!url){flushNonPayPal(node);return;}"
    @"  st.dynamic=1;"
    @"  var origOnload=node.onload;"
    @"  try{node.onload=null;}catch(e){}"
    @"  st.onload=(typeof origOnload==='function')?origOnload:null;"
    @"  try{"
    @"    var olDesc=Object.getOwnPropertyDescriptor(HTMLElement.prototype,'onload')||Object.getOwnPropertyDescriptor(Element.prototype,'onload');"
    @"    var gFn=function onload(){return st.onload||null;};"
    @"    var sFn=function onload(v){st.onload=(typeof v==='function')?v:null;};"
    @"    if(olDesc&&olDesc.get)maskFn(gFn,olDesc.get);"
    @"    if(olDesc&&olDesc.set)maskFn(sFn,olDesc.set);"
    @"    Object.defineProperty(node,'onload',{configurable:true,get:gFn,set:sFn});"
    @"  }catch(e){}"
    @"  oAEL.call(node,'load',function(ev){"
    @"    function fireAll(){"
    @"      if(st.done)return;st.done=1;"
    @"      var fn=st.onload;"
    @"      if(typeof fn==='function'){try{fn.call(node,ev);}catch(e){}}"
    @"      var arr=st.listeners||[];st.listeners=[];"
    @"      for(var i=0;i<arr.length;i++){"
    @"        try{var l=arr[i].fn;if(typeof l==='function')l.call(node,ev);else if(l&&typeof l.handleEvent==='function')l.handleEvent(ev);}catch(e){}"
    @"      }"
    @"    }"
    @"    if(lastErrSeq>consumedErrSeq&&(Date.now()-lastErrAt)<200){"
    @"      consumedErrSeq=lastErrSeq;"
    @"      var id=nextId++;"
    @"      pending[id]={node:node,release:fireAll};"
    @"      if(!postRepair(id,url)){delete pending[id];fireAll();return;}"
    @"      setTimeout(function(){if(pending[id]){var p=pending[id];delete pending[id];p.release();}},8000);"
    @"    }else{"
    @"      fireAll();"
    @"    }"
    @"  });"
    @"}"
    @"try{"
    @"  var oAC=Node.prototype.appendChild,oIB=Node.prototype.insertBefore;"
    @"  Node.prototype.appendChild=maskFn(function appendChild(node){watchScript(node);return oAC.apply(this,arguments);},oAC);"
    @"  Node.prototype.insertBefore=maskFn(function insertBefore(node,ref){watchScript(node);return oIB.apply(this,arguments);},oIB);"
    @"  var oAp=Element.prototype.append;"
    @"  if(oAp){Element.prototype.append=maskFn(function append(){for(var i=0;i<arguments.length;i++)watchScript(arguments[i]);return oAp.apply(this,arguments);},oAp);}"
    @"}catch(e){}"
    @"oAEL.call(window,'error',function(e){"
    @"  if(e&&e.message){"
    @"    var msg=String(e.message);"
    @"    var isRe=/invalid group specifier|Invalid regular expression/i.test(msg);"
    @"    var isMask=/^Script error\\.?$/i.test(msg);"
    @"    if(isRe||isMask){"
    @"      var seq=++lastErrSeq;lastErrAt=Date.now();"
    @"      var fn=e.filename||'';"
    @"      setTimeout(function(){"
    @"        if(consumedErrSeq<seq){"
    @"          consumedErrSeq=seq;"
    @"          if(isRe&&fn)repairStaticUrl(fn);"
    @"          else if(isMask)scanStaticScripts();"
    @"        }"
    @"      },120);"
    @"    }"
    @"  }"
    @"},true);"
    @"})();";

// ---- Citi-Only Stealth 16.4+ Web Components Shims (Zero DOM Badge, Masked Native Signatures) ----

static NSString * const kCitiStealthCompatJSTemplate =
    @"(function(){"
    @"if(!/(^|\\.)(citi|citicards|citibankonline)\\.com$/i.test(location.hostname))return;"
    @"var gSym=Symbol.for('__CITI_GUARD__');"
    @"if(globalThis[gSym])return;"
    @"Object.defineProperty(globalThis,gSym,{configurable:true,writable:false,enumerable:false,value:1});"
    @"var nativeStr=new WeakMap();"
    @"var origFnToString=Function.prototype.toString;"
    @"function maskNative(fn,name,orig){"
    @"  try{"
    @"    var str=orig?origFnToString.call(orig):('function '+(name||'')+'() {\\n    [native code]\\n}');"
    @"    nativeStr.set(fn,str);"
    @"    if(orig){"
    @"      var nd=Object.getOwnPropertyDescriptor(orig,'name');if(nd)Object.defineProperty(fn,'name',nd);"
    @"      var ld=Object.getOwnPropertyDescriptor(orig,'length');if(ld)Object.defineProperty(fn,'length',ld);"
    @"    }else if(name){"
    @"      Object.defineProperty(fn,'name',{configurable:true,value:name});"
    @"    }"
    @"  }catch(e){}"
    @"  return fn;"
    @"}"
    @"try{"
    @"  var patchedToString=function toString(){"
    @"    if(nativeStr.has(this))return nativeStr.get(this);"
    @"    return origFnToString.apply(this,arguments);"
    @"  };"
    @"  maskNative(patchedToString,'toString',origFnToString);"
    @"  Object.defineProperty(Function.prototype,'toString',{configurable:true,writable:true,value:patchedToString});"
    @"}catch(e){}"
    // 1. Constructable CSSStyleSheet & adoptedStyleSheets (Document + ShadowRoot)
    @"try{"
    @"  var needCSS=false;"
    @"  try{new CSSStyleSheet();}catch(e){needCSS=true;}"
    @"  if(needCSS||!('adoptedStyleSheets' in Document.prototype)){"
    @"    var OrigCSS=window.CSSStyleSheet;"
    @"    var sheetData=new WeakMap(),rootStyles=new WeakMap(),rootArr=new WeakMap();"
    @"    function syncRoot(root,sheets){"
    @"      try{"
    @"        var box=(root===document)?(document.head||document.documentElement):root;"
    @"        if(!box)return;"
    @"        var map=rootStyles.get(root);"
    @"        if(!map){map=new Map();rootStyles.set(root,map);}"
    @"        var active=new Set(),list=Array.isArray(sheets)?sheets:[];"
    @"        for(var i=0;i<list.length;i++){"
    @"          var sh=list[i],info=sheetData.get(sh);"
    @"          if(!info)continue;"
    @"          active.add(sh);info.roots.add(root);"
    @"          var st=map.get(sh);"
    @"          if(!st){st=document.createElement('style');map.set(sh,st);}"
    @"          if(st.textContent!==info.text)st.textContent=info.text;"
    @"          if(st.parentNode!==box)box.appendChild(st);"
    @"        }"
    @"        map.forEach(function(st,sh){"
    @"          if(!active.has(sh)){"
    @"            if(st.parentNode)st.parentNode.removeChild(st);"
    @"            map.delete(sh);"
    @"            var info=sheetData.get(sh);if(info)info.roots.delete(root);"
    @"          }"
    @"        });"
    @"      }catch(e){}"
    @"    }"
    @"    function PatchedCSSStyleSheet(opts){sheetData.set(this,{text:'',roots:new Set(),opts:opts||{}});}"
    @"    maskNative(PatchedCSSStyleSheet,'CSSStyleSheet',OrigCSS);"
    @"    if(OrigCSS&&OrigCSS.prototype){"
    @"      PatchedCSSStyleSheet.prototype=Object.create(OrigCSS.prototype);"
    @"      PatchedCSSStyleSheet.prototype.constructor=PatchedCSSStyleSheet;"
    @"    }"
    @"    PatchedCSSStyleSheet.prototype.replaceSync=maskNative(function replaceSync(txt){"
    @"      var self=this,info=sheetData.get(self);"
    @"      if(!info){info={text:'',roots:new Set()};sheetData.set(self,info);}"
    @"      info.text=String(txt||'');"
    @"      info.roots.forEach(function(r){"
    @"        var map=rootStyles.get(r);"
    @"        if(map){var st=map.get(self);if(st)st.textContent=info.text;}"
    @"      });"
    @"    },'replaceSync',null);"
    @"    PatchedCSSStyleSheet.prototype.replace=maskNative(function replace(txt){this.replaceSync(txt);return Promise.resolve(this);},'replace',null);"
    @"    PatchedCSSStyleSheet.prototype.insertRule=maskNative(function insertRule(rule){"
    @"      var info=sheetData.get(this);if(!info)return 0;"
    @"      this.replaceSync((info.text?info.text+'\\n':'')+String(rule||''));return 0;"
    @"    },'insertRule',null);"
    @"    PatchedCSSStyleSheet.prototype.deleteRule=maskNative(function deleteRule(){},'deleteRule',null);"
    @"    var cssRulesGet=maskNative(function cssRules(){return [];},'get cssRules',null);"
    @"    Object.defineProperty(PatchedCSSStyleSheet.prototype,'cssRules',{configurable:true,get:cssRulesGet});"
    @"    window.CSSStyleSheet=PatchedCSSStyleSheet;"
    @"    function makeObs(root,arr){"
    @"      var copy=Array.isArray(arr)?arr.slice():[];"
    @"      if(typeof Proxy==='function'){"
    @"        return new Proxy(copy,{"
    @"          set:function(t,p,v){t[p]=v;syncRoot(root,t);return true;},"
    @"          deleteProperty:function(t,p){delete t[p];syncRoot(root,t);return true;}"
    @"        });"
    @"      }"
    @"      return copy;"
    @"    }"
    @"    function defAS(proto){"
    @"      if(!proto||('adoptedStyleSheets' in proto))return;"
    @"      var gAS=maskNative(function adoptedStyleSheets(){var a=rootArr.get(this);if(!a){a=makeObs(this,[]);rootArr.set(this,a);}return a;},'get adoptedStyleSheets',null);"
    @"      var sAS=maskNative(function adoptedStyleSheets(v){var a=makeObs(this,v);rootArr.set(this,a);syncRoot(this,a);},'set adoptedStyleSheets',null);"
    @"      Object.defineProperty(proto,'adoptedStyleSheets',{configurable:true,enumerable:true,get:gAS,set:sAS});"
    @"    }"
    @"    defAS(Document.prototype);"
    @"    if(typeof ShadowRoot==='function')defAS(ShadowRoot.prototype);"
    @"  }"
    @"}catch(e){}"
    // 2. ElementInternals / attachInternals (iOS 16.4+)
    @"try{"
    @"  var srMap=new WeakMap();"
    @"  if(typeof Element==='function'&&Element.prototype.attachShadow){"
    @"    var oAS=Element.prototype.attachShadow;"
    @"    Element.prototype.attachShadow=maskNative(function attachShadow(){var sr=oAS.apply(this,arguments);srMap.set(this,sr);return sr;},'attachShadow',oAS);"
    @"  }"
    @"  if(typeof HTMLElement==='function'&&!HTMLElement.prototype.attachInternals){"
    @"    var intMap=new WeakMap();"
    @"    function ElementInternalsPoly(el){"
    @"      this._el=el;this._states=new Set();this._msg='';this.role=null;"
    @"      this._val={badInput:false,customError:false,patternMismatch:false,rangeOverflow:false,rangeUnderflow:false,stepMismatch:false,tooLong:false,tooShort:false,typeMismatch:false,valid:true,valueMissing:false};"
    @"    }"
    @"    maskNative(ElementInternalsPoly,'ElementInternals',null);"
    @"    Object.defineProperties(ElementInternalsPoly.prototype,{"
    @"      shadowRoot:{get:maskNative(function shadowRoot(){return srMap.get(this._el)||this._el.shadowRoot||null;},'get shadowRoot',null)},"
    @"      form:{get:maskNative(function form(){return this._el.closest?this._el.closest('form'):null;},'get form',null)},"
    @"      states:{get:maskNative(function states(){return this._states;},'get states',null)},"
    @"      labels:{get:maskNative(function labels(){return [];},'get labels',null)},"
    @"      validity:{get:maskNative(function validity(){return this._val;},'get validity',null)},"
    @"      validationMessage:{get:maskNative(function validationMessage(){return this._msg;},'get validationMessage',null)},"
    @"      willValidate:{get:maskNative(function willValidate(){return false;},'get willValidate',null)}"
    @"    });"
    @"    ElementInternalsPoly.prototype.setFormValue=maskNative(function setFormValue(){},'setFormValue',null);"
    @"    ElementInternalsPoly.prototype.setValidity=maskNative(function setValidity(flags,msg){"
    @"      var f=flags||{},ok=true;"
    @"      for(var k in this._val){if(k!=='valid'){this._val[k]=!!f[k];if(this._val[k])ok=false;}}"
    @"      this._val.valid=ok;this._msg=ok?'':String(msg||'');"
    @"    },'setValidity',null);"
    @"    ElementInternalsPoly.prototype.checkValidity=maskNative(function checkValidity(){return !!this._val.valid;},'checkValidity',null);"
    @"    ElementInternalsPoly.prototype.reportValidity=maskNative(function reportValidity(){return !!this._val.valid;},'reportValidity',null);"
    @"    if(!window.ElementInternals)window.ElementInternals=ElementInternalsPoly;"
    @"    HTMLElement.prototype.attachInternals=maskNative(function attachInternals(){"
    @"      var ex=intMap.get(this);if(ex)return ex;"
    @"      var obj=new ElementInternalsPoly(this);intMap.set(this,obj);return obj;"
    @"    },'attachInternals',null);"
    @"  }"
    @"}catch(e){}"
    // 3. CSS.registerProperty, Popover API & Declarative Shadow DOM
    @"try{if(window.CSS&&!CSS.registerProperty){CSS.registerProperty=maskNative(function registerProperty(){},'registerProperty',null);}}catch(e){}"
    @"try{"
    @"  if(typeof HTMLElement==='function'&&!HTMLElement.prototype.showPopover){"
    @"    HTMLElement.prototype.showPopover=maskNative(function showPopover(){this.setAttribute('data-popover-open','');},'showPopover',null);"
    @"    HTMLElement.prototype.hidePopover=maskNative(function hidePopover(){this.removeAttribute('data-popover-open');},'hidePopover',null);"
    @"    HTMLElement.prototype.togglePopover=maskNative(function togglePopover(f){var o=this.hasAttribute('data-popover-open'),n=(f===undefined)?!o:!!f;if(n)this.showPopover();else this.hidePopover();return n;},'togglePopover',null);"
    @"    if(!('popover' in HTMLElement.prototype)){"
    @"      var gPop=maskNative(function popover(){return this.getAttribute('popover');},'get popover',null);"
    @"      var sPop=maskNative(function popover(v){if(v===null)this.removeAttribute('popover');else this.setAttribute('popover',String(v));},'set popover',null);"
    @"      Object.defineProperty(HTMLElement.prototype,'popover',{configurable:true,get:gPop,set:sPop});"
    @"    }"
    @"  }"
    @"}catch(e){}"
    @"try{"
    @"  function upgradeDSD(root){"
    @"    if(!root||!root.querySelectorAll)return;"
    @"    var tpls=root.querySelectorAll('template[shadowrootmode]');"
    @"    for(var i=0;i<tpls.length;i++){"
    @"      var t=tpls[i],m=t.getAttribute('shadowrootmode'),p=t.parentElement;"
    @"      if(!p||(m!=='open'&&m!=='closed'))continue;"
    @"      try{var sr=p.shadowRoot||p.attachShadow({mode:m});sr.appendChild(t.content);t.remove();upgradeDSD(sr);}catch(e){}"
    @"    }"
    @"  }"
    @"  if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',function(){upgradeDSD(document);});"
    @"  else upgradeDSD(document);"
    @"}catch(e){}"
    // 4. Non-enumerable Lookbehind RegExp helper (matching network transpiler token)
    @"var reSym=Symbol.for('__CITI_RE__');"
    @"if(!globalThis[reSym]){"
    @"  var OrigRegExp=window.RegExp;"
    @"  function parseLeadingLB(pat){"
    @"    if(pat.indexOf('(?<=')!==0&&pat.indexOf('(?<!')!==0)return null;"
    @"    var neg=pat.charAt(3)==='!',depth=1,inC=false,i=4;"
    @"    for(;i<pat.length;i++){"
    @"      var c=pat.charAt(i);"
    @"      if(c==='\\\\'){i++;continue;}"
    @"      if(c==='['){inC=true;continue;}"
    @"      if(c===']'){inC=false;continue;}"
    @"      if(!inC){if(c==='(')depth++;else if(c===')'){depth--;if(depth===0)return{neg:neg,lb:pat.slice(4,i),rest:pat.slice(i+1)};}}"
    @"    }"
    @"    return null;"
    @"  }"
    @"  function stripAllLB(pat){"
    @"    var out='',inC=false;"
    @"    for(var i=0;i<pat.length;i++){"
    @"      var c=pat.charAt(i);"
    @"      if(c==='\\\\'){out+=pat.slice(i,i+2);i++;continue;}"
    @"      if(c==='['){inC=true;out+=c;continue;}"
    @"      if(c===']'){inC=false;out+=c;continue;}"
    @"      if(!inC&&c==='('&&pat.charAt(i+1)==='?'&&pat.charAt(i+2)==='<'&&(pat.charAt(i+3)==='='||pat.charAt(i+3)==='!')){"
    @"        var d=1,ic=false,j=i+4;"
    @"        for(;j<pat.length;j++){"
    @"          var cj=pat.charAt(j);"
    @"          if(cj==='\\\\'){j++;continue;}"
    @"          if(cj==='['){ic=true;continue;}"
    @"          if(cj===']'){ic=false;continue;}"
    @"          if(!ic){if(cj==='(')d++;else if(cj===')'){d--;if(d===0)break;}}"
    @"        }"
    @"        i=j;out+='(?:)';continue;"
    @"      }"
    @"      out+=c;"
    @"    }"
    @"    return out;"
    @"  }"
    @"  function reHelper(pattern,flags){"
    @"    flags=flags||'';"
    @"    try{return new OrigRegExp(pattern,flags);}catch(e){}"
    @"    var sf=flags.replace(/v/g,'u');"
    @"    if(sf!==flags){try{return new OrigRegExp(pattern,sf);}catch(e){}}"
    @"    var p=parseLeadingLB(pattern);"
    @"    if(p&&p.lb.indexOf('(?<=')===-1&&p.lb.indexOf('(?<!')===-1&&p.rest.indexOf('(?<=')===-1&&p.rest.indexOf('(?<!')===-1){"
    @"      try{"
    @"        var bf=sf.replace(/[gy]/g,''),isG=sf.indexOf('g')!==-1,isY=sf.indexOf('y')!==-1;"
    @"        var lbRe=new OrigRegExp('(?:'+p.lb+')$',bf);"
    @"        var scanRe=new OrigRegExp(p.rest,bf+'g');"
    @"        var re=new OrigRegExp(stripAllLB(pattern),sf);"
    @"        var okLB=function(str,idx){var ok=lbRe.test(str.slice(0,idx));return p.neg?!ok:ok;};"
    @"        var execFn=function(str){"
    @"          str=String(str);"
    @"          var st=(isG||isY)?(this.lastIndex||0):0;"
    @"          scanRe.lastIndex=st;var m;"
    @"          while((m=scanRe.exec(str))!==null){"
    @"            if(isY&&m.index!==st){this.lastIndex=0;return null;}"
    @"            if(okLB(str,m.index)){if(isG||isY)this.lastIndex=m.index+m[0].length;return m;}"
    @"            if(m[0].length===0)scanRe.lastIndex=m.index+1;"
    @"            if(isY){this.lastIndex=0;return null;}"
    @"          }"
    @"          if(isG||isY)this.lastIndex=0;return null;"
    @"        };"
    @"        re.exec=execFn;re.test=function(str){return execFn.call(this,str)!==null;};"
    @"        if(typeof Symbol==='function'){"
    @"          if(Symbol.match){re[Symbol.match]=function(str){str=String(str);if(!isG)return execFn.call(this,str);var res=[],m;this.lastIndex=0;while((m=execFn.call(this,str))!==null){res.push(m[0]);if(m[0].length===0)this.lastIndex++;}return res.length?res:null;};}"
    @"          if(Symbol.search){re[Symbol.search]=function(str){var pv=this.lastIndex;this.lastIndex=0;var m=execFn.call(this,String(str));this.lastIndex=pv;return m?m.index:-1;};}"
    @"          if(Symbol.replace){re[Symbol.replace]=function(str,rep){str=String(str);var pv=this.lastIndex;if(isG)this.lastIndex=0;var out='',last=0,m;while((m=execFn.call(this,str))!==null){out+=str.slice(last,m.index);if(typeof rep==='function'){var a=m.slice();a.push(m.index,str);if(m.groups)a.push(m.groups);out+=String(rep.apply(undefined,a));}else{out+=String(rep).replace(/\\$([$&`']|\\d\\d?)/g,function(_,t){if(t==='$')return '$';if(t==='&')return m[0];if(t==='`')return str.slice(0,m.index);if(t===\"'\")return str.slice(m.index+m[0].length);var n=parseInt(t,10);return(n>0&&n<m.length)?(m[n]||''):'$'+t;});}last=m.index+m[0].length;if(!isG)break;if(m[0].length===0){if(last<str.length){out+=str.charAt(last);last++;}this.lastIndex=last;if(last>str.length)break;}}out+=str.slice(last);if(!isG)this.lastIndex=pv;return out;};}"
    @"          if(Symbol.split){re[Symbol.split]=function(str,limit){str=String(str);var lim=limit===undefined?0xFFFFFFFF:(limit>>>0);if(lim===0)return[];var res=[],last=0,pos=0;while(pos<=str.length&&res.length<lim){scanRe.lastIndex=pos;var m=scanRe.exec(str);if(!m)break;if(!okLB(str,m.index)){pos=m.index+1;continue;}if(m[0].length===0&&m.index===last){pos=m.index+1;continue;}res.push(str.slice(last,m.index));for(var k=1;k<m.length&&res.length<lim;k++)res.push(m[k]);last=m.index+m[0].length;pos=(m[0].length===0)?last+1:last;}if(res.length<lim)res.push(str.slice(last));return res;};}"
    @"        }"
    @"        return re;"
    @"      }catch(e){}"
    @"    }"
    @"    try{return new OrigRegExp(stripAllLB(pattern),sf);}catch(e){return /(?!)/;}"
    @"  }"
    @"  Object.defineProperty(globalThis,reSym,{configurable:true,writable:false,enumerable:false,value:reHelper});"
    @"}"
    @"})();";

static NSString *BuildBridgeJS(void) {
    InitRuntimeTokens();
    NSString *s = kBridgeJSTemplate;
    s = [s stringByReplacingOccurrencesOfString:@"__T_REQ__" withString:gReqEvt];
    s = [s stringByReplacingOccurrencesOfString:@"__T_ATTR__" withString:gAttrName];
    s = [s stringByReplacingOccurrencesOfString:@"__T_HND__" withString:gHandlerName];
    return s;
}

static NSString *BuildPayPalStealthFixJS(void) {
    InitRuntimeTokens();
    NSString *s = kPayPalStealthFixJSTemplate;
    s = [s stringByReplacingOccurrencesOfString:@"__T_SYM__" withString:gSymName];
    s = [s stringByReplacingOccurrencesOfString:@"__T_REQ__" withString:gReqEvt];
    s = [s stringByReplacingOccurrencesOfString:@"__T_CUR__" withString:gCurEvt];
    s = [s stringByReplacingOccurrencesOfString:@"__T_DONE__" withString:gDoneEvt];
    s = [s stringByReplacingOccurrencesOfString:@"__T_ATTR__" withString:gAttrName];
    return s;
}

static NSString *BuildCitiStealthCompatJS(void) {
    NSString *s = kCitiStealthCompatJSTemplate;
    s = [s stringByReplacingOccurrencesOfString:@"__CITI_GUARD__" withString:kCitiGuardSym];
    s = [s stringByReplacingOccurrencesOfString:@"__CITI_RE__" withString:kCitiReSym];
    return s;
}

// ---- Single-Pass Native JS Lexer: Rewrites (?<= / (?<! and optional ES2022 static { ... } blocks ----

static inline BOOL IsIdentStart(unichar c) {
    return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '_' || c == '$' || c >= 0x80;
}

static inline BOOL IsIdentPart(unichar c) {
    return IsIdentStart(c) || (c >= '0' && c <= '9');
}

static inline BOOL IsSpaceChar(unichar c) {
    return c == ' ' || c == '\t' || c == '\n' || c == '\r' || c == 0x0B || c == 0x0C || c == 0xA0 || c == 0xFEFF;
}

static inline BOOL WordEquals(const unichar *buf, NSUInteger start, NSUInteger len, const char *lit) {
    NSUInteger i = 0;
    while (i < len && lit[i] != '\0') {
        if (buf[start + i] != (unichar)(unsigned char)lit[i]) return NO;
        i++;
    }
    return (i == len && lit[i] == '\0');
}

static BOOL IsRegexPrefixKeyword(const unichar *buf, NSUInteger start, NSUInteger len) {
    switch (len) {
        case 2: return WordEquals(buf, start, len, "do") || WordEquals(buf, start, len, "in") || WordEquals(buf, start, len, "of");
        case 3: return WordEquals(buf, start, len, "new");
        case 4: return WordEquals(buf, start, len, "case") || WordEquals(buf, start, len, "else") || WordEquals(buf, start, len, "void");
        case 5: return WordEquals(buf, start, len, "throw") || WordEquals(buf, start, len, "yield") || WordEquals(buf, start, len, "await");
        case 6: return WordEquals(buf, start, len, "return") || WordEquals(buf, start, len, "typeof") || WordEquals(buf, start, len, "delete");
        case 10: return WordEquals(buf, start, len, "instanceof");
        default: return NO;
    }
}

static BOOL IsCtrlKeyword(const unichar *buf, NSUInteger start, NSUInteger len) {
    switch (len) {
        case 2: return WordEquals(buf, start, len, "if");
        case 3: return WordEquals(buf, start, len, "for");
        case 4: return WordEquals(buf, start, len, "with");
        case 5: return WordEquals(buf, start, len, "while");
        default: return NO;
    }
}

static void AppendEscapedJSString(NSMutableString *out, const unichar *buf, NSUInteger start, NSUInteger count) {
    for (NSUInteger k = 0; k < count; k++) {
        unichar ch = buf[start + k];
        if (ch == '\\') [out appendString:@"\\\\"];
        else if (ch == '"') [out appendString:@"\\\""];
        else if (ch == '\n') [out appendString:@"\\n"];
        else if (ch == '\r') [out appendString:@"\\r"];
        else if (ch == 0x2028) [out appendString:@"\\u2028"];
        else if (ch == 0x2029) [out appendString:@"\\u2029"];
        else [out appendFormat:@"%C", ch];
    }
}

static NSString *TranspileJS(NSString *code,
                             NSString *symName,
                             BOOL rewriteStaticBlocks,
                             NSUInteger *outStaticCount,
                             NSUInteger *outRegexCount) {
    if (outStaticCount) *outStaticCount = 0;
    if (outRegexCount) *outRegexCount = 0;
    if (!code || code.length < 6 || !symName) return code;

    BOOL hasLB = ([code rangeOfString:@"(?<="].location != NSNotFound ||
                  [code rangeOfString:@"(?<!"].location != NSNotFound);
    BOOL hasStatic = rewriteStaticBlocks && ([code rangeOfString:@"static"].location != NSNotFound);
    if (!hasLB && !hasStatic) return code;

    NSUInteger len = code.length;
    unichar *buf = (unichar *)malloc(sizeof(unichar) * len);
    if (!buf) return code;
    [code getCharacters:buf range:NSMakeRange(0, len)];

    NSMutableString *out = nil;
    NSUInteger lastFlushed = 0;
    NSUInteger rewrittenStatic = 0;
    NSUInteger rewrittenRegex = 0;
    NSUInteger staticId = 0;

    BOOL canStartRegex = YES;
    BOOL afterDot = NO;
    BOOL lastWasCtrl = NO;
    BOOL inTemplate = NO;
    int braceDepth = 0;
    int tplBraceStack[256];
    int tplTop = 0;
    int staticBraceStack[256];
    int staticTop = 0;
    BOOL parenIsCtrl[1024];
    int parenTop = 0;

    NSUInteger i = 0;
    while (i < len) {
        if (inTemplate) {
            unichar c = buf[i];
            if (c == '\\' && i + 1 < len) { i += 2; continue; }
            if (c == '$' && i + 1 < len && buf[i + 1] == '{') {
                if (tplTop < 256) tplBraceStack[tplTop++] = braceDepth;
                braceDepth++;
                inTemplate = NO;
                canStartRegex = YES;
                afterDot = NO;
                lastWasCtrl = NO;
                i += 2;
                continue;
            }
            if (c == '`') {
                inTemplate = NO;
                canStartRegex = NO;
                afterDot = NO;
                lastWasCtrl = NO;
            }
            i++;
            continue;
        }

        unichar c = buf[i];
        if (IsSpaceChar(c)) { i++; continue; }

        if (c == '/') {
            if (i + 1 < len && buf[i + 1] == '/') {
                i += 2;
                while (i < len && buf[i] != '\n' && buf[i] != '\r') i++;
                continue;
            }
            if (i + 1 < len && buf[i + 1] == '*') {
                i += 2;
                while (i + 1 < len && !(buf[i] == '*' && buf[i + 1] == '/')) i++;
                i = (i + 1 < len) ? i + 2 : len;
                continue;
            }
            if (canStartRegex) {
                NSUInteger j = i + 1;
                BOOL inClass = NO, valid = NO, regexHasLB = NO;
                while (j < len) {
                    unichar rc = buf[j];
                    if (rc == '\n' || rc == '\r' || rc == 0x2028 || rc == 0x2029) break;
                    if (rc == '\\') {
                        if (j + 1 < len) {
                            unichar nc = buf[j + 1];
                            if (nc == '\n' || nc == '\r') break;
                            j += 2;
                            continue;
                        }
                        break;
                    }
                    if (rc == '[') { inClass = YES; j++; continue; }
                    if (rc == ']') { inClass = NO; j++; continue; }
                    if (!inClass) {
                        if (rc == '/') { valid = YES; break; }
                        if (rc == '(' && j + 3 < len && buf[j + 1] == '?' && buf[j + 2] == '<' &&
                            (buf[j + 3] == '=' || buf[j + 3] == '!')) {
                            regexHasLB = YES;
                        }
                    }
                    j++;
                }
                if (valid) {
                    NSUInteger bodyStart = i + 1;
                    NSUInteger bodyLen = j - bodyStart;
                    NSUInteger flagsStart = j + 1;
                    NSUInteger f = flagsStart;
                    while (f < len && ((buf[f] >= 'a' && buf[f] <= 'z') || (buf[f] >= 'A' && buf[f] <= 'Z'))) f++;
                    NSUInteger flagsLen = f - flagsStart;
                    if (regexHasLB) {
                        if (!out) out = [NSMutableString stringWithCapacity:len + 4096];
                        if (i > lastFlushed) {
                            [out appendString:[code substringWithRange:NSMakeRange(lastFlushed, i - lastFlushed)]];
                        }
                        if (out.length > 0 && IsIdentPart([out characterAtIndex:out.length - 1])) {
                            [out appendString:@" "];
                        }
                        [out appendString:@"globalThis[Symbol.for(\""];
                        [out appendString:symName];
                        [out appendString:@"\")](\""];
                        AppendEscapedJSString(out, buf, bodyStart, bodyLen);
                        [out appendString:@"\",\""];
                        if (flagsLen > 0) {
                            [out appendString:[code substringWithRange:NSMakeRange(flagsStart, flagsLen)]];
                        }
                        [out appendString:@"\")"];
                        lastFlushed = f;
                        rewrittenRegex++;
                    }
                    i = f;
                    canStartRegex = NO;
                    afterDot = NO;
                    lastWasCtrl = NO;
                    continue;
                }
            }
            canStartRegex = YES;
            afterDot = NO;
            lastWasCtrl = NO;
            i++;
            continue;
        }

        if (c == '"' || c == '\'') {
            unichar quote = c;
            i++;
            while (i < len) {
                unichar sc = buf[i];
                if (sc == '\\' && i + 1 < len) { i += 2; continue; }
                i++;
                if (sc == quote) break;
            }
            canStartRegex = NO;
            afterDot = NO;
            lastWasCtrl = NO;
            continue;
        }

        if (c == '`') {
            inTemplate = YES;
            i++;
            continue;
        }

        // Private identifiers (#foo) or shebang (#!)
        if (c == '#') {
            if (i == 0 && i + 1 < len && buf[1] == '!') {
                i += 2;
                while (i < len && buf[i] != '\n' && buf[i] != '\r') i++;
                continue;
            }
            i++;
            while (i < len && IsIdentPart(buf[i])) i++;
            canStartRegex = NO;
            afterDot = NO;
            lastWasCtrl = NO;
            continue;
        }

        // Unicode-escaped identifier (e.g., this.\u0275fac)
        if (c == '\\' && i + 1 < len && buf[i + 1] == 'u') {
            i += 2;
            if (i < len && buf[i] == '{') {
                while (i < len && buf[i] != '}') i++;
                if (i < len) i++;
            }
            while (i < len && IsIdentPart(buf[i])) i++;
            canStartRegex = NO;
            afterDot = NO;
            lastWasCtrl = NO;
            continue;
        }

        if (IsIdentStart(c)) {
            NSUInteger ws = i;
            i++;
            while (i < len) {
                if (IsIdentPart(buf[i])) {
                    i++;
                } else if (buf[i] == '\\' && i + 1 < len && buf[i + 1] == 'u') {
                    i += 2;
                    if (i < len && buf[i] == '{') {
                        while (i < len && buf[i] != '}') i++;
                        if (i < len) i++;
                    }
                } else {
                    break;
                }
            }
            NSUInteger wl = i - ws;

            // Detect ES2022 ClassStaticBlock: static { ... }
            if (rewriteStaticBlocks && !afterDot && wl == 6 && WordEquals(buf, ws, 6, "static")) {
                NSUInteger k = i;
                while (k < len) {
                    if (IsSpaceChar(buf[k])) { k++; continue; }
                    if (buf[k] == '/' && k + 1 < len && buf[k + 1] == '/') {
                        k += 2;
                        while (k < len && buf[k] != '\n' && buf[k] != '\r') k++;
                        continue;
                    }
                    if (buf[k] == '/' && k + 1 < len && buf[k + 1] == '*') {
                        k += 2;
                        while (k + 1 < len && !(buf[k] == '*' && buf[k + 1] == '/')) k++;
                        k = (k + 1 < len) ? k + 2 : len;
                        continue;
                    }
                    break;
                }
                if (k < len && buf[k] == '{' && staticTop < 256) {
                    if (!out) out = [NSMutableString stringWithCapacity:len + 4096];
                    if (ws > lastFlushed) {
                        [out appendString:[code substringWithRange:NSMakeRange(lastFlushed, ws - lastFlushed)]];
                    }
                    [out appendFormat:@"static #_s%lu=(()=>{", (unsigned long)staticId++];
                    staticBraceStack[staticTop++] = braceDepth;
                    braceDepth++;
                    i = k + 1;
                    lastFlushed = i;
                    rewrittenStatic++;
                    canStartRegex = YES;
                    afterDot = NO;
                    lastWasCtrl = NO;
                    continue;
                }
            }

            if (afterDot) {
                canStartRegex = NO;
                lastWasCtrl = NO;
                afterDot = NO;
            } else {
                canStartRegex = IsRegexPrefixKeyword(buf, ws, wl);
                lastWasCtrl = IsCtrlKeyword(buf, ws, wl);
            }
            continue;
        }

        if (c >= '0' && c <= '9') {
            i++;
            while (i < len) {
                unichar nc = buf[i];
                if ((nc >= '0' && nc <= '9') || (nc >= 'a' && nc <= 'z') || (nc >= 'A' && nc <= 'Z') || nc == '_' || nc == '.') {
                    if ((nc == 'e' || nc == 'E') && i + 1 < len && (buf[i + 1] == '+' || buf[i + 1] == '-')) i++;
                    i++;
                } else {
                    break;
                }
            }
            canStartRegex = NO;
            afterDot = NO;
            lastWasCtrl = NO;
            continue;
        }

        if (c == '.') {
            if (i + 2 < len && buf[i + 1] == '.' && buf[i + 2] == '.') {
                canStartRegex = YES; afterDot = NO; lastWasCtrl = NO; i += 3; continue;
            }
            if (i + 1 < len && buf[i + 1] >= '0' && buf[i + 1] <= '9') {
                i++;
                while (i < len && ((buf[i] >= '0' && buf[i] <= '9') || buf[i] == '_')) i++;
                canStartRegex = NO; afterDot = NO; lastWasCtrl = NO; continue;
            }
            canStartRegex = NO; afterDot = YES; lastWasCtrl = NO; i++; continue;
        }

        if (c == '(') {
            if (parenTop < 1024) parenIsCtrl[parenTop++] = lastWasCtrl;
            canStartRegex = YES; afterDot = NO; lastWasCtrl = NO; i++; continue;
        }
        if (c == ')') {
            BOOL wasCtrl = (parenTop > 0) ? parenIsCtrl[--parenTop] : NO;
            canStartRegex = wasCtrl; afterDot = NO; lastWasCtrl = NO; i++; continue;
        }
        if (c == '[') {
            canStartRegex = YES; afterDot = NO; lastWasCtrl = NO; i++; continue;
        }
        if (c == ']') {
            canStartRegex = NO; afterDot = NO; lastWasCtrl = NO; i++; continue;
        }
        if (c == '{') {
            braceDepth++;
            canStartRegex = YES; afterDot = NO; lastWasCtrl = NO; i++; continue;
        }
        if (c == '}') {
            if (braceDepth > 0) braceDepth--;
            if (tplTop > 0 && braceDepth == tplBraceStack[tplTop - 1]) {
                tplTop--;
                inTemplate = YES;
                i++;
                continue;
            }
            if (staticTop > 0 && braceDepth == staticBraceStack[staticTop - 1]) {
                staticTop--;
                if (!out) out = [NSMutableString stringWithCapacity:len + 4096];
                if (i > lastFlushed) {
                    [out appendString:[code substringWithRange:NSMakeRange(lastFlushed, i - lastFlushed)]];
                }
                [out appendString:@"})();"];
                i++;
                lastFlushed = i;
                canStartRegex = YES;
                afterDot = NO;
                lastWasCtrl = NO;
                continue;
            }
            canStartRegex = YES; afterDot = NO; lastWasCtrl = NO; i++; continue;
        }

        if ((c == '+' || c == '-') && i + 1 < len && buf[i + 1] == c) {
            afterDot = NO; lastWasCtrl = NO; i += 2; continue;
        }

        canStartRegex = YES;
        afterDot = NO;
        lastWasCtrl = NO;
        i++;
    }

    free(buf);
    if ((rewrittenStatic == 0 && rewrittenRegex == 0) || !out) return code;
    if (lastFlushed < len) {
        [out appendString:[code substringWithRange:NSMakeRange(lastFlushed, len - lastFlushed)]];
    }
    if (outStaticCount) *outStaticCount = rewrittenStatic;
    if (outRegexCount) *outRegexCount = rewrittenRegex;
    return out;
}

static WKContentWorld *BridgeContentWorld(void) API_AVAILABLE(ios(14.0)) {
    static WKContentWorld *world = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        InitRuntimeTokens();
        world = [WKContentWorld worldWithName:gWorldName];
    });
    return world;
}

static void DispatchBridgeEvent(WKWebView *wv, NSString *evtName, NSInteger scriptId, void (^completion)(void)) {
    if (!wv || !evtName) {
        if (completion) completion();
        return;
    }
    if (@available(iOS 14.0, *)) {
        NSString *idStr = [NSString stringWithFormat:@"%ld", (long)scriptId];
        NSString *js = [NSString stringWithFormat:
            @"(function(){try{var e=new InputEvent('%@',{data:'%@'});if(e.data==='%@'){document.dispatchEvent(e);return 1;}}catch(x){}try{var el=document.documentElement;if(el){el.setAttribute('%@','%@');document.dispatchEvent(new Event('%@'));el.removeAttribute('%@');}}catch(x){}return 0;})();",
            evtName, idStr, idStr, gAttrName, idStr, evtName, gAttrName];
        dispatch_async(dispatch_get_main_queue(), ^{
            [wv evaluateJavaScript:js inFrame:nil inContentWorld:BridgeContentWorld() completionHandler:^(id res, NSError *err) {
                if (completion) completion();
            }];
        });
    } else {
        if (completion) completion();
    }
}

@interface PPScriptProxyHandler : NSObject <WKScriptMessageHandler>
@end

@implementation PPScriptProxyHandler

- (void)userContentController:(WKUserContentController *)userContentController
      didReceiveScriptMessage:(WKScriptMessage *)message {
    if (![message.body isKindOfClass:[NSDictionary class]]) return;
    NSDictionary *dict = (NSDictionary *)message.body;
    NSNumber *idNum = dict[@"id"];
    NSString *urlStr = dict[@"url"];
    NSString *refStr = dict[@"ref"];
    if (![idNum isKindOfClass:[NSNumber class]] || ![urlStr isKindOfClass:[NSString class]]) return;

    NSInteger scriptId = idNum.integerValue;
    NSURL *url = [NSURL URLWithString:urlStr];
    WKWebView *wv = message.webView;
    if (!url || !wv) return;

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url
                                                       cachePolicy:NSURLRequestUseProtocolCachePolicy
                                                   timeoutInterval:15.0];
    [req setValue:kSafari165UA forHTTPHeaderField:@"User-Agent"];
    if ([refStr isKindOfClass:[NSString class]] && refStr.length > 0) {
        [req setValue:refStr forHTTPHeaderField:@"Referer"];
    }

    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:req
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            NSInteger status = [response isKindOfClass:[NSHTTPURLResponse class]] ? ((NSHTTPURLResponse *)response).statusCode : 0;
            if (error || !data || data.length == 0 || status >= 400) {
                if (scriptId > 0) DispatchBridgeEvent(wv, gDoneEvt, scriptId, nil);
                return;
            }

            NSString *code = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
            if (!code) code = [[NSString alloc] initWithData:data encoding:NSISOLatin1StringEncoding];
            if (!code) {
                if (scriptId > 0) DispatchBridgeEvent(wv, gDoneEvt, scriptId, nil);
                return;
            }

            NSUInteger reCount = 0;
            NSString *patched = TranspileJS(code, gSymName, NO, NULL, &reCount);
            if (reCount == 0) {
                if (scriptId > 0) DispatchBridgeEvent(wv, gDoneEvt, scriptId, nil);
                return;
            }

            NSString *execCode = [patched stringByAppendingString:@"\n;0;"];
            if (@available(iOS 14.0, *)) {
                void (^runInPage)(void) = ^{
                    [wv evaluateJavaScript:execCode
                                   inFrame:nil
                            inContentWorld:[WKContentWorld pageWorld]
                         completionHandler:^(id res, NSError *jsErr) {
                             if (scriptId > 0) DispatchBridgeEvent(wv, gDoneEvt, scriptId, nil);
                         }];
                };
                if (scriptId > 0) {
                    DispatchBridgeEvent(wv, gCurEvt, scriptId, runInPage);
                } else {
                    dispatch_async(dispatch_get_main_queue(), runInPage);
                }
            }
        }];
    [task resume];
}

@end

static PPScriptProxyHandler *SharedScriptProxyHandler(void) {
    static PPScriptProxyHandler *handler = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        handler = [[PPScriptProxyHandler alloc] init];
    });
    return handler;
}

static char kScriptsAddedKey;

static void AttachScriptsIfNeeded(WKUserContentController *ucc) {
    if (!ucc) return;
    if (objc_getAssociatedObject(ucc, &kScriptsAddedKey)) return;
    InitRuntimeTokens();
    if (@available(iOS 14.0, *)) {
        WKContentWorld *bridgeWorld = BridgeContentWorld();
        WKContentWorld *pageWorld = [WKContentWorld pageWorld];
        @try {
            [ucc addScriptMessageHandler:SharedScriptProxyHandler() contentWorld:bridgeWorld name:gHandlerName];
        } @catch (NSException *e) {}
        WKUserScript *polyScript = [[WKUserScript alloc] initWithSource:kHighVersionPolyfillsJS
                                                          injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                                       forMainFrameOnly:NO
                                                         inContentWorld:pageWorld];
        WKUserScript *bridgeScript = [[WKUserScript alloc] initWithSource:BuildBridgeJS()
                                                            injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                                         forMainFrameOnly:YES
                                                           inContentWorld:bridgeWorld];
        WKUserScript *fixScript = [[WKUserScript alloc] initWithSource:BuildPayPalStealthFixJS()
                                                         injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                                      forMainFrameOnly:YES
                                                        inContentWorld:pageWorld];
        WKUserScript *citiScript = [[WKUserScript alloc] initWithSource:BuildCitiStealthCompatJS()
                                                          injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                                       forMainFrameOnly:NO
                                                         inContentWorld:pageWorld];
        [ucc addUserScript:polyScript];
        [ucc addUserScript:bridgeScript];
        [ucc addUserScript:fixScript];
        [ucc addUserScript:citiScript];
    }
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

// ---- Citi-Only Network-Layer JS Transpiler (PayPal & Non-Citi Traffic 100% Untouched) ----

static char kCitiBufKey;
static const NSUInteger kMaxCitiJSBytes = 12 * 1024 * 1024;

static BOOL IsCitiHost(NSString *host) {
    if (!host || host.length == 0) return NO;
    NSString *h = host.lowercaseString;
    return [h isEqualToString:@"citi.com"] || [h hasSuffix:@".citi.com"] ||
           [h isEqualToString:@"citicards.com"] || [h hasSuffix:@".citicards.com"] ||
           [h isEqualToString:@"citibankonline.com"] || [h hasSuffix:@".citibankonline.com"] ||
           [h isEqualToString:@"citigroup.com"] || [h hasSuffix:@".citigroup.com"] ||
           [h isEqualToString:@"citi.io"] || [h hasSuffix:@".citi.io"];
}

static BOOL ShouldBufferCitiJS(NSURLSessionDataTask *dataTask, NSURLResponse *response) {
    if (!dataTask || ![response isKindOfClass:[NSHTTPURLResponse class]]) return NO;
    NSHTTPURLResponse *http = (NSHTTPURLResponse *)response;
    if (http.statusCode != 200) return NO;

    NSURLRequest *req = dataTask.currentRequest ?: dataTask.originalRequest;
    NSString *method = req.HTTPMethod.uppercaseString;
    if (method.length > 0 && ![method isEqualToString:@"GET"]) return NO;

    NSURL *url = http.URL ?: req.URL;
    if (!url || ![url.scheme.lowercaseString isEqualToString:@"https"]) return NO;
    if (!IsCitiHost(url.host)) return NO;

    if (http.expectedContentLength > (long long)kMaxCitiJSBytes) return NO;

    NSString *mime = http.MIMEType.lowercaseString ?: @"";
    NSString *ext = url.pathExtension.lowercaseString ?: @"";
    return ([mime containsString:@"javascript"] ||
            [mime containsString:@"ecmascript"] ||
            [ext isEqualToString:@"js"] ||
            [ext isEqualToString:@"mjs"]);
}

static NSData *TranspileCitiJSData(NSData *rawData) {
    if (!rawData || rawData.length < 8) return rawData;
    @autoreleasepool {
        NSString *code = [[NSString alloc] initWithData:rawData encoding:NSUTF8StringEncoding];
        if (!code) return rawData;

        NSUInteger stCount = 0;
        NSUInteger reCount = 0;
        NSString *patched = TranspileJS(code, kCitiReSym, YES, &stCount, &reCount);
        if (stCount == 0 && reCount == 0) return rawData;

        NSData *outData = [patched dataUsingEncoding:NSUTF8StringEncoding];
        return outData ?: rawData;
    }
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

%group CitiNetHooks

%hook WKNetworkSessionDelegate

- (void)URLSession:(NSURLSession *)session
          dataTask:(NSURLSessionDataTask *)dataTask
didReceiveResponse:(NSURLResponse *)response
 completionHandler:(void (^)(NSURLSessionResponseDisposition))completionHandler {
    if (ShouldBufferCitiJS(dataTask, response)) {
        @synchronized(dataTask) {
            objc_setAssociatedObject(dataTask, &kCitiBufKey, [NSMutableData data], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
    %orig;
}

- (void)URLSession:(NSURLSession *)session
          dataTask:(NSURLSessionDataTask *)dataTask
    didReceiveData:(NSData *)data {
    NSMutableData *buf = nil;
    NSData *flushOverflow = nil;
    @synchronized(dataTask) {
        buf = objc_getAssociatedObject(dataTask, &kCitiBufKey);
        if (buf) {
            if (data.length > 0) [buf appendData:data];
            if (buf.length > kMaxCitiJSBytes) {
                flushOverflow = [buf copy];
                objc_setAssociatedObject(dataTask, &kCitiBufKey, nil, OBJC_ASSOCIATION_ASSIGN);
            }
        }
    }
    if (!buf) {
        %orig;
        return;
    }
    if (flushOverflow) {
        %orig(session, dataTask, flushOverflow);
    }
}

- (void)URLSession:(NSURLSession *)session
              task:(NSURLSessionTask *)task
didCompleteWithError:(NSError *)error {
    NSMutableData *buf = nil;
    @synchronized(task) {
        buf = objc_getAssociatedObject(task, &kCitiBufKey);
        if (buf) {
            objc_setAssociatedObject(task, &kCitiBufKey, nil, OBJC_ASSOCIATION_ASSIGN);
        }
    }
    if (buf && !error && buf.length > 0 && [task isKindOfClass:[NSURLSessionDataTask class]]) {
        NSData *outData = TranspileCitiJSData(buf);
        if (outData && outData.length > 0) {
            [self URLSession:session dataTask:(NSURLSessionDataTask *)task didReceiveData:outData];
        }
    }
    %orig;
}

%end

%end

%ctor {
    NSString *bundleID = [NSBundle mainBundle].bundleIdentifier;
    NSString *procName = [NSProcessInfo processInfo].processName;
    if ([bundleID isEqualToString:@"com.apple.WebKit.Networking"] ||
        [procName containsString:@"WebKit.Networking"]) {
        %init(NetworkingHooks);
        if (objc_getClass("WKNetworkSessionDelegate")) {
            %init(CitiNetHooks);
        }
    } else {
        %init(UIHooks);
    }
}
