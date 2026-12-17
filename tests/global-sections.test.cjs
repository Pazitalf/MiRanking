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
  animeRetry:extractFunction('socialRetryGlobalAnime'),
  podiumCurrent:extractFunction('socialIsCurrentGlobalPodiumRequest'),
  updateReaction:extractFunction('socialUpdateGlobalReactionButton'),
  reactionToggle:extractFunction('socialToggleGlobalReaction'),
  toggleLike:extractFunction('socialToggleLike'),
  toggleDislike:extractFunction('socialToggleDislike'),
  blocks:extractFunction('socialLoadBlocks'),
  podium:extractFunction('socialRenderGlobalPodium'),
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
  const lists={innerHTML:''},podium={innerHTML:''};
  const wrap={style:{display:'none'},dataset:{},scrollIntoView(){},addEventListener(type,handler){this.bound=(this.bound||0)+1;this.clickHandler=handler}};
  const logs={error:[],warn:[]},documentListeners={};
  const contextLikeBtn={disabled:false,textContent:'👍 0',classList:{toggle(){},remove(){}}};
  const contextDislikeBtn={disabled:false,textContent:'👎 0',classList:{toggle(){},remove(){}}};
  const loginButton={click(){options.loginPrompt=(options.loginPrompt||0)+1}};
  const context=vm.createContext({
    document:{
      addEventListener(type,handler){documentListeners[type]=handler},
      getElementById(id){return id==='mirUserCorner'?loginButton:null},
      querySelectorAll(selector){return String(selector).includes('data-global-like=')?[contextLikeBtn]:String(selector).includes('data-global-dislike=')?[contextDislikeBtn]:[]},
      querySelector(selector){return String(selector).includes('data-global-like=')?contextLikeBtn:String(selector).includes('data-global-dislike=')?contextDislikeBtn:null}
    },
    sb:options.sb||null,session:options.session||null,socialCache:options.cache||{blocked:[]},
    socialGlobalReviewsCache:new Map(),socialGlobalExpanded:{},
    SOCIAL_TABLES:{reviews:'reviews',likes:'likes',dislikes:'dislikes',profiles:'profiles'},
    window:options.window||{miRankingBadges:{htmlPublic:()=>''}},
    CSS:{escape:String},requestAnimationFrame(fn){fn()},
    console:{error(...a){logs.error.push(a)},warn(...a){logs.warn.push(a)}},
    $:id=>id==='socialAnimeRank'?anime:id==='socialAnimeMinVotes'?{value:'1'}:id==='socialGlobalPodium'?wrap:id==='socialPodiumWatched'?podium:id==='socialAnimeSearch'?{value:''}:null,
    mr120$:id=>id==='socialGlobalListsList'?lists:id==='socialGlobalListsSort'?{value:'likes',addEventListener(){}}:id==='socialGlobalListsRefresh'||id==='navMore'?{addEventListener(){}}:null,
    mr120Esc:x=>String(x==null?'':x),
    socialEsc:x=>String(x==null?'':x).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;').replace(/'/g,'&#39;'),
    socialAvatar:()=>'',socialCoverUrl:()=>'',socialResolveCovers(){},socialDecorateTitles(){},
    socialValidSagaId:()=>true,socialSagaName:id=>id==='frieren'?'Sousou no Frieren':id==='naruto'?'Naruto':String(id),
    socialUserId:()=>String(context.session?.user?.id||''),
    ensureSupabaseClient:()=>{const c=options.ensureClient?options.ensureClient(context):context.sb;if(!c)throw new Error('client missing');context.sb=c;return c}
  });
  let code='let socialBlocksRequestId=0;let socialGlobalAnimeRequestId=0;let socialGlobalPodiumRequestId=0;let mr120GlobalListRows=[],mr120GlobalListRequestId=0;';
  code+='\n'+[fn.ensure,fn.rows,fn.canShow,fn.animeCurrent,fn.animeRetry,fn.podiumCurrent,fn.updateReaction,fn.reactionToggle,fn.toggleLike,fn.toggleDislike,fn.badge,fn.blocks,fn.painter,fn.anime,fn.podium,fn.listEvents,fn.listRows,fn.listError,fn.lists].join('\n');
  code+='\nthis.api={socialLoadBlocks,socialGlobalReadRows,socialCanDisplayGlobalReviews,socialGlobalBadgeHtml,socialUpdateGlobalReactionButton,socialToggleGlobalReaction,socialToggleLike,socialToggleDislike,socialPaintGlobalAnime,socialRenderAnimeRankingGlobal,socialRetryGlobalAnime,socialRenderGlobalPodium,mr120InitUIEvents,mr120GlobalListsFromResponse,mr120LoadGlobalLists};';
  vm.runInContext(code,context,{filename:'production-global-functions.js'});
  return{context,anime,lists,podium,wrap,logs,documentListeners,likeBtn:contextLikeBtn,dislikeBtn:contextDislikeBtn,loginButton};
}
function rank(){return{data:[{saga_id:'frieren',score:98,votes:2}],error:null}}
function review(user,id,extra={}){return{review_id:id,author_id:user,saga_id:'frieren',score:95,review_text:'Opinion pública de prueba',published_at:'2026-01-01T00:00:00Z',username:'lector',display_name:'Lector público',avatar:'avatar.png',badge_rank:'bronze',badge_creator:false,badge_moderator:false,like_count:3,dislike_count:1,liked_by_me:false,disliked_by_me:false,likes_available:true,dislikes_available:true,...extra}}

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
  for(const item of [{session:null,disabled:true},{session:{user:{id:'owner'}},disabled:true},{session:{user:{id:'other'}},disabled:false}]){
    const row={id:'list',title:'Pública',owned_by_me:item.session?.user?.id==='owner',items:[],likes_count:0};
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

test('opiniones autenticadas: el RPC filtra bloqueos y el fallo oculta filas',async()=>{
  const failedClient=makeClient({rpc:name=>{
    if(name==='miranking_global_anime_ranking')return rank();
    if(name==='miranking_public_global_reviews')return{data:null,error:new Error('block lookup unavailable')};
    return{data:[],error:null};
  }});
  const failed=makeRuntime({sb:failedClient.client,session:{user:{id:'viewer'}},cache:{blocked:['old-known']}});
  await failed.context.api.socialRenderAnimeRankingGlobal('');
  assert.match(failed.anime.innerHTML,/No se pudieron cargar las opiniones temporalmente/);
  assert.equal(failedClient.calls.rpc.some(x=>x.name==='miranking_get_my_blocks'),false);
  assert.deepEqual(Array.from(failed.context.socialCache.blocked),['old-known']);
  const client=makeClient({rpc:name=>{
    if(name==='miranking_global_anime_ranking')return rank();
    if(name==='miranking_public_global_reviews')return{data:[review('visible-author','visible-review')],error:null};
    return{data:[],error:null};
  }});
  const runtime=makeRuntime({sb:client.client,session:{user:{id:'viewer'}}});
  await runtime.context.api.socialRenderAnimeRankingGlobal('');
  assert.match(runtime.anime.innerHTML,/Opinion pública de prueba/);
  assert.match(runtime.anime.innerHTML,/data-global-like="visible-review"/);
  assert.equal(client.calls.from.length,0);
  assert.equal(client.calls.rpc.some(x=>x.name==='miranking_get_my_blocks'),false);
  assert.deepEqual(client.calls.rpc.find(x=>x.name==='miranking_public_global_reviews').args.p_saga_ids,['frieren']);
});

test('cambio de sesión durante respuesta de opiniones nunca pinta datos privados viejos',async()=>{
  const pending=deferred();
  const client=makeClient({rpc:name=>name==='miranking_global_anime_ranking'?rank():pending.promise});
  const runtime=makeRuntime({sb:client.client,session:{user:{id:'signed-user'}}});
  const request=runtime.context.api.socialRenderAnimeRankingGlobal('');
  runtime.context.session=null;
  pending.resolve({data:[review('private-author-uuid','private-review-uuid')],error:null});
  await request;
  assert.doesNotMatch(runtime.anime.innerHTML,/private-author-uuid|private-review-uuid|Opinion pública de prueba/);
  assert.equal(client.calls.from.length,0);
});

test('anon renderiza proyección e insignia sin IDs aun ante una respuesta simulada con IDs',async()=>{
  const client=makeClient({rpc:name=>{
    if(name==='miranking_global_anime_ranking')return rank();
    if(name==='miranking_public_global_reviews')return{data:[review('private-author-uuid','private-review-uuid')],error:null};
    return{data:[],error:null};
  }});
  const runtime=makeRuntime({sb:client.client,window:{miRankingBadges:{htmlPublic:s=>'<span>insignia-'+s.badge_rank+'</span>'}}});
  await runtime.context.api.socialRenderAnimeRankingGlobal('');
  assert.match(runtime.anime.innerHTML,/Opinion pública de prueba/);
  assert.match(runtime.anime.innerHTML,/insignia-bronze/);
  assert.doesNotMatch(runtime.anime.innerHTML,/private-author-uuid|private-review-uuid|data-global-like|data-global-dislike|data-social-report-review|data-social-block-user/);
  assert.equal(client.calls.from.length,0);
  assert.equal(client.calls.rpc.some(x=>x.name==='miranking_get_my_blocks'),false);
  assert.deepEqual(Array.from(runtime.context.socialGlobalReviewsCache.get('frieren')).map(x=>[x.id,x.user_id]),[['','']]);
});

test('opiniones vacías son distintas de error técnico y respuesta malformada',async()=>{
  const empty=makeRuntime({sb:makeClient({rpc:name=>name==='miranking_global_anime_ranking'?rank():{data:[],error:null}}).client});
  await empty.context.api.socialRenderAnimeRankingGlobal('');
  assert.match(empty.anime.innerHTML,/Todavía no hay opiniones para este anime/);
  for(const response of [{data:null,error:null},{data:null,error:new Error('RPC timeout')}]) {
    const failed=makeRuntime({sb:makeClient({rpc:name=>name==='miranking_global_anime_ranking'?rank():response}).client});
    await failed.context.api.socialRenderAnimeRankingGlobal('');
    assert.match(failed.anime.innerHTML,/No se pudieron cargar las opiniones temporalmente/);
    assert.doesNotMatch(failed.anime.innerHTML,/Todavía no hay opiniones para este anime/);
    assert.ok(failed.logs.error.some(x=>x[0]==='MiRanking Global opiniones:'));
  }
});

test('opiniones con error técnico se recuperan mediante Reintentar',async()=>{
  let attempts=0;
  const client=makeClient({rpc:name=>{
    if(name==='miranking_global_anime_ranking')return{data:[...rank().data,{saga_id:'naruto',score:90,votes:1}],error:null};
    if(name==='miranking_public_global_reviews')return ++attempts===1?{data:null,error:new Error('temporary')}:{data:[review('author','review-1')],error:null};
    return{data:[],error:null};
  }});
  const runtime=makeRuntime({sb:client.client});
  await runtime.context.api.socialRenderAnimeRankingGlobal('frieren');
  assert.match(runtime.anime.innerHTML,/No se pudieron cargar las opiniones temporalmente/);
  assert.equal((runtime.anime.innerHTML.match(/data-social-global-retry/g)||[]).length,1);
  assert.match(html,/const retry=e\.target\.closest\('\[data-social-global-retry\]'\)[\s\S]*?socialRetryGlobalAnime\(\)/);
  await runtime.context.api.socialRetryGlobalAnime();
  assert.match(runtime.anime.innerHTML,/Opinion pública de prueba/);
  assert.equal(attempts,2);
  assert.equal(client.calls.rpc.filter(x=>x.name==='miranking_global_anime_ranking').length,2);
});

test('Reintentar opiniones inicializa Supabase si sb todavía no existe',async()=>{
  let ready=false,initializations=0;
  const client=makeClient({rpc:name=>name==='miranking_global_anime_ranking'?rank():{data:[review('author','review-1')],error:null}});
  const runtime=makeRuntime({ensureClient:()=>{initializations++;if(!ready)throw new Error('client not ready yet');return client.client}});
  await runtime.context.api.socialRenderAnimeRankingGlobal('');
  assert.match(runtime.anime.innerHTML,/No se pudo conectar con el ranking global/);
  assert.equal(client.calls.rpc.length,0);
  ready=true;
  await runtime.context.api.socialRetryGlobalAnime();
  assert.match(runtime.anime.innerHTML,/Opinion pública de prueba/);
  assert.equal(initializations,2);
  assert.deepEqual(client.calls.rpc.map(x=>x.name),['miranking_global_anime_ranking','miranking_public_global_reviews']);
});

test('fallos auxiliares de reacciones conservan opiniones y muestran conteos independientes',async()=>{
  const client=makeClient({rpc:name=>{
    if(name==='miranking_global_anime_ranking')return rank();
    if(name==='miranking_public_global_reviews')return{data:[review('author-1','review-1',{likes_available:false,dislikes_available:true,dislike_count:4})],error:null};
    return{data:[],error:null};
  }});
  const runtime=makeRuntime({sb:client.client,session:{user:{id:'viewer'}}});
  await runtime.context.api.socialRenderAnimeRankingGlobal('');
  assert.match(runtime.anime.innerHTML,/Opinion pública de prueba/);
  assert.match(runtime.anime.innerHTML,/👍 —/);assert.match(runtime.anime.innerHTML,/👎 4/);
  assert.equal(client.calls.from.length,0);
});

test('reacciones autenticadas pasan por RPC y actualizan conteos; anon no escribe',async()=>{
  for(const type of ['like','dislike']){
    const client=makeClient({rpc:(name)=>name==='miranking_toggle_global_review_reaction'?{data:[{liked_by_me:type==='like',disliked_by_me:type==='dislike',like_count:5,dislike_count:2,likes_available:true,dislikes_available:true}],error:null}:{data:[],error:null}});
    const runtime=makeRuntime({sb:client.client,session:{user:{id:'viewer'}}});
    assert.equal(await runtime.context.api.socialToggleGlobalReaction('review-1',type),true);
    assert.equal(client.calls.rpc[0].name,'miranking_toggle_global_review_reaction');
    assert.equal(client.calls.rpc[0].args.p_review_id,'review-1');assert.equal(client.calls.rpc[0].args.p_reaction,type);
    assert.equal(runtime.likeBtn.textContent,'👍 5');assert.equal(runtime.dislikeBtn.textContent,'👎 2');
    assert.equal(client.calls.from.length,0);
  }
  const anon=makeClient(),runtime=makeRuntime({sb:anon.client});
  await runtime.context.api.socialToggleLike('review-1');await runtime.context.api.socialToggleDislike('review-1');
  assert.equal(anon.calls.rpc.length,0);assert.equal(anon.calls.from.length,0);
});

test('fallo de insignia no elimina opiniones',async()=>{
  const client=makeClient({rpc:name=>name==='miranking_global_anime_ranking'?rank():name==='miranking_public_global_reviews'?{data:[review('','',{author_id:null,review_id:null})],error:null}:{data:[],error:null}});
  const runtime=makeRuntime({sb:client.client,window:{miRankingBadges:{htmlPublic(){throw new Error('badge failure')}}}});
  await runtime.context.api.socialRenderAnimeRankingGlobal('');
  assert.match(runtime.anime.innerHTML,/Opinion pública de prueba/);
  assert.ok(runtime.logs.warn.some(x=>String(x[0]).includes('insignias')));
});

test('Podio distingue vacío/error y el reintento conserva un único listener delegado',async()=>{
  const emptyClient=makeClient({rpc:async()=>({data:[],error:null})}),empty=makeRuntime({sb:emptyClient.client});
  await empty.context.api.socialRenderGlobalPodium();assert.match(empty.podium.innerHTML,/Todavía no hay usuarios con opiniones/);
  await empty.context.api.socialRenderGlobalPodium();assert.equal(empty.wrap.bound,1);
  let attempt=0;
  const retryClient=makeClient({rpc:async name=>name==='miranking_public_global_podium'&&attempt++===0?{data:null,error:new Error('temporary')}:{data:[{username:'u',display_name:'Lector nuevo',opinion_count:12}],error:null}});
  const retry=makeRuntime({sb:retryClient.client});
  await retry.context.api.socialRenderGlobalPodium();assert.match(retry.podium.innerHTML,/No se pudo cargar el podio temporalmente/);
  await retry.context.api.socialRenderGlobalPodium();assert.match(retry.podium.innerHTML,/Lector nuevo/);assert.match(retry.podium.innerHTML,/>12</);
  assert.equal(retry.wrap.bound,1);assert.equal(retryClient.calls.from.length,0);
});

test('Podio descarta la respuesta si cambió la sesión que definió los bloqueos',async()=>{
  const pending=deferred();const client=makeClient({rpc:()=>pending.promise});
  const runtime=makeRuntime({sb:client.client,session:{user:{id:'viewer-a'}}});
  const request=runtime.context.api.socialRenderGlobalPodium();
  runtime.context.session={user:{id:'viewer-b'}};
  pending.resolve({data:[{username:'hidden',display_name:'Usuario anterior',avatar:'',opinion_count:4}],error:null});
  await request;
  assert.doesNotMatch(runtime.podium.innerHTML,/Usuario anterior/);
});

test('Podio concurrente conserva la respuesta más reciente',async()=>{
  const old=deferred(),fresh=deferred();let n=0;
  const runtime=makeRuntime({sb:makeClient({rpc:()=>++n===1?old.promise:fresh.promise}).client});
  const pOld=runtime.context.api.socialRenderGlobalPodium(),pFresh=runtime.context.api.socialRenderGlobalPodium();
  fresh.resolve({data:[{username:'new',display_name:'Nuevo',opinion_count:2}],error:null});await pFresh;
  old.resolve({data:[{username:'old',display_name:'Antiguo',opinion_count:9}],error:null});await pOld;
  assert.match(runtime.podium.innerHTML,/Nuevo/);assert.doesNotMatch(runtime.podium.innerHTML,/Antiguo/);
});

test('migración limita roles, RLS, moderación, IDs anónimos y funciones RPC',()=>{
  const m=fs.readFileSync(path.join(__dirname,'..','MiRanking_1.124_public_reviews.sql'),'utf8');
  assert.match(m,/NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION NOBYPASSRLS/);
  assert.match(m,/social_reviews_user_saga_unique/);
  assert.match(m,/information_schema\.columns/);
  assert.match(m,/ALTER POLICY social_reviews_public_read[\s\S]*moderation_status = 'approved'/);
  assert.match(m,/ALTER FUNCTION public\.miranking_global_anime_ranking[\s\S]*OWNER TO miranking_public_reviews_reader/);
  assert.match(m,/REVOKE ALL PRIVILEGES ON TABLE[\s\S]*FROM anon/);
  assert.match(m,/social_scores FOR SELECT TO miranking_public_reviews_reader[\s\S]*USING \(true\)/);
  assert.match(m,/CREATE POLICY miranking_public_reviews_reader_profiles[\s\S]*moderation_status = 'approved'[\s\S]*OR EXISTS[\s\S]*s\.score IS NOT NULL[\s\S]*COUNT\(DISTINCT s\.saga_id\) >= 10/);
  assert.match(m,/CREATE POLICY social_reviews_select_own[\s\S]*user_id = auth\.uid\(\)/);
  assert.match(m,/CASE WHEN v_viewer IS NULL THEN NULL::uuid ELSE v\.id END/);
  assert.match(m,/CASE WHEN v_viewer IS NULL THEN NULL::uuid ELSE v\.user_id END/);
  assert.match(m,/miranking_public_reviews_reader_my_blocks[\s\S]*blocker_id = auth\.uid\(\)/);
  assert.match(m,/count\(DISTINCT r\.saga_id\)/);
  assert.match(m,/miranking_toggle_global_review_reaction/);
  assert.match(m,/miranking_block_manager_friendships_delete/);
  assert.match(m,/miranking_public_lists_reader_public_lists/);
  assert.match(m,/miranking_get_shared_list\(p_token text\)/);
  assert.match(m,/miranking_list_reactor_likes_insert/);
  assert.match(m,/CREATE ROLE miranking_block_manager[\s\S]*NOBYPASSRLS/);
  assert.equal((m.match(/GRANT CREATE ON SCHEMA public TO/g)||[]).length,1);
  assert.match(m,/GRANT CREATE ON SCHEMA public TO[\s\S]*?REVOKE CREATE ON SCHEMA public FROM/);
  assert.match(m,/ALTER FUNCTION public\.miranking_global_public_lists[\s\S]*OWNER TO miranking_public_lists_reader/);
  assert.match(m,/ALTER FUNCTION public\.miranking_set_public_list_like[\s\S]*OWNER TO miranking_list_reactor/);
  assert.match(m,/GRANT EXECUTE ON FUNCTION public\.miranking_public_global_reviews[\s\S]*TO anon, authenticated/);
  const createGrant=m.indexOf('GRANT CREATE ON SCHEMA public TO'),firstOwnerChange=m.indexOf('ALTER FUNCTION public.miranking_global_anime_ranking'),createRevoke=m.indexOf('REVOKE CREATE ON SCHEMA public FROM'),commit=m.lastIndexOf('COMMIT;');
  assert.ok(createGrant>=0&&firstOwnerChange>createGrant&&createRevoke>firstOwnerChange&&commit>createRevoke,'temporary schema CREATE ends before transaction commit');
  const permissionSql=fs.readFileSync(path.join(__dirname,'public-reviews-permissions.sql'),'utf8');
  assert.match(permissionSql,/has_schema_privilege\(v_reader,'public','CREATE'\)[\s\S]*dedicated RPC role retains CREATE on public/);
  assert.doesNotMatch(m,/GRANT\s+(?:SELECT|ALL)[^;]*\bTO anon\b/i);
  assert.doesNotMatch(m,/OWNER TO (?:postgres|service_role)/i);
  assert.doesNotMatch(m,/\bTO service_role\b/i);
  assert.doesNotMatch(m,/SELECT[\s\S]*FROM\s+auth\.users|\bemail\b|hidden_gems|last_viewed_at|terms_accepted_at/i);
  assert.match(m,/v_viewer uuid := auth\.uid\(\)[\s\S]*social_blocks AS b[\s\S]*blocker_id = v_viewer AND b\.blocked_id = r\.user_id/);
});

test('incluye prueba SQL de catálogos para base aislada',()=>{
  const sql=fs.readFileSync(path.join(__dirname,'public-reviews-permissions.sql'),'utf8');
  assert.match(sql,/has_table_privilege/);assert.match(sql,/has_function_privilege/);
  assert.match(sql,/miranking_public_reviews_reader/);assert.match(sql,/miranking_review_reactor/);
  assert.match(sql,/miranking_global_anime_ranking\(integer,integer\)/);
  assert.match(sql,/TRUNCATE/);
});

test('prepara fixtures SQL transaccionales para los flujos sociales protegidos',()=>{
  const sql=fs.readFileSync(path.join(__dirname,'public-reviews-functional.sql'),'utf8');
  assert.match(sql,/BEGIN;[\s\S]*ROLLBACK;/);
  for(const scenario of [
    /SET LOCAL ROLE anon/,
    /pending.*rejected|rejected.*pending/i,
    /request.jwt.claim.sub/,
    /miranking_public_global_reviews/,
    /miranking_global_anime_ranking/,
    /miranking_public_global_podium/,
    /badge_rank/,
    /like_count.*dislike_count/,
    /miranking_get_shared_list/,
    /miranking_global_public_lists/,
    /miranking_set_public_list_like/,
    /miranking_block_user/,
    /miranking_unblock_user/,
    /public_parameter_checks/,
    /SELECT l\.id,l\.title INTO v_id,v_title/,
    /PERFORM l FROM public\.social_lists AS l/,
    /public\.social_lists/
  ])assert.match(sql,scenario);
  assert.match(sql,/Reserved fixture identifiers already exist/);
});

test('Global público usa RPC; las lecturas sociales directas quedan en flujos autenticados',()=>{
  for(const name of ['socialRenderAnimeRankingGlobal','socialRenderGlobalPodium','mr120LoadGlobalLists']){
    assert.doesNotMatch(extractFunction(name),/\.from\(/,name+' must not query protected tables directly');
  }
  assert.match(extractFunction('mr120LoadLists'),/if\(!viewerId\)/);
  assert.match(extractFunction('mr120LoadLists'),/if\(!blocks\.ok\)/);
  assert.match(extractFunction('socialLoadFriends'),/!session\?\.user/);
  assert.doesNotMatch(html,/id=["']socialGlobalRank["']/);
  assert.equal((html.match(/function socialRenderGlobalRanking\s*\(/g)||[]).length,1,
    'legacy direct-profile ranking function is currently unreferenced');
  assert.equal((html.match(/socialRenderGlobalRanking\s*\(/g)||[]).length,1);
});

test('_redirects no tiene reglas activas ni catch-all y existe 404 personalizado',()=>{
  const redirects=fs.readFileSync(path.join(__dirname,'..','_redirects'),'utf8');
  const active=redirects.split(/\r?\n/).map(x=>x.trim()).filter(x=>x&&!x.startsWith('#'));
  assert.deepEqual(active,[]);assert.doesNotMatch(redirects,/^\s*\/\*/m);
  const page=fs.readFileSync(path.join(__dirname,'..','404.html'),'utf8');
  assert.match(page,/No encontramos esa página/);
});

test('rutas estáticas reales y página 404 existen en el artefacto de Pages',()=>{
  for(const page of ['index.html','catalogo.html','como-funciona.html','contacto.html','generos-y-sagas.html','puntuacion.html','sobre-miranking.html','privacidad.html','terminos.html','404.html'])assert.ok(fs.existsSync(path.join(__dirname,'..',page)),page+' exists');
});

test('scripts inline conservan sintaxis y listeners delegados únicos',()=>{
  const tags=[...html.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)];
  const executable=tags.filter(m=>!/\bsrc\s*=/.test(m[1])&&!/application\/(?:ld\+json|json)/i.test(m[1])&&m[2].trim());
  assert.ok(executable.length>0);
  executable.forEach((m,i)=>assert.doesNotThrow(()=>new vm.Script(m[2]),'script '+(i+1)+' parses'));
  assert.equal((html.match(/mr120InitUIEvents\(\);/g)||[]).length,1);
});
