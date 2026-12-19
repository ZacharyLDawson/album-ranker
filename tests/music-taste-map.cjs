// Run with node --test tests/music-taste-map.cjs. No network, accounts or dependencies.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const html = fs.readFileSync(path.join(__dirname, '..', 'index.html'), 'utf8');
const controls = {};
function element(selector) {
  if (!controls[selector]) {
    assert.ok(html.includes('id="' + selector.slice(1) + '"'), selector);
    controls[selector] = {
      value: '', checked: true, children: [], getContext: () => ({}), querySelectorAll: () => []
    };
  }
  return controls[selector];
}
// Exercise the actual inline implementation without shipping any test hooks to users.
const script = html.slice(html.indexOf('const tasteMap=(()=>'), html.indexOf('/* ---------- Boot ---------- */'));
const functions = ['cmpStats', 'cmpTracks', 'collectionScore', 'ratingColor', 'clamp', 'discTitleKey', 'searchFold'];
const helpers = functions.map(name => {
  const match = html.match(new RegExp('^function ' + name + '\\(.*', 'm'));
  assert.ok(match, name);
  return match[0].endsWith('}') ? match[0] : html.slice(match.index, html.indexOf('\n}', match.index) + 2);
});
const api = vm.runInNewContext([
  ...helpers, html.match(/^const searchSymbols=.*/m)[0],
  script.replace('return {dismiss,openDemo(){document.body.append(dialog);launch(true)}};', 'return {focusOpacity,demoCollection,demoTitle,makeNode,arrange,filtered,mergeCatalogue,scoreText,report,matchRelease,cleanGenre,ratingColor,drawScene};'),
  'tasteMap'
].join('\n'), { $: element });

function album(i, rating=i%11) {
  return {
    artist: 'Artist ' + i%17, title: 'Record ' + i, year: String(1980+i%40),
    genre: ['Jazz','Rock','Soul','','Electronic'][i%5],
    tracks: [{ name: 'Track', rating }]
  };
}

test('scripts parse and map controls have unique IDs', () => {
  for (const match of html.matchAll(/<script>(.*?)<\/script>/gs)) new vm.Script(match[1]);
  for (const [,id] of script.matchAll(/ui\('(\w+)'\)/g)) {
    assert.equal(html.split('id="tm' + id + '"').length, 2, id);
  }
});

test('normalised ratings use the shared gradient and reserve the perfect score label for 10', () => {
  const perfect = api.makeNode({ ...album(0,5), scaleMax: 5 });
  const near = api.makeNode({ ...album(0), tracks: Array.from({length:50}, (_,i) => ({ rating:i ? 10 : 9.9 })) });
  assert.equal(perfect.score,10);
  assert.equal(api.scoreText(near),'9.99 / 10');
  assert.equal(near.color,api.ratingColor(near.score,10));
  assert.equal(perfect.color,api.ratingColor(10,10));
  assert.notEqual(api.makeNode(album(2,9.8)).color,perfect.color);
  assert.ok(perfect.size > near.size && near.size > api.makeNode(album(3,0)).size);
});

test('all modes fit without collisions and ignore input order', () => {
  const signature = result => JSON.stringify(result.points.map(p => [p.n.key,p.x,p.y]));
  for (const size of [0,1,4,7,8,9,24,500]) {
    const input = Array.from({length:size}, (_,i) => api.makeNode(album(i)));
    for (const aspect of [0.48,1,1.8]) for (const mode of ['artist','genre','rating','year']) {
      const result = api.arrange(input,mode,aspect);
      assert.equal(result.points.length,size);
      assert.equal(signature(result),signature(api.arrange(input.slice().reverse(),mode,aspect)));
      for (const [i,p] of result.points.entries()) {
        assert.ok(Math.abs(p.x)+p.n.size/2 <= result.width/2);
        assert.ok(Math.abs(p.y)+p.n.size/2 <= result.height/2);
        for (let j=0; j<i; j++) {
          const q = result.points[j];
          assert.ok(Math.max(Math.abs(p.x-q.x), Math.abs(p.y-q.y)) >= (p.n.size+q.n.size)/2);
        }
      }
    }
  }
});

