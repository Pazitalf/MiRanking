'use strict';
const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const vm=require('node:vm');
const html=fs.readFileSync(path.join(__dirname,'..','index.html'),'utf8');

function extractFunction(name){
  let start=html.indexOf('async function '+name+'(');
  if(start<0)start=html.indexOf('function '+name+'(');
  assert.notEqual(start,-1,'production function '+name+' exists');
  const open=html.indexOf('{',start);
  let depth=0,state='code',quote='',escaped=false;
  for(let i=open;i<html.length;i++){
    const c=html[i],next=html[i+1];
    if(state==='line'){if(c==='\n')state='code';continue}
    if(state==='block'){if(c==='*'&&next==='/'){state='code';i++}continue}
    if(state==='string'){if(escaped){escaped=false;continue}if(c==='\\'){escaped=true;continue}if(c===quote)state='code';continue}
    if(c==='/'&&next==='/'){state='line';i++;continue}
    if(c==='/'&&next==='*'){state='block';i++;continue}
    if(c==="'"||c==='"'){state='string';quote=c;continue}
    if(c==='{')depth++;
    if(c==='}'&&--depth===0)return html.slice(start,i+1);
  }
  throw new Error('Could not extract '+name);
}
function sliceFunction(startMarker,endMarker){
  const start=html.indexOf(startMarker),end=html.indexOf(endMarker,start+startMarker.length);
  assert.ok(start>=0&&end>start,'production section exists: '+startMarker);
  return html.slice(start,end).trim();
}
const fn={
  ensure:extractFunction('socialEnsureGlobalSupabaseClient'),
  rows:extractFunction('socialGlobalReadRows'),
  canShow:extractFunction('socialCanDisplayGlobalReviews'),
  badge:extractFunction('socialGlobalBadgeHtml'),
  animeCurrent:extractFunction('socialIsCurrentGlobalAnimeRequest'),
  updateReaction:extractFunction('socialUpdateGlobalReactionButton'),
  toggleLike:extractFunction('socialToggleLike'),
  toggleDislike:extractFunction('socialToggleDislike'),
  blocks:extractFunction('socialLoadBlocks'),
  painter:sliceFunction('function socialPaintGlobalAnime(','\n  async function socialRenderAnimeRankingGlobal(q='),
  anime:sliceFunction('async function socialRenderAnimeRankingGlobal(q=','\n  async function socialRefresh(){'),
  listEvents:extractFunction('mr120InitUIEvents'),
  listRows:extractFunction('mr120GlobalListsFromResponse'),
  listError:extractFunction('mr120ShowGlobalListError'),
  lists:extractFunction('mr120LoadGlobalLists')
};
function deferred(){let resolve,reject;const promise=new Promise((a,b)=>{resolve=a;reject=b});return{promise,resolve,reject}}
function query(response){const q={select(){return q},in(){return q},limit(){return Promise.resolve(response)},then(a,b){return Promise.resolve(response).then(a,b)}};return q}
function makeClient(options={}){
  const calls={rpc:[],from:[]};
  const client={
    rpc(name,args){calls.rpc.push({name,args});return options.rpc?options.rpc(name,args,calls.rpc.length):Promise.resolve({data:[],error:null})},
    from(table){calls.from.push(table);const r=typeof options.from==='function'?options.from(table):((options.from||{})[table]||{data:[],error:null});return query(typeof r==='function'?r():r)}
  };
  return{client,calls};
}
function makeRuntime(options={}){
  const anime={innerHTML:'',querySelectorAll(){return[]}};
  const lists={innerHTML:''};
  const logs={error:[],warn:[]};
  const documentListeners={};
  const contextLikeBtn={disabled:false,textContent:'👍 0',classList:{toggle(){},remove(){}}};
  const contextDislikeBtn={disabled:false,textContent:'👎 0',classList:{toggle(){},remove(){}}};
  const context=vm.createContext({
    document:{addEventListener(type,handler){documentListeners[type]=handler},getElementById(){return null},querySelector(selector){return String(selector).includes('data-global-like=')?contextLikeBtn:String(selector).includes('data-global-dislike=')?contextDislikeBtn:null}},
    sb:options.sb||null,session:options.session||null,socialCache:options.cache||{blocked:[]},
    socialGlobalReviewsCache:new Map(),socialGlobalExpanded:{},
    SOCIAL_TABLES:{reviews:'reviews',likes:'likes',dislikes:'dislikes',profiles:'profiles'},
    window:options.window||{},CSS:{escape:String},
    console:{error(...a){logs.error.push(a)},warn(...a){logs.warn.push(a)}},
    $:id=>id==='socialAnimeRank'?anime:id==='socialAnimeMinVotes'?{value:'1'}:null,
    mr120$:id=>id==='socialGlobalListsList'?lists:id==='socialGlobalListsSort'?{value:'likes',addEventListener(){}}:id==='socialGlobalListsRefresh'||id==='navMore'?{addEventListener(){}}:null,
    mr120Esc:x=>String(x==null?'':x),
    socialEsc:x=>String(x==null?'':x).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;').replace(/'/g,'&#39;'),
    socialAvatar:()=>'',socialCoverUrl:()=>'',socialResolveCovers(){},socialDecorateTitles(){},
    socialValidSagaId:()=>true,socialSagaName:id=>id==='frieren'?'Sousou no Frieren':id==='naruto'?'Naruto':String(id),
    socialUserId:()=>String(context.session?.user?.id||''),
    ensureSupabaseClient:()=>{const c=options.ensureClient?options.ensureClient(context):context.sb;if(!c)throw new Error('client missing');context.sb=c;return c}
  });
  let code='let socialBlocksRequestId=0;let socialGlobalAnimeRequestId=0;let mr120GlobalListRows=[],mr120GlobalListRequestId=0;';
  code+='\n'+[fn.ensure,fn.rows,fn.canShow,fn.animeCurrent,fn.updateReaction,fn.toggleLike,fn.toggleDislike,fn.badge,fn.blocks,fn.painter,fn.anime,fn.listEvents,fn.listRows,fn.listError,fn.lists].join('\n');
  code+='\nthis.api={socialLoadBlocks,socialGlobalReadRows,socialCanDisplayGlobalReviews,socialGlobalBadgeHtml,socialUpdateGlobalReactionButton,socialToggleLike,socialToggleDislike,socialPaintGlobalAnime,socialRenderAnimeRankingGlobal,mr120InitUIEvents,mr120GlobalListsFromResponse,mr120LoadGlobalLists};';
  vm.runInContext(code,context,{filename:'production-global-functions.js'});
  return{context,anime,lists,logs,documentListeners,likeBtn:contextLikeBtn,dislikeBtn:contextDislikeBtn};
}
function rank(){return{data:[{saga_id:'frieren',score:98,votes:2}],error:null}}
function review(user,id){return{id,user_id:user,saga_id:'frieren',score:95,text:'Opinion pública de prueba',created_at:'2026-01-01T00:00:00Z'}}

