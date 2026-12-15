#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <objc/runtime.h>
#import <stdlib.h>

@interface __NSURLSessionLocal : NSURLSession
@end

static NSString * const kSafari165UA =
    @"Mozilla/5.0 (iPhone; CPU iPhone OS 16_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.5 Mobile/15E148 Safari/604.1";

static NSString * const kHighVersionPolyfillsJS =
    @"(function(){"
    @"if(window.__s165Poly)return;window.__s165Poly=1;"
    @"function def(obj,key,val){try{if(obj&&!(key in obj)){Object.defineProperty(obj,key,{configurable:true,writable:true,value:val});}}catch(e){}}"
    // 0. RegExp Lookbehind runtime engine (__s165Re) + RegExp constructor fallback
    @"try{"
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
    @"window.__s165Re=function(pattern,flags){"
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
    @"};"
    @"var PatchedRegExp=function RegExp(pattern,flags){"
    @"  try{if(new.target)return new OrigRegExp(pattern,flags);return OrigRegExp(pattern,flags);}"
    @"  catch(e){if(e&&e.name==='SyntaxError'&&typeof pattern==='string')return window.__s165Re(pattern,flags);throw e;}"
    @"};"
    @"PatchedRegExp.prototype=OrigRegExp.prototype;"
    @"Object.setPrototypeOf(PatchedRegExp,OrigRegExp);"
    @"window.RegExp=PatchedRegExp;"
    @"}catch(e){}"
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

static NSString * const kPayPalRuntimeFixAndDebugJS =
    @"(function(){"
    @"if(window.__ppFix||!/paypal\\.com$/i.test(location.hostname))return;"
    @"window.__ppFix=1;"
    @"var logs=window.__ppLogs=[],btn=null;"
    @"function upd(){try{if(btn)btn.textContent='ERR('+logs.length+')';}catch(e){}}"
    @"function add(t,m){try{var s=t+': '+String(m).slice(0,320);if(logs.length<60&&logs.indexOf(s)===-1)logs.push(s);upd();}catch(e){}}"
    @"window.__ppAddLog=add;"
    // Preserve document.currentScript for proxied scripts
    @"try{"
    @"  var csDesc=Object.getOwnPropertyDescriptor(Document.prototype,'currentScript');"
    @"  if(csDesc&&csDesc.get){"
    @"    Object.defineProperty(Document.prototype,'currentScript',{configurable:true,"
    @"      get:function(){return window.__s165CurrentScript||csDesc.get.call(this);}});"
    @"  }"
    @"}catch(e){}"
    // Dynamic & static <script> proxy for paypalobjects.com / paypal.com JS (.js / .js.br / .js.gz)
    @"var sMap=window.__s165ScriptMap={},staticFixed={},nextId=1;"
    @"window.__s165FinishScript=function(id,ok){"
    @"  var s=sMap[id];if(!s)return;delete sMap[id];"
    @"  try{s.dispatchEvent(new Event(ok?'load':'error'));}catch(e){}"
    @"};"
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
    @"function proxyUrlFor(node){"
    @"  if(!node||node.nodeType!==1||node.tagName!=='SCRIPT'||node.__s165Proxied)return null;"
    @"  var t=(node.type||'').trim();"
    @"  if(t&&!/^(text|application)\\/(javascript|ecmascript)$/i.test(t))return null;"
    @"  var src=node.getAttribute('src')||node.src||'';"
    @"  return matchPayPalJS(src);"
    @"}"
    @"function handleProxy(node,url){"
    @"  if(!window.webkit||!window.webkit.messageHandlers||!window.webkit.messageHandlers.__ppScriptProxy)return false;"
    @"  node.__s165Proxied=1;"
    @"  try{node.setAttribute('type','text/s165-proxied');}catch(e){}"
    @"  var id=nextId++;sMap[id]=node;"
    @"  window.webkit.messageHandlers.__ppScriptProxy.postMessage({id:id,url:url,ref:location.href});"
    @"  return true;"
    @"}"
    @"function handleStaticFallback(rawUrl){"
    @"  var url=matchPayPalJS(rawUrl);"
    @"  if(!url||staticFixed[url])return;"
    @"  if(!window.webkit||!window.webkit.messageHandlers||!window.webkit.messageHandlers.__ppScriptProxy)return;"
    @"  staticFixed[url]=1;"
    @"  window.webkit.messageHandlers.__ppScriptProxy.postMessage({id:0,url:url,ref:location.href});"
    @"}"
    @"try{"
    @"  var oAC=Node.prototype.appendChild,oIB=Node.prototype.insertBefore;"
    @"  Node.prototype.appendChild=function(node){"
    @"    var u=proxyUrlFor(node);"
    @"    if(u)handleProxy(node,u);"
    @"    return oAC.apply(this,arguments);"
    @"  };"
    @"  Node.prototype.insertBefore=function(node,ref){"
    @"    var u=proxyUrlFor(node);"
    @"    if(u)handleProxy(node,u);"
    @"    return oIB.apply(this,arguments);"
    @"  };"
    @"  var oAp=Element.prototype.append;"
    @"  if(oAp){Element.prototype.append=function(){"
    @"    for(var i=0;i<arguments.length;i++){"
    @"      var n=arguments[i],u=proxyUrlFor(n);"
    @"      if(u)handleProxy(n,u);"
    @"    }"
    @"    return oAp.apply(this,arguments);"
    @"  };}"
    @"}catch(e){}"
    // Debug capture button + auto static script fallback
    @"window.addEventListener('error',function(e){"
    @"  if(e&&e.message){"
    @"    add('ERR',e.message+' @'+(e.filename||'').split('/').pop()+':'+e.lineno);"
    @"    if(/invalid group specifier|Invalid regular expression/i.test(e.message)&&e.filename){handleStaticFallback(e.filename);}"
    @"  }"
    @"  else if(e&&e.target&&(e.target.src||e.target.href)){add('RES_FAIL',(e.target.tagName||'')+' '+(e.target.src||e.target.href));}"
    @"},true);"
    @"window.addEventListener('unhandledrejection',function(e){"
    @"  var r=e&&e.reason;add('REJ',(r&&r.message)?r.message:r);"
    @"});"
    @"var ce=console.error;console.error=function(){"
    @"  try{var a=[].slice.call(arguments).map(function(x){return(x&&x.message)?x.message:String(x);}).join(' ');add('CERR',a);}catch(e){}"
    @"  if(ce)return ce.apply(this,arguments);"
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