test('catalogue enrichment preserves saved data and never scores missing releases', () => {
  const source = { ...album(0,9), genre:'' };
  const saved = api.makeNode(source);
  const s = { nodes:[saved], artists:new Map([[saved.artist,[saved]]]), matched:new Set() };
  api.mergeCatalogue(s,saved.artist,[
    { ...source, genre:'Soul' },
    { p:'itunes', id:1, title:'Older', releaseDate:'2012', genre:'Rock' },
    { p:'itunes', id:2, title:'Recent', releaseDate:'2022', genre:'Soul' }
  ]);
  assert.equal(source.genre,'');
  assert.equal(saved.genre,'Soul');
  assert.equal(s.nodes.length,3);
  assert.equal(s.nodes.find(n => n.recommended).title,'Recent');
  assert.ok(s.nodes.slice(1).every(n => n.score === null));
  element('#tmRating').value='new';
  assert.equal(api.filtered(s).length,2);
  element('#tmGenre').value='Rock';
  assert.equal(api.filtered(s).length,1);
  element('#tmExtras').checked=false;
  assert.equal(api.filtered(s).length,0);
});

test('Discover scopes cached unrated releases and counts without losing other artists', () => {
  const original = ['Kanye West','The Beatles','Third artist'].map((artist,i) =>
    api.makeNode({ ...album(i,9), artist }));
  const s = { original, nodes:original.slice(), artists:new Map(), matched:new Set() };
  for (const n of original) {
    s.artists.set(n.artist,[n]);
    api.mergeCatalogue(s,n.artist,Array.from({length:n.artist==='Kanye West'?2:1}, (_,i) =>
      ({p:'itunes',id:i+1,title:'Missing '+i,releaseDate:'2022',genre:'Rock'})));
  }
  element('#tmGenre').value='';
  element('#tmExtras').checked=true;
  element('#tmRating').value='new';
  const scope=element('#tmScope');
  assert.equal(api.filtered(s).length,4);
  scope.value='Kanye West';
  assert.deepEqual(Array.from(api.filtered(s), n=>n.artist),['Kanye West','Kanye West']);
  api.report(s,'Artist already checked. ');
  assert.equal(element('#tmReport').textContent,'Artist already checked. 1 rated · 2 unrated releases');
  scope.value='The Beatles';
  assert.equal(api.filtered(s).length,1);
  api.report(s);
  assert.equal(element('#tmReport').textContent,'1 rated · 1 unrated release');
  element('#tmRating').value='';
  assert.equal(api.filtered(s).length,original.length+1);
  element('#tmExtras').checked=false;
  assert.equal(api.filtered(s).length,original.length);
  element('#tmExtras').checked=true;
  scope.value='';
  assert.equal(api.filtered(s).length,original.length+4);
});

test('album matches handle joint credits, editions and inconsistent genre labels', () => {
  const n = { title:'JACKBOYS 2', artist:'Travis Scott', year:'2025' };
  const joint = { title:'JACKBOYS 2', artist:'JACKBOYS & Travis Scott', releaseDate:'2025-07-13', genre:'Hip-Hop/Rap' };
  assert.equal(api.matchRelease(n,[joint]),joint);
  for (const changes of [{title:'JACKBOYS'}, {artist:'Another artist'}, {releaseDate:'2019'}, {title:'JACKBOYS 3'}]) {
    assert.equal(api.matchRelease(n,[{...joint,...changes}]),null);
  }
  assert.equal(api.matchRelease(n,[joint,{...joint,genre:'Rock'}]),null);
  const alt = {title:'Élan (Deluxe Edition)',artist:'First & Second',year:'2022'};
  assert.ok(api.matchRelease(alt,[{...alt,title:'Elan'}]));
  assert.equal(api.cleanGenre('Rap/Hip Hop'),'Hip-Hop/Rap');
  assert.equal(api.cleanGenre('Music'),'');
});