test('bloqueos: error conserva cache y oculta opiniones; respuesta antigua no pisa la nueva',async()=>{
  const fail=makeRuntime({session:{user:{id:'u'}},cache:{blocked:['known']},sb:{rpc:async()=>({error:new Error('rpc')})}});
  const failed=await fail.context.api.socialLoadBlocks();
  assert.equal(failed.ok,false);
  assert.deepEqual(Array.from(fail.context.socialCache.blocked),['known']);
  assert.equal(fail.context.api.socialCanDisplayGlobalReviews(true,failed),false);
  const noClientOld=deferred();
  const noClient=makeRuntime({session:{user:{id:'u'}},cache:{blocked:['prior']},sb:{rpc:()=>noClientOld.promise}});
  const pending=noClient.context.api.socialLoadBlocks();
  noClient.context.sb=null;
  const absent=await noClient.context.api.socialLoadBlocks();
  assert.equal(absent.ok,false);
  noClientOld.resolve({data:[{blocked_id:'stale'}],error:null});
  assert.equal((await pending).stale,true);
  assert.deepEqual(Array.from(noClient.context.socialCache.blocked),['prior']);
  const old=deferred(),fresh=deferred();let n=0;
  const race=makeRuntime({session:{user:{id:'u'}},cache:{blocked:['prior']},sb:{rpc:()=>++n===1?old.promise:fresh.promise}});
  const pOld=race.context.api.socialLoadBlocks(),pFresh=race.context.api.socialLoadBlocks();
  fresh.resolve({data:[{blocked_id:'fresh'}],error:null});await pFresh;
  old.resolve({data:[{blocked_id:'stale'}],error:null});assert.equal((await pOld).stale,true);
  assert.deepEqual(Array.from(race.context.socialCache.blocked),['fresh']);
});