// ---- Native JS Lexer: Rewrites only RegExp literals containing (?<= or (?<! ----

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

static NSString *RewriteUnsupportedRegexes(NSString *code, NSUInteger *outCount) {
    if (outCount) *outCount = 0;
    if (!code || code.length < 6) return code;
    if ([code rangeOfString:@"(?<="].location == NSNotFound &&
        [code rangeOfString:@"(?<!"].location == NSNotFound) {
        return code;
    }

    NSUInteger len = code.length;
    unichar *buf = (unichar *)malloc(sizeof(unichar) * len);
    if (!buf) return code;
    [code getCharacters:buf range:NSMakeRange(0, len)];

    NSMutableString *out = nil;
    NSUInteger lastFlushed = 0;
    NSUInteger rewritten = 0;

    BOOL canStartRegex = YES;
    BOOL afterDot = NO;
    BOOL lastWasCtrl = NO;
    BOOL inTemplate = NO;
    int braceDepth = 0;
    int tplBraceStack[64];
    int tplTop = 0;
    BOOL parenIsCtrl[1024];
    int parenTop = 0;

    NSUInteger i = 0;
    while (i < len) {
        if (inTemplate) {
            unichar c = buf[i];
            if (c == '\\' && i + 1 < len) { i += 2; continue; }
            if (c == '$' && i + 1 < len && buf[i + 1] == '{') {
                if (tplTop < 64) tplBraceStack[tplTop++] = braceDepth;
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
                BOOL inClass = NO, valid = NO, hasLB = NO;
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
                            hasLB = YES;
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
                    if (hasLB) {
                        if (!out) out = [NSMutableString stringWithCapacity:len + 1024];
                        if (i > lastFlushed) {
                            [out appendString:[code substringWithRange:NSMakeRange(lastFlushed, i - lastFlushed)]];
                        }
                        if (out.length > 0 && IsIdentPart([out characterAtIndex:out.length - 1])) {
                            [out appendString:@" "];
                        }
                        [out appendString:@"__s165Re(\""];
                        AppendEscapedJSString(out, buf, bodyStart, bodyLen);
                        [out appendString:@"\",\""];
                        if (flagsLen > 0) {
                            [out appendString:[code substringWithRange:NSMakeRange(flagsStart, flagsLen)]];
                        }
                        [out appendString:@"\")"];
                        lastFlushed = f;
                        rewritten++;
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

        if (IsIdentStart(c)) {
            NSUInteger ws = i;
            i++;
            while (i < len && IsIdentPart(buf[i])) i++;
            NSUInteger wl = i - ws;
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
    if (rewritten == 0 || !out) return code;
    if (lastFlushed < len) {
        [out appendString:[code substringWithRange:NSMakeRange(lastFlushed, len - lastFlushed)]];
    }
    if (outCount) *outCount = rewritten;
    return out;
}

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
    NSString *fileName = url.lastPathComponent ?: urlStr;

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url
                                                       cachePolicy:NSURLRequestUseProtocolCachePolicy
                                                   timeoutInterval:20.0];
    [req setValue:kSafari165UA forHTTPHeaderField:@"User-Agent"];
    if ([refStr isKindOfClass:[NSString class]] && refStr.length > 0) {
        [req setValue:refStr forHTTPHeaderField:@"Referer"];
    }

    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:req
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            NSInteger status = [response isKindOfClass:[NSHTTPURLResponse class]] ? ((NSHTTPURLResponse *)response).statusCode : 0;
            if (error || !data || data.length == 0 || status >= 400) {
                if (scriptId > 0) {
                    dispatch_async(dispatch_get_main_queue(), ^{
                        [wv evaluateJavaScript:[NSString stringWithFormat:@"if(window.__s165FinishScript)window.__s165FinishScript(%ld,false);", (long)scriptId]
                             completionHandler:nil];
                    });
                }
                return;
            }

            NSString *code = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
            if (!code) code = [[NSString alloc] initWithData:data encoding:NSISOLatin1StringEncoding];
            if (!code) {
                if (scriptId > 0) {
                    dispatch_async(dispatch_get_main_queue(), ^{
                        [wv evaluateJavaScript:[NSString stringWithFormat:@"if(window.__s165FinishScript)window.__s165FinishScript(%ld,false);", (long)scriptId]
                             completionHandler:nil];
                    });
                }
                return;
            }

            NSUInteger reCount = 0;
            NSString *patched = RewriteUnsupportedRegexes(code, &reCount);

            dispatch_async(dispatch_get_main_queue(), ^{
                if (scriptId > 0) {
                    NSString *setCur = [NSString stringWithFormat:
                        @"window.__s165CurrentScript=(window.__s165ScriptMap&&window.__s165ScriptMap[%ld])||null;", (long)scriptId];
                    [wv evaluateJavaScript:setCur completionHandler:nil];
                }
                [wv evaluateJavaScript:patched completionHandler:^(id res, NSError *jsErr) {
                    if (jsErr) {
                        NSString *excMsg = jsErr.userInfo[@"WKJavaScriptExceptionMessage"] ?: jsErr.localizedDescription;
                        SendProbeLog(wv, @"PROXY_JS_ERR", [NSString stringWithFormat:@"%@ => %@", fileName, excMsg]);
                    } else if (reCount > 0) {
                        SendProbeLog(wv, @"FIXED_RE", [NSString stringWithFormat:@"%@ (%lu regexes)", fileName, (unsigned long)reCount]);
                    }
                    if (scriptId > 0) {
                        NSString *doneJS = [NSString stringWithFormat:
                            @"window.__s165CurrentScript=null;if(window.__s165FinishScript)window.__s165FinishScript(%ld,true);", (long)scriptId];
                        [wv evaluateJavaScript:doneJS completionHandler:nil];
                    }
                }];
            });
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
    @try {
        [ucc addScriptMessageHandler:SharedScriptProxyHandler() name:@"__ppScriptProxy"];
    } @catch (NSException *e) {}
    WKUserScript *polyScript = [[WKUserScript alloc] initWithSource:kHighVersionPolyfillsJS
                                                      injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                                   forMainFrameOnly:NO];
    WKUserScript *fixScript = [[WKUserScript alloc] initWithSource:kPayPalRuntimeFixAndDebugJS
                                                     injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                                  forMainFrameOnly:YES];
    [ucc addUserScript:polyScript];
    [ucc addUserScript:fixScript];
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