test('automatic genre lookup falls back to verified Deezer detail and skips manual albums',async()=>{
  const calls=[],writes=[];
  const runtime = vm.runInNewContext([
    ...helpers,html.match(/^const searchSymbols=.*/m)[0],
    script.replace('return {dismiss,openDemo(){document.body.append(dialog);launch(true)}};','return {makeNode,run(s){session=s;return enrichGenres(s)}};'),
    'tasteMap'
  ].join('\n'),{
    $:element,getSession:()=>({id:'test'}),bounded:p=>p,dz:path=>path,
    getJSON:async url=>{calls.push(url);return {results:[]}},
    jsonp:async url=>{
      calls.push(url);
      const album={id:20,artist:{name:'Performer'},title:'Release',release_date:'2024-02-09'};
      return url.startsWith('search/')?{data:[album]}:{...album,genres:{data:[{name:'Jazz'}]}};
    },
    writeStorage:(key,val)=>writes.push([key,val])
  });
  element('#tasteMap').open=true;
  const node=runtime.makeNode({...album(0),genre:'',title:'Release',artist:'Performer',year:'2024',
    artUrls:['https://is1-ssl.mzstatic.com/image/thumb/example/600x600bb.jpg']});
  const manual=runtime.makeNode({...album(1),genre:''});
  const s={uid:'test',nodes:[node,manual],artists:new Map([[node.artist,[]],[manual.artist,[]]]),
    checkedGenres:new Set(),genreCache:new Map(),genreStore:'test-cache',pointers:new Set(),pane:'Detail'};
  await runtime.run(s);
  assert.equal(node.genre,'Jazz');
  assert.equal(manual.genre,'');
  assert.equal(writes.length,1);
  assert.equal(calls.length,3);
  await runtime.run(s);
  assert.equal(calls.length,3);
  element('#tasteMap').open=false;
});

test('demo supplies an isolated collection with all score bands and unrated releases',()=>{
  const samples=api.demoCollection();
  assert.equal(samples.length,150);
  assert.equal(new Set(samples.map(x=>x.artist+'|'+x.title)).size,150);
  assert.equal(new Set(samples.map(x=>x.artist)).size,25);
  assert.equal(new Set(samples.map(x=>x.genre)).size,11);
  assert.equal(samples.filter(x=>x.sampleScore===null).length,25);
  assert.equal(new Set(samples.filter(x=>x.sampleScore!==null).map(x=>Math.floor(x.sampleScore))).size,11);
  assert.equal(api.demoTitle('Abbey Road (Remastered 2009)'),api.demoTitle('Abbey Road'));
  const nodes=samples.map(a=>api.makeNode(a,a.sampleScore===null,a.sampleScore));
  for(const mode of ['genre','artist','rating','year'])assert.equal(api.arrange(nodes,mode,1.7).points.length,150);
  samples[0].title='changed';
  assert.notEqual(api.demoCollection()[0].title,'changed');
});

test('artist focus dims unrelated albums even when unrated releases are hidden',()=>{
  const a=api.makeNode(album(1)),b=api.makeNode(album(2)),extra=api.makeNode(album(18),true);
  const s={nodes:[a,b,extra]};
  element('#tmScope').value=a.artist;
  element('#tmExtras').checked=false;
  assert.equal(api.filtered(s).length,2);
  assert.equal(api.focusOpacity(a,a.artist,null),1);
  assert.ok(api.focusOpacity(b,a.artist,null)<.2);
  element('#tmExtras').checked=true;
  assert.equal(api.filtered(s).length,3);
  assert.equal(api.focusOpacity(extra,a.artist,null),1);
  assert.equal(api.focusOpacity(b,'',null),1);
});

test('Google return keeps Account and Taste Map available while Supabase restores the session', async () => {
  const boot = html.slice(html.indexOf('(async()=>{', html.indexOf('/* ---------- Boot')), html.lastIndexOf('</script>'));
  const account = html.slice(html.indexOf('async function renderAccountView'),html.indexOf('function handleSessionChange'));
  for (const origin of ['https://zacharyldawson.github.io','https://slash10-experimental.pages.dev']) {
    for (const delayed of [true,false]) {
      let session = delayed ? null : {id:'owner'}, view, listener, pending;
      const button = {disabled:true};
      const ctx = vm.createContext({
        window:{location:{origin}},location:{hash:'#access_token=test',search:''},URLSearchParams,
        hasAuthReturn:()=>true,markAuthReturn(){},safeSetHash(hash){ctx.location.hash=hash},
        getSession:()=>session,cloudReady:async()=>session,authClient:{auth:{onAuthStateChange(cb){listener=cb}}},
        showView(v){view=v;if(v==='account')pending=ctx.renderAccountView()},
        handleSessionChange(s){session=s;if(view==='account')pending=ctx.renderAccountView()},
        renderDraft(){},syncError(e){throw e},arSocial:{enter(){}},accStatus(){},updateSavePrompt(){},
        $:id=>id==='#openTasteMap'?button:{classList:{add(){},remove(){}}},
        syncAccountRankings:async()=>session?[{title:'DAMN.'}]:[],animateAccountStats(){},renderSavedRankings(){},renderCollection(){}
      });
      vm.runInContext(html.match(/^const AUTH_REDIRECT=.*/m)[0]+'\n'+account,ctx);
      assert.equal(vm.runInContext('AUTH_REDIRECT',ctx),origin+(origin.includes('github.io')?'/slash10/':'/'));
      await vm.runInContext(boot,ctx);
      await pending;
      if(delayed)listener('SIGNED_IN',{id:'owner'});
      await pending;
      assert.equal(view,'account');
      assert.equal(ctx.location.hash,'#account');
      assert.equal(button.disabled,false);
      assert.equal(ctx.cachedAccountList[0].title,'DAMN.');
    }
  }
});