test('listas: [] es vacío; respuestas malformadas y RPC fallida son errores',async()=>{
  const empty=makeRuntime({sb:makeClient({rpc:async()=>({data:[],error:null})}).client});
  await empty.context.api.mr120LoadGlobalLists();
  assert.match(empty.lists.innerHTML,/Todavía no hay listas públicas/);
  const malformed=makeRuntime({sb:makeClient({rpc:async()=>({data:null,error:null})}).client});
  await malformed.context.api.mr120LoadGlobalLists();
  assert.match(malformed.lists.innerHTML,/Reintentar/);
  assert.doesNotMatch(malformed.lists.innerHTML,/Todavía no hay listas públicas/);
  assert.throws(()=>malformed.context.api.mr120GlobalListsFromResponse({data:{},error:null}),/Respuesta no válida/);
  assert.throws(()=>malformed.context.api.mr120GlobalListsFromResponse({data:[],error:new Error('RPC')}));
});

test('reintento inicializa sb y solicitudes concurrentes preservan la última carga de listas',async()=>{
  const client=makeClient({rpc:async()=>({data:[],error:null})});
  let ensureCalls=0;
  const retry=makeRuntime({sb:null,ensureClient:()=>{ensureCalls++;return client.client}});
  await retry.context.api.mr120LoadGlobalLists();
  assert.equal(ensureCalls,1);
  const old=deferred(),fresh=deferred();let n=0;
  const racingClient=makeClient({rpc:()=>++n===1?old.promise:fresh.promise});
  const racing=makeRuntime({sb:racingClient.client});
  const pOld=racing.context.api.mr120LoadGlobalLists(),pFresh=racing.context.api.mr120LoadGlobalLists();
  fresh.resolve({data:[{id:'new',title:'Lista nueva',user_id:'owner',items:[],likes_count:0}],error:null});await pFresh;
  old.resolve({data:[{id:'old',title:'Lista vieja',user_id:'owner',items:[],likes_count:0}],error:null});await pOld;
  assert.match(racing.lists.innerHTML,/Lista nueva/);
  assert.doesNotMatch(racing.lists.innerHTML,/Lista vieja/);
});

test('el botón Reintentar de listas recupera sb y registra un único delegado',async()=>{
  const client=makeClient({rpc:async()=>({data:[],error:null})});let attempts=0;
  const runtime=makeRuntime({ensureClient:()=>{attempts++;return client.client}});
  runtime.context.api.mr120InitUIEvents();
  const retry={dataset:{},closest(selector){return selector==='[data-mr120-global-retry]'?this:null}};
  await runtime.documentListeners.click({target:retry,preventDefault(){}});
  assert.equal(attempts,1);
  assert.match(runtime.lists.innerHTML,/Todavía no hay listas públicas/);
  assert.equal((html.match(/mr120InitUIEvents\(\);/g)||[]).length,1);
});

test('listas públicas conservan permisos visuales anónimos, de propietario y otros autenticados',async()=>{
  const row={id:'list',title:'Pública',user_id:'owner',items:[],likes_count:0};
  for(const item of [{session:null,disabled:true},{session:{user:{id:'owner'}},disabled:true},{session:{user:{id:'other'}},disabled:false}]){
    const runtime=makeRuntime({session:item.session,sb:makeClient({rpc:async()=>({data:[row],error:null})}).client});
    await runtime.context.api.mr120LoadGlobalLists();
    const button=runtime.lists.innerHTML.match(/<button[^>]*data-mr120-global-like="list"[^>]*>/);
    assert.ok(button);
    assert.equal(button[0].includes(' disabled'),item.disabled);
  }
});