test('overview shows three newest unrated releases per artist and focus reveals the full cached catalogue',()=>{
  const a=api.makeNode({...album(0,9),artist:'First'}), b=api.makeNode({...album(1,9),artist:'Second'});
  const original=[a,b];
  const s={original,nodes:original.slice(),artists:new Map(original.map(n=>[n.artist,[n]])),matched:new Set()};
  for(const n of original)api.mergeCatalogue(s,n.artist,[
    ...Array.from({length:7},(_,i)=>({p:'itunes',id:i+1,title:'Missing '+i,releaseDate:String(2010+i),genre:'Rock'})),
    {...n.source,p:'itunes',id:100}
  ]);
  const scope=element('#tmScope'),extras=element('#tmExtras');
  for(const id of ['#tmGenre','#tmArtist','#tmRating'])element(id).value='';
  scope.value='';extras.checked=true;
  const missing=()=>Array.from(api.filtered(s)).filter(n=>n.score===null);
  assert.equal(s.nodes.length,16);
  assert.equal(missing().length,6);
  assert.deepEqual(missing().filter(n=>n.artist==='First').map(n=>n.title),['Missing 6','Missing 5','Missing 4']);
  api.report(s);
  assert.equal(element('#tmReport').textContent,'2 rated · 6 unrated releases (up to 3 per artist)');
  for(const n of original){
    scope.value=n.artist;
    assert.equal(missing().length,7);
    assert.ok(missing().every(m=>m.artist===n.artist));
    assert.equal(missing().filter(m=>m.recommended).length,1);
    api.report(s);
    assert.equal(element('#tmReport').textContent,'1 rated · 7 unrated releases');
    extras.checked=false;
    assert.equal(missing().length,0);
    extras.checked=true;
  }
  scope.value='';
  assert.equal(missing().length,6);
  assert.equal(s.nodes.length,16);
});

test('map album score colours match the account gradient across both rating scales',()=>{
  for(const score of [0,2,3.75,5,7.2,9,9.33,9.8,9.99,10]){
    const expected=api.ratingColor(score,10);
    assert.equal(api.makeNode(album(0,score)).color,expected);
    assert.equal(api.makeNode({...album(0,score/2),scaleMax:5}).color,expected);
  }
  const graduation=api.makeNode({...album(0),tracks:[{rating:9},{rating:9},{rating:10}]});
  assert.equal(api.scoreText(graduation),'9.33 / 10');
  assert.equal(graduation.color,api.ratingColor(28/3,10));
  assert.notEqual(graduation.color,api.ratingColor(9,10));
  assert.equal(api.makeNode(album(0),true).color,'');
});

test('live map glow, album border, rating badge and exported badges use the same shared colour',()=>{
  const n=api.makeNode(album(0,9.33));
  const expected=api.ratingColor(9.33,10);
  element('#tmScope').value='';
  for(const output of [false,true]){
    const calls=[];
    const ctx={
      setTransform(){},drawImage(){},
      fillRect(){calls.push({type:'rect',fill:this.fillStyle,shadow:this.shadowColor,blur:this.shadowBlur})},
      measureText(){return {width:35}},
      fillText(text){calls.push({type:'text',text,fill:this.fillStyle})}
    };
    const s={focus:n,pal:{ring:'neutral'},font:'monospace',tiles:new Map([[n,{image:{},size:2000}]]),pending:new Set(),failed:new Set(),queue:new Map()};
    api.drawScene(ctx,s,{groups:[],points:[{n,x:0,y:0}]},{x:0,y:0,z:2},1500,1000,1,{},1,output);
    assert.ok(calls.some(c=>c.type==='rect'&&c.fill===expected));
    assert.ok(calls.some(c=>c.type==='text'&&c.text==='9.33'&&c.fill===expected));
    if(!output)assert.ok(calls.some(c=>c.type==='rect'&&c.fill===expected&&c.shadow===expected&&c.blur>0));
  }
});