test('búsquedas rápidas: la respuesta anterior no reemplaza la nueva',async()=>{
  const old=deferred(),fresh=deferred();let n=0;
  const client=makeClient({rpc:name=>name==='miranking_global_anime_ranking'?(++n===1?old.promise:fresh.promise):Promise.resolve({data:[],error:null})});
  const runtime=makeRuntime({sb:client.client});
  const pOld=runtime.context.api.socialRenderAnimeRankingGlobal('naruto');
  const pFresh=runtime.context.api.socialRenderAnimeRankingGlobal('frieren');
  fresh.resolve({data:[{saga_id:'naruto',score:95,votes:2},{saga_id:'frieren',score:98,votes:2}],error:null});await pFresh;
  assert.match(runtime.anime.innerHTML,/data-global-card="frieren"/);
  old.resolve({data:[{saga_id:'naruto',score:99,votes:3}],error:null});await pOld;
  assert.match(runtime.anime.innerHTML,/data-global-card="frieren"/);
  assert.doesNotMatch(runtime.anime.innerHTML,/data-global-card="naruto"/);
});

test('opiniones autenticadas: falla de bloqueos es fail-closed; bloqueos confirmados sí filtran',async()=>{
  const failClient=makeClient({
    rpc:name=>name==='miranking_get_my_blocks'?{data:null,error:new Error('offline')}:rank(),
    from:{reviews:{data:[review('blocked','private-to-viewer')],error:null}}
  });
  const failed=makeRuntime({sb:failClient.client,session:{user:{id:'viewer'}},cache:{blocked:['old-known']}});
  await failed.context.api.socialRenderAnimeRankingGlobal('');
  assert.match(failed.anime.innerHTML,/opiniones se ocultan temporalmente/);
  assert.doesNotMatch(failed.anime.innerHTML,/private-to-viewer/);
  assert.equal(failClient.calls.from.length,0);
  assert.deepEqual(Array.from(failed.context.socialCache.blocked),['old-known']);

  const rows=[review('blocked','blocked-review'),review('visible','visible-review')];
  const okClient=makeClient({
    rpc:name=>name==='miranking_get_my_blocks'?{data:[{blocked_id:'blocked'}],error:null}:rank(),
    from:{reviews:{data:rows,error:null},likes:{data:[],error:null},dislikes:{data:[],error:null},profiles:{data:[],error:null}}
  });
  const ok=makeRuntime({sb:okClient.client,session:{user:{id:'viewer'}}});
  await ok.context.api.socialRenderAnimeRankingGlobal('');
  assert.match(ok.anime.innerHTML,/visible-review/);
  assert.doesNotMatch(ok.anime.innerHTML,/blocked-review/);
});

test('usuarios anónimos consultan opiniones públicas sin solicitar bloqueos',async()=>{
  const client=makeClient({
    rpc:name=>name==='miranking_global_anime_ranking'?rank():{data:[],error:null},
    from:{reviews:{data:[review('public','public-review')],error:null},likes:{data:[],error:null},dislikes:{data:[],error:null},profiles:{data:[],error:null}}
  });
  const runtime=makeRuntime({sb:client.client});
  await runtime.context.api.socialRenderAnimeRankingGlobal('');
  assert.match(runtime.anime.innerHTML,/Opinion pública de prueba/);
  assert.equal(client.calls.rpc.some(x=>x.name==='miranking_get_my_blocks'),false);
});

test('opiniones vacías son distintas de fallo técnico',async()=>{
  const empty=makeRuntime({sb:makeClient({rpc:async()=>rank(),from:{reviews:{data:[],error:null}}}).client});
  await empty.context.api.socialRenderAnimeRankingGlobal('');
  assert.match(empty.anime.innerHTML,/Todavía no hay opiniones para este anime/);
  const failed=makeRuntime({sb:makeClient({rpc:async()=>rank(),from:{reviews:{data:null,error:new Error('reviews error')}}}).client});
  await failed.context.api.socialRenderAnimeRankingGlobal('');
  assert.match(failed.anime.innerHTML,/No se pudieron cargar las opiniones temporalmente/);
  assert.doesNotMatch(failed.anime.innerHTML,/Todavía no hay opiniones para este anime/);
  assert.ok(failed.logs.error.some(x=>x[0]==='MiRanking Global opiniones:'));
});

test('reacciones autenticadas escriben en tabla correcta y quitan reacción opuesta',async()=>{
  for(const type of ['like','dislike']){
    const actions=[];
    const sb={from(table){const b={select(){actions.push(['select',table]);return b},eq(){return b},maybeSingle:async()=>({data:null,error:null}),delete(){actions.push(['delete',table]);return b},insert:async(row)=>{actions.push(['insert',table,row]);return{error:null}},then(resolve,reject){return Promise.resolve({count:1,error:null}).then(resolve,reject)}};return b}};
    const runtime=makeRuntime({sb,session:{user:{id:'viewer'}}});
    if(type==='like')await runtime.context.api.socialToggleLike('review-1');else await runtime.context.api.socialToggleDislike('review-1');
    assert.ok(actions.some(x=>x[0]==='delete'&&x[1]===(type==='like'?'dislikes':'likes')));
    assert.ok(actions.some(x=>x[0]==='insert'&&x[1]===(type==='like'?'likes':'dislikes')&&x[2].user_id==='viewer'));
  }
});

test('usuario anónimo no muta reacciones',async()=>{
  let writes=0,loginPrompt=0;const runtime=makeRuntime({session:null,sb:{from(){writes++;return{}}}});
  runtime.context.document.getElementById=()=>({click(){loginPrompt++}});
  await runtime.context.api.socialToggleLike('review-1');
  await runtime.context.api.socialToggleDislike('review-1');
  assert.equal(writes,0);assert.equal(loginPrompt,2);
});

test('fallos de likes y dislikes muestran conteo desconocido sin borrar opiniones',async()=>{
  for(const bad of ['likes','dislikes']){
    const from={reviews:{data:[review('public','review-1')],error:null},likes:{data:[],error:null},dislikes:{data:[],error:null},profiles:{data:[],error:null}};
    from[bad]={data:null,error:new Error(bad+' error')};
    const runtime=makeRuntime({sb:makeClient({rpc:async()=>rank(),from}).client,session:{user:{id:'viewer'}}});
    await runtime.context.api.socialRenderAnimeRankingGlobal('');
    assert.match(runtime.anime.innerHTML,/Opinion pública de prueba/);
    assert.match(runtime.anime.innerHTML,/—/);
    assert.ok(runtime.logs.error.some(x=>String(x[0]).includes('Global '+bad)));
  }
});

test('fallos de insignias de carga o render no borran el ranking ni opiniones',async()=>{
  const from={reviews:{data:[review('public','review-1')],error:null},likes:{data:[],error:null},dislikes:{data:[],error:null},profiles:{data:[{id:'public',username:'p'}],error:null}};
  for(const badges of [{html:()=>'',load:async()=>{throw new Error('badge load')}},{html:()=>{throw new Error('badge html')},load:async()=>{}}]){
    const runtime=makeRuntime({sb:makeClient({rpc:async()=>rank(),from}).client,window:{miRankingBadges:badges}});
    await runtime.context.api.socialRenderAnimeRankingGlobal('');
    assert.match(runtime.anime.innerHTML,/Opinion pública de prueba/);
    assert.doesNotMatch(runtime.anime.innerHTML,/Reintentar/);
    assert.ok(runtime.logs.warn.some(x=>String(x[0]).includes('insignias')));
  }
});

test('scripts inline conservan sintaxis y listeners delegados únicos',()=>{
  const tags=[...html.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)];
  const executable=tags.filter(m=>!/\bsrc\s*=/.test(m[1])&&!/application\/(?:ld\+json|json)/i.test(m[1])&&m[2].trim());
  assert.ok(executable.length>0);
  executable.forEach((m,i)=>assert.doesNotThrow(()=>new vm.Script(m[2]),'script '+(i+1)+' parses'));
  assert.equal((html.match(/mr120InitUIEvents\(\);/g)||[]).length,1);
});
