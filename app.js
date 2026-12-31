{
const D=window.DATA,F=D.fighters,N=F.length,$=s=>document.querySelector(s),view=$('#view');
const esc=s=>String(s).replace(/[&<>"']/g,c=>'&#'+c.charCodeAt(0)+';');
const pc=(v,d=0)=>isFinite(v)?(100*v).toFixed(d)+'%':'–',n1=v=>isFinite(v)?v.toFixed(1):'–',sum=a=>a.reduce((x,y)=>x+y,0);
const face=(i,c='')=>`<img src="faces/${F[i].id}.webp" alt="${c}" loading="lazy">`,link=i=>`#fighter-${F[i].id.replace(/_/g,'-')}`;
const slotName={0:'Basic',1:'Move 1',2:'Move 2',3:'Ultimate',4:'Move 4',5:'Move 5','-':'Other'};
let mode='all'; try{mode=localStorage.lastcallMode||'all'}catch{}
const st={pair:null,heat:'ko',rank:['beat',-1],moves:['dmg',-1],slot:'',mf:'',q:'',m1:'',m2:'',mm:'',page:0};

// ---- everything below is counted from the rows in data.js, for one mode at a time
const cache={};
function calc(m){
  if(cache[m])return cache[m];
  const ok=k=>m==='all'||k===+m, z=()=>F.map(()=>F.map(()=>0));
  const c={ko:z(),dm:z(),duel:z(),pts:z(),meet:z(),mv:F.map(f=>f.moves.map(([slot,name])=>({slot,name,dmg:0,hits:0,ko:0,uses:0,landed:0}))),by:{},
    f:F.map((_,i)=>({i,games:0,first:0,score:0,falls:0,dealt:0,taken:0,alone:0,took:0,lost:0,up:0,gap:0,seats:0,xs:[[],[]],maps:D.maps.map(()=>[0,0])})),maps:D.maps.map((name,i)=>({i,name,games:0,ko:0,falls:0,secs:0,seats:0}))};
  for(const [k,a,v,mv,d,h,o] of D.hits)if(ok(k)){const q=c.mv[a][mv];q.dmg+=d;q.hits+=h;q.ko+=o;c.ko[a][v]+=o;c.dm[a][v]+=d;c.f[a].dealt+=d;c.f[v].taken+=d;const b=c.by[[a,v,mv]]??=[0,0,0];b[0]+=d;b[1]+=h;b[2]+=o}
  for(const [k,a,mv,u,l] of D.uses)if(ok(k)){c.mv[a][mv].uses+=u;c.mv[a][mv].landed+=l}
  for(const [k,a,n,g,u,al] of D.seats)if(ok(k)){const f=c.f[a];f.seats+=n;f.gap+=g;f.up+=u;f.alone+=al}
  for(const [id,mp,s,sc,fa] of D.matches){const k=s.length===4?1:0;if(!ok(k))continue;
    const w=s.map((_,j)=>sc[j]*1000-fa[j]),top=Math.max(...w),nt=w.filter(x=>x===top).length,M=c.maps[mp];M.games++;M.seats+=s.length;M.ko+=sum(sc);M.falls+=sum(fa);
    s.forEach((a,j)=>{const f=c.f[a];f.games++;f.score+=sc[j];f.falls+=fa[j];if(w[j]===top)f.first+=1/nt;let p=0;
      s.forEach((b,l)=>{if(l===j)return;const r=w[j]>w[l]?1:w[j]===w[l]?.5:0;p+=r;c.pts[a][b]+=r;c.meet[a][b]++});
      p/=s.length-1;f.xs[k].push(p);f.maps[mp][0]+=p;f.maps[mp][1]++})}
  if(m!=='0')for(const [t,r,n] of D.steals){c.f[t].took+=n;c.f[r].lost+=n} // They need three people, so all of them are four-player.
  for(const f of c.f){const fours=f.xs[1].length;f.took/=fours;f.lost/=fours}
  for(const f of c.f){const ms=f.xs.filter(x=>x.length).map(x=>{const a=sum(x)/x.length;return[a,sum(x.map(y=>(y-a)**2))/Math.max(1,x.length-1)/x.length]});
    f.beat=sum(ms.map(x=>x[0]))/ms.length;f.err=1.96*Math.sqrt(sum(ms.map(x=>x[1])))/ms.length;
    f.duel=f.xs[0].length?sum(f.xs[0])/f.xs[0].length:NaN;f.four=f.xs[1].length?sum(f.xs[1])/f.xs[1].length:NaN;
    f.win=f.first/f.games;f.kos=f.score/f.games;f.fal=f.falls/f.games;f.dpm=f.dealt/f.up*60;f.tpm=f.taken/f.up*60;f.hpk=f.dealt/Math.max(1,sum(c.ko[f.i]));f.per=f.gap/f.seats;f.al=f.alone/f.games;
    f.kd=f.score/Math.max(1,f.falls)}
  // strength from the KOs traded (Bradley-Terry): what a pairing should give if there were no good or bad matchups
  let s=F.map(()=>1);const w=c.ko.map(sum);
  for(let t=0;t<300;t++){s=s.map((x,a)=>w[a]/Math.max(1e-9,sum(F.map((_,b)=>a===b?0:(c.ko[a][b]+c.ko[b][a])/(x+s[b])))));const g=sum(s)/N;s=s.map(x=>x/g)}
  c.exp=(a,b)=>s[a]/(s[a]+s[b]);
  c.share=(a,b)=>{const t=c.ko[a][b]+c.ko[b][a];return t?(c.ko[a][b]+3)/(t+6):NaN};
  c.order=c.f.slice().sort((a,b)=>b.beat-a.beat).map(f=>f.i);
  return cache[m]=c}
const label=()=>mode==='all'?'all matches':mode==='0'?'1v1 matches':'4-player matches';
const mix=v=>{const t=Math.max(-1,Math.min(1,v)),a=[56,56,56],b=t>0?[38,112,196]:[196,68,70],k=Math.abs(t)**.8;return`rgb(${a.map((x,i)=>Math.round(x+(b[i]-x)*k))})`};

const traits=[['dpm','deals a lot of damage','deals little damage',1],['tpm','gets hit a lot','rarely gets hit',-1],['hpk','needs a lot of damage per KO','turns damage into KOs cheaply',-1]];
function why(c,i){ // the figures that stand out most from the roster, in the direction of the result
  const f=c.f[i],good=f.beat>=.5,o=[];
  for(const [k,hi,lo,dir] of traits){const v=c.f.map(x=>x[k]),a=sum(v)/N,sd=Math.sqrt(sum(v.map(x=>(x-a)**2))/N)||1,z=(f[k]-a)/sd;const t=z>0?hi:lo;
    if(t&&Math.abs(z)>.6&&Math.abs(f[k]/a-1)>.07)o.push([Math.abs(z)*((z*dir>0)===good?1:.3),`${t} (${k==='al'?n1(f.al)+' a match':k==='hpk'?Math.round(f[k])+' per KO':Math.round(f[k])+' a minute'}, average ${k==='al'?n1(a):Math.round(a)})`])}
  o.sort((a,b)=>b[0]-a[0]);const top=c.mv[i].slice().sort((a,b)=>b.dmg-a.dmg)[0],s=o.slice(0,2).map(x=>x[1]).join('; ');
  return (s?s[0].toUpperCase()+s.slice(1)+'. ':'')+`${top.name} is ${pc(top.dmg/f.dealt)} of the damage.`}
const card=(c,i)=>`<a class="card" href="${link(i)}">${face(i)}<span><b>${esc(F[i].name)}</b><p>${esc(why(c,i))}</p></span><span class="big">${pc(c.f[i].beat)}</span></a>`;

function sortable(cols,rows,s,key){ // cols: [id,title,fn(row)->html,tip]
  return`<div class="scroll"><table data-sort="${key}"><thead><tr>${cols.map(([k,t,,tip,cl])=>`<th class="${cl||''}"${s[0]===k?` aria-sort="${s[1]<0?'descending':'ascending'}"`:''}><button data-k="${k}"${tip?` data-t="${esc(tip)}"`:''}>${t}</button></th>`).join('')}</tr></thead><tbody>${rows.map(r=>`<tr>${cols.map(x=>`<td class="${x[4]||''}">${x[2](r)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`}
const by=s=>(a,b)=>{const x=a[s[0]],y=b[s[0]];return typeof x==="string"?s[1]*x.localeCompare(y):((isFinite(x)?x:-1e9)-(isFinite(y)?y:-1e9))*s[1]};

// Written by hand after checking the full run; they don't change with the filter.
const notes=[['King Dedede climbed to the top','75% of opponents beaten, up from 63% in the previous tournament on Square One and Square Two, and from 31% the last time in the bar and on the pier, before the rebuilt moves. Dedede finishes first in 48% of four-player matches, where 25% is average. The Waddle Dees alone do almost a third of the damage.'],
['The car can be stopped now','AE86 TRUENO beat 96% of opponents in the previous tournament and beats 40% in this one. Running into somebody at full speed now takes 45% of their health instead of 88%. The maps are different ones too, so not all of it is down to the car.'],
['The noscoper sinks, Jotaro rises','The last time on these two maps xX_360_N0SC0PE_Xx beat 92% and Jotaro 37%. Now the noscoper is in the upper middle with 56%, and Jotaro is third with 69%, mostly thanks to duels.'],
['Shrek is second again, the two newcomers are average or below','Shrek beats 73%, after 72% in the previous tournament. Steve starts at 47%, much better in a crowd than alone, and Master Yoda at 41%, the other way round. Sonic.exe recovered from last place, from 19% to 42%.'],
['The pier is still deadlier','3.3 KOs per fighter against 2.5 in the bar. Long falls ended 9,796 lives on the pier and 148 in the bar. MT Foxtrot, THE DROYD and the Rat Chef do 10 points better there or more.'],
['Some only shine in one kind of match','Freddy Fazbear and Jotaro beat about 20 points more opponents in duels than with four players. Jerma goes the other way, from 20% in duels to 42% in a crowd, and so do Steve, Frank and Flandre with 17 or 18 points more.']];
function overview(){
  const c=calc(mode),sure=c.f.filter(f=>f.beat-f.err>.5).length,low=c.f.filter(f=>f.beat+f.err<.5).length,t=c.order;
  view.innerHTML=`<section><h1>${esc(F[t[0]].name)} and ${esc(F[t[1]].name)} run the bar. ${esc(F[t[N-1]].name)} and ${esc(F[t[N-2]].name)} get thrown out.</h1>
  <p class="dim" style="margin-top:10px">Share of opponents beaten, one-on-one across and with four players upwards. Top right is strong everywhere. Above the diagonal is better in a crowd, below it better alone. Pick a face for the details.</p>
  <div id="plot"></div></section>
  <section class="two"><div><h2>Overperforming</h2><p class="dim">Opponents beaten in ${label()}. ${sure} fighters are above average beyond luck.</p>${t.slice(0,5).map(i=>card(c,i)).join('')}</div>
  <div><h2>Underperforming</h2><p class="dim">${low} fighters are below average beyond luck.</p>${t.slice(-5).reverse().map(i=>card(c,i)).join('')}</div></section>
  <section><h2>What stands out</h2><div class="two">${notes.map(([t,x])=>`<div><h3>${t}</h3><p>${x}</p></div>`).join('')}</div></section>
  <section class="two"><div><h2>Most lopsided matchups</h2><p class="dim">Share of the KOs the two scored on each other.</p>${pairs(c,(a,b)=>c.share(a,b)-.5)}</div>
  <div><h2>Biggest surprises</h2><p class="dim">Furthest from what the overall strength of the two would predict.</p>${pairs(c,(a,b)=>c.share(a,b)-c.exp(a,b),1)}</div></section>
  ${steals()}
  <section><h2>Everyone, ranked</h2><p class="dim">Counted over ${label()}. Pick a column to sort by it.</p><div id="rank"></div></section>`;
  plot();rank()}
function steals(){const c=calc('1'),l=(k,t,p)=>`<div><h3>${t}</h3><p class="dim">${p}</p><div class="bars">${(o=>o.slice(0,6).map(f=>`<a class="b" href="${link(f.i)}"><span>${esc(F[f.i].name)}</span><span class="t"><i class="m" style="left:0;width:${100*f[k]/o[0][k]}%"></i></span><span>${f[k].toFixed(2)}</span></a>`).join(''))(c.f.slice().sort((a,b)=>b[k]-a[k]))}</div></div>`,all=sum(D.steals.map(x=>x[2])),ko=sum(c.f.map(f=>f.score));
  return`<section><h2>Kill steals</h2><p class="dim">${all.toLocaleString('en')} of ${ko.toLocaleString('en')} KOs with four players were stolen, or ${pc(all/ko)}. Stolen means the one who got the KO had been out of that fight for 10 seconds and first hit the victim when they were nearly dead (15% health or less), while the fight was still going and somebody else had done at least a fifth of the victim's health.</p><div class="two">${l('took','Biggest thieves','Kills stolen in a four-player match')}${l('lost','Most robbed','Kills lost to somebody else in a four-player match')}</div></section>`}
// How somebody does against the other two when a certain fighter is in the match as well.
const comp=(()=>{let m;return()=>{if(m)return m;m=F.map(()=>F.map(()=>[0,0,0]));
  for(const [,,s,sc,fa] of D.matches)if(s.length===4){const w=s.map((_,j)=>sc[j]*1000-fa[j]);
    for(let a=0;a<4;a++)for(let x=0;x<4;x++)if(x!==a){let p=0;for(let b=0;b<4;b++)if(b!==a&&b!==x)p+=(w[a]>w[b]?1:w[a]===w[b]?.5:0)/2;const q=m[s[a]][s[x]];q[0]+=p;q[1]++;q[2]+=p*p}}
  return m}})();
function company(i){const m=comp()[i],tot=m.reduce((t,q)=>[t[0]+q[0],t[1]+q[1]],[0,0]),avg=tot[0]/tot[1];
  // Without X among the opponents the other two are a little weaker or stronger on average: that is taken out.
  const str=F.map((_,b)=>calc('1').f[b].four),mean=sum(str)/N,o=F.map((_,x)=>x).filter(x=>x!==i&&m[x][1]).map(x=>{const n=m[x][1],v=m[x][0]/n,sd=Math.sqrt(Math.max(0,m[x][2]/n-v*v)/n),fix=(str[x]-mean)/(N-2);return{x,n,d:v-avg-fix,e:1.96*sd}}).sort((a,b)=>b.d-a.d);
  const row=q=>`<a class="b" href="${link(q.x)}" data-t="With ${esc(F[q.x].name)} in the match: ${pc(avg+q.d)} of the other two beaten, normally ${pc(avg)}\n${q.n} matches, luck explains up to ${(100*q.e).toFixed(0)} points"><span>${esc(F[q.x].name)}</span><span class="t"><u></u>${q.d>=0?`<i style="left:50%;width:${Math.min(50,q.d*400)}%"></i>`:`<i class="n" style="right:50%;width:${Math.min(50,-q.d*400)}%"></i>`}</span><span>${q.d>0?'+':''}${(100*q.d).toFixed(0)} points</span></a>`;
  return`<section><h2>Good and bad company</h2><p class="dim">With four players: how much better or worse ${esc(F[i].name)} does against the <em>other two</em> when this fighter is in the match as well. Most of these are small. With this many pairs, anything under about 10 points can easily be luck.</p><div class="two"><div><h3>Better with</h3><div class="bars">${o.slice(0,5).map(row).join('')}</div></div><div><h3>Worse with</h3><div class="bars">${o.slice(-5).reverse().map(row).join('')}</div></div></div></section>`}
function pairs(c,fn,ex){const l=[];for(let a=0;a<N;a++)for(let b=0;b<N;b++)if(a!==b){const v=fn(a,b);if(v>0)l.push([v,a,b])}
  return`<div class="bars">${l.sort((x,y)=>y[0]-x[0]).slice(0,8).map(([v,a,b])=>`<a class="b" style="grid-template-columns:1fr 130px" href="#matchups" data-pair="${a},${b}"><span><b>${esc(F[a].name)}</b> ${ex?'against':'beats'} ${esc(F[b].name)}</span><span>${pc(c.share(a,b))}${ex?` <span class="dim">vs ${pc(c.exp(a,b))}</span>`:''}</span></a>`).join('')}</div>`}
function plot(){const p=$('#plot');if(!p)return;const c=calc('all'),W=p.clientWidth,H=p.clientHeight,L=W<500?40:56,B=46,all=c.f.flatMap(f=>[f.duel,f.four]).filter(isFinite),lo=Math.floor(Math.min(...all)*20-.6)/20,hi=Math.ceil(Math.max(...all)*20+.6)/20,x=v=>L+(v-lo)/(hi-lo)*(W-L-20),y=v=>H-B-(v-lo)/(hi-lo)*(H-B-20);
  let g='';for(let v=Math.ceil(lo*10)/10;v<=hi+1e-9;v+=.1){const m=Math.abs(v-.5)<.01;g+=`<path d="M${x(v)} 20V${H-B}M${L} ${y(v)}H${W-20}" stroke="${m?'#bfaebb':'#3a2a42'}" fill="none"/>${W<500&&Math.round(v*10)%2===0?"":`<text x="${x(v)}" y="${H-B+18}" text-anchor="middle">${pc(v)}</text>`}<text x="${L-6}" y="${y(v)+5}" text-anchor="end">${pc(v)}</text>`}
  g+=`<path d="M${x(lo)} ${y(lo)}L${x(hi)} ${y(hi)}" stroke="#7a6684" stroke-dasharray="3 6"/><text x="${W-22}" y="${H-6}" text-anchor="end">One-on-one: opponents beaten</text><text x="${L+8}" y="16">Four players: opponents beaten</text>`;
  p.innerHTML=`<svg aria-hidden="true">${g}</svg>`+c.order.slice().reverse().map(i=>{const f=c.f[i];return`<a href="${link(i)}" aria-label="${esc(F[i].name)}" style="left:${x(f.duel)}px;top:${y(f.four)}px;background-image:url(faces/${F[i].id}.webp);--c:${mix((f.beat-.5)*5)}" data-t="${esc(F[i].name)}\n1v1: ${pc(f.duel)} beaten\n4 players: ${pc(f.four)} beaten"></a>`}).join('')}
const ro=new ResizeObserver(plot);
const fcol=['name','Fighter',f=>`<a href="${link(f.i)}">${face(f.i)}${esc(F[f.i].name)}</a>`,'','name'];
function rank(){const c=calc(mode),r=c.f.map(f=>({...f,name:F[f.i].name})).sort(by(st.rank));
  $('#rank').innerHTML=sortable([fcol,['beat','Beaten',f=>`${pc(f.beat)} <span class="dim">±${(100*f.err).toFixed(0)}</span>`,'Share of opponents finished ahead of. 50% is average.'],['duel','1v1',f=>pc(f.duel),'Opponents beaten one-on-one'],['four','4 players',f=>pc(f.four),'Opponents beaten with four players'],['win','First place',f=>pc(f.win),'Matches won. Average is 50% in 1v1 and 25% with four.'],['kos','KOs / match',f=>n1(f.kos)],['fal','Falls / match',f=>n1(f.fal)],['dpm','Damage / min',f=>Math.round(f.dpm),'Damage dealt per minute alive'],['tpm','Taken / min',f=>Math.round(f.tpm),'Damage taken from others per minute alive'],['hpk','Damage / KO',f=>Math.round(f.hpk),'Damage dealt for each KO. Low means good knock-outs.'],['al','Died alone',f=>f.al.toFixed(2),'KOs nobody gets credit for, per match'],['took','Kills stolen',f=>isFinite(f.took)?f.took.toFixed(2):'–','Kills taken from others, per four-player match'],['lost','Kills lost',f=>isFinite(f.lost)?f.lost.toFixed(2):'–','Kills others took from them, per four-player match']],r,st.rank,'rank')}

const heatM={ko:['KOs between them',(c,a,b)=>c.share(a,b),v=>(v-.5)*3.2],beat:['Finished ahead',(c,a,b)=>c.meet[a][b]?c.pts[a][b]/c.meet[a][b]:NaN,v=>(v-.5)*2],dm:['Damage between them',(c,a,b)=>c.dm[a][b]/(c.dm[a][b]+c.dm[b][a]),v=>(v-.5)*4.5],sur:['Better or worse than expected',(c,a,b)=>c.share(a,b)-c.exp(a,b),v=>v*6]};
function matchups(){const c=calc(mode),[t,fn,sc]=heatM[st.heat],o=c.order;if(!st.pair)st.pair=[o[0],o[N-1]];
  view.innerHTML=`<section><h1>Who beats whom</h1><p class="dim" style="margin-top:8px">Read across a row: blue means that fighter does well against the one above the column. Ordered from strongest to weakest in ${label()}.</p>
  <div class="row"><label>Show<select id="heatSel">${Object.entries(heatM).map(([k,v])=>`<option value="${k}"${k===st.heat?' selected':''}>${v[0]}</option>`).join('')}</select></label><span class="key">Loses <i></i> Wins</span></div>
  <div class="scroll"><table id="heat"><thead><tr><th></th>${o.map(b=>`<th data-t="${esc(F[b].name)}">${face(b,esc(F[b].name))}</th>`).join('')}</tr></thead><tbody>${o.map(a=>`<tr><th class="name">${face(a).replace('<img','<img style="width:24px;height:30px;object-fit:cover;object-position:top;vertical-align:middle"')} <span>${esc(F[a].name)}</span></th>${o.map(b=>{if(a===b)return'<td></td>';const v=fn(c,a,b);return`<td><button data-cell="${a},${b}" class="${st.pair[0]===a&&st.pair[1]===b?'on':''}" style="background:${isFinite(v)?mix(sc(v)):'#222'}" data-t="${esc(F[a].name)} against ${esc(F[b].name)}\n${t}: ${st.heat==='sur'?(v>0?'+':'')+(100*v).toFixed(0)+' points':pc(v)}\nKOs ${c.ko[a][b]} to ${c.ko[b][a]}">${isFinite(v)?(st.heat==='sur'&&v>0?'+':'')+(100*v).toFixed(0):''}</button></td>`}).join('')}</tr>`).join('')}</tbody></table></div></section><section id="pair"></section>`;pair()}
function pair(){const c=calc(mode),[a,b]=st.pair,d=calc('0'),opts=s=>F.map((f,i)=>[f.name,i]).sort().map(([n,i])=>`<option value="${i}"${i===s?' selected':''}>${esc(n)}</option>`).join('');
  let w=0,l=0,t=0;for(const [,,s,sc,fa] of D.matches)if(s.length===2&&s.includes(a)&&s.includes(b)){const i=s.indexOf(a),j=1-i,x=sc[i]*1000-fa[i],y=sc[j]*1000-fa[j];x>y?w++:x<y?l++:t++}
  const side=(x,y)=>{const tot=c.dm[x][y],r=c.mv[x].map((m,k)=>({m,v:c.by[[x,y,k]]})).filter(q=>q.v&&q.v[0]>.5).sort((p,q)=>q.v[0]-p.v[0]);return`<div><h3>How ${esc(F[x].name)} hurts ${esc(F[y].name)}</h3><div class="bars">${r.map(({m,v})=>`<div class="b" data-t="${esc(m.name)}\n${Math.round(v[0])} damage in ${v[1]} hits\n${v[2]} KOs"><span>${esc(m.name)}</span><span class="t"><i class="m" style="left:0;width:${100*v[0]/r[0].v[0]}%"></i></span><span>${pc(v[0]/tot)}, ${v[2]} KO</span></div>`).join('')}</div></div>`};
  const s=c.share(a,b);
  $('#pair').innerHTML=`<h2>${esc(F[a].name)} against ${esc(F[b].name)}</h2><div class="row"><label>Fighter<select id="pa">${opts(a)}</select></label><label>Opponent<select id="pb">${opts(b)}</select></label><button id="see">See their matches</button></div>
  ${a===b?'<p>Pick two different fighters.</p>':`<div class="vs">${face(a)}<div><div class="l"><b>${c.ko[a][b]} KOs</b><b>${c.ko[b][a]} KOs</b></div><div class="split"><i style="flex:${c.ko[a][b]+.01}"></i><i style="flex:${c.ko[b][a]+.01}"></i></div><div class="l dim small"><span>1v1 record: ${w} won, ${l} lost${t?`, ${t} tied`:''}</span><span>Expected from overall strength: ${pc(c.exp(a,b))} of the KOs</span></div></div>${face(b)}</div><div class="two">${side(a,b)}${side(b,a)}</div>`}`}

const div=(name,v,txt,tip,href,data='')=>`<a class="b" href="${href}" ${data} data-t="${esc(tip)}"><span>${esc(name)}</span><span class="t"><u></u>${v>=0?`<i style="left:50%;width:${Math.min(50,v*100)}%"></i>`:`<i class="n" style="right:50%;width:${Math.min(50,-v*100)}%"></i>`}</span><span>${txt}</span></a>`;
function fighters(){const c=calc(mode);view.innerHTML=`<section><h1>Pick a fighter</h1><div class="two" style="margin-top:18px">${c.order.map(i=>card(c,i)).join('')}</div></section>`}
function fighter(i){const c=calc(mode),f=c.f[i],K=F[i],pos=c.order.indexOf(i)+1,mv=c.mv[i].filter(m=>m.dmg>.5||m.uses).sort((a,b)=>b.dmg-a.dmg),o=F.map((_,b)=>b).filter(b=>b!==i&&isFinite(c.share(i,b))).sort((a,b)=>c.share(i,b)-c.share(i,a));
  const hurt=[];F.forEach((_,a)=>a!==i&&c.mv[a].forEach((m,k)=>{const v=c.by[[a,i,k]];if(v&&m.slot!=='-')hurt.push([v[0]/c.meet[a][i],a,m,v])}));hurt.sort((a,b)=>b[0]-a[0]);
  view.innerHTML=`<section><div class="row"><label>Fighter<select id="fsel">${F.map((x,k)=>[x.name,k]).sort().map(([n,k])=>`<option value="${k}"${k===i?' selected':''}>${esc(n)}</option>`).join('')}</select></label></div>
  <div class="hero">${face(i,esc(K.name))}<div><h1>${esc(K.name)}</h1><p class="dim">${esc(K.role)}, ${K.hp} health, speed ${K.speed}</p><p>Number ${pos} of ${N} in ${label()}. ${esc(why(c,i))}</p></div></div>
  <div class="kp">${[[pc(f.beat)+` <small class="dim">±${(100*f.err).toFixed(0)}</small>`,'opponents beaten'],[pc(f.duel),'beaten in 1v1'],[pc(f.four),'beaten with 4 players'],[n1(f.kos)+' / '+n1(f.fal),'KOs / falls a match'],[Math.round(f.dpm),'damage a minute'],[Math.round(f.tpm),'taken a minute'],[n1(f.per)+' m','average distance to the nearest enemy']].map(([a,b])=>`<div><span class="big">${a}</span>${b}</div>`).join('')}</div></section>
  <section><h2>Where the damage comes from</h2><div class="scroll"><table><thead><tr><th class="name">Move</th><th class="name wide" style="width:26%">Share of damage</th><th>Share</th><th>Damage / match</th><th>KOs / match</th><th>Uses / match</th><th>Hit rate</th><th>Damage / use</th></tr></thead><tbody>${mv.map(m=>`<tr><td class="name" data-t="${esc(m.name+'\n'+(K.kit[m.slot]?.[1]||''))}">${esc(m.name)}<br><small class="dim">${slotName[m.slot]}</small></td><td class="wide"><div class="t"><i class="m" style="left:0;width:${100*m.dmg/mv[0].dmg}%"></i></div></td><td>${pc(m.dmg/f.dealt)}</td><td>${Math.round(m.dmg/f.games)}</td><td>${(m.ko/f.games).toFixed(2)}</td><td>${m.uses?n1(m.uses/f.games):'–'}</td><td>${m.uses&&(m.landed||!m.dmg)?pc(m.landed/m.uses):'–'}</td><td>${m.uses?n1(m.dmg/m.uses):'–'}</td></tr>`).join('')}</tbody></table></div></section>
  <section class="two"><div><h2>Matchups</h2><p class="dim">Share of the KOs between the two, best first. Pick one for the breakdown.</p><div class="bars">${o.map(b=>div(F[b].name,c.share(i,b)-.5,pc(c.share(i,b)),`KOs ${c.ko[i][b]} to ${c.ko[b][i]}\nFinished ahead in ${c.pts[i][b]} of ${c.meet[i][b]} matches`,'#matchups',`data-pair="${i},${b}"`)).join('')}</div></div>
  <div><h2>What hurts them most</h2><p class="dim">Average damage a move does to ${esc(K.name)} in a match against its owner.</p><div class="bars">${hurt.slice(0,12).map(([v,a,m,x])=>`<a class="b" href="${link(a)}" data-t="${esc(m.name)} by ${esc(F[a].name)}\n${x[1]} hits, ${x[2]} KOs"><span>${esc(m.name)}<br><small class="dim">${esc(F[a].name)}</small></span><span class="t"><i class="n" style="left:0;border-radius:0 4px 4px 0;width:${100*v/hurt[0][0]}%"></i></span><span>${Math.round(v)}</span></a>`).join('')}</div>
  <h2 style="margin-top:32px">Maps</h2><p class="dim">Opponents beaten on each map, over ${label()}.</p><div class="bars">${f.maps.map((m,k)=>[m[0]/m[1],k,m[1]]).filter(m=>m[2]).sort((a,b)=>b[0]-a[0]).map(([v,k,n])=>div(D.maps[k],v-.5,pc(v),`${n} matches`,'#matches',`data-mm="${i},${k}"`)).join('')}</div></div></section>${company(i)}`}

function moves(){view.innerHTML=`<section><h1>Every move, side by side</h1><p class="dim" style="margin-top:8px">Counted over ${label()}. Hit rate is the share of uses that touched somebody at least once.</p><div class="row"><label>Fighter<select id="mvF"><option value="">Everyone</option>${F.map((f,i)=>[f.name,i]).sort().map(([n,i])=>`<option value="${i}"${st.mf===String(i)?' selected':''}>${esc(n)}</option>`).join('')}</select></label><label>Kind<select id="mvS"><option value="">All kinds</option>${Object.entries(slotName).map(([k,v])=>`<option value="${k}"${st.slot===k?' selected':''}>${v}</option>`).join('')}</select></label><label>Find a move<input id="mvQ" type="search" value="${esc(st.q)}"></label></div><div id="mvT"></div></section>`;movesT()}
function movesT(){const c=calc(mode),r=[];c.mv.forEach((l,i)=>l.forEach(m=>{const g=c.f[i].games;if((m.dmg<.5&&!m.uses)||(st.mf!==''&&+st.mf!==i)||(st.slot!==''&&String(m.slot)!==st.slot)||!(m.name+F[i].name).toLowerCase().includes(st.q.toLowerCase()))return;
    r.push({i,name:m.name,who:F[i].name,slot:slotName[m.slot],dmg:m.dmg/g,share:m.dmg/c.f[i].dealt,ko:m.ko/g,uses:m.uses?m.uses/g:NaN,hit:m.uses&&(m.landed||!m.dmg)?m.landed/m.uses:NaN,per:m.uses?m.dmg/m.uses:NaN})}));r.sort(by(st.moves));
  $('#mvT').innerHTML=sortable([['name','Move',m=>`<a href="${link(m.i)}">${face(m.i)}${esc(m.name)}</a>`,'','name'],['who','Fighter',m=>esc(m.who)],['slot','Kind',m=>m.slot],['dmg','Damage / match',m=>Math.round(m.dmg)],['share','Share of own damage',m=>pc(m.share)],['ko','KOs / match',m=>m.ko.toFixed(2)],['uses','Uses / match',m=>n1(m.uses)],['hit','Hit rate',m=>pc(m.hit)],['per','Damage / use',m=>n1(m.per)]],r,st.moves,'moves')}

function maps(){const c=calc(mode);view.innerHTML=`<section><h1>What the maps do</h1><p class="dim" style="margin-top:8px">Counted over ${label()}. KOs are per fighter, so matches of two and four compare.</p><div class="scroll"><table><thead><tr><th class="name">Map</th><th>Matches</th><th>KOs per fighter</th><th>Died alone per fighter</th><th class="name">Did best</th><th class="name">Did worst</th></tr></thead><tbody>${c.maps.filter(m=>m.games).sort((a,b)=>b.ko/b.seats-a.ko/a.seats).map(m=>{const o=c.f.filter(f=>f.maps[m.i][1]>3).map(f=>[(f.maps[m.i][0]+2)/(f.maps[m.i][1]+4),f.i]).sort((a,b)=>b[0]-a[0]),w=l=>l.map(([v,i])=>`<a href="${link(i)}" data-t="${esc(F[i].name)}: ${pc(c.f[i].maps[m.i][0]/c.f[i].maps[m.i][1])} of opponents beaten in ${c.f[i].maps[m.i][1]} matches">${face(i,esc(F[i].name))}</a>`).join('');return`<tr><td class="name">${esc(m.name)}</td><td>${m.games}</td><td>${n1(m.ko/m.seats)}</td><td>${((m.falls-m.ko)/m.seats).toFixed(2)}</td><td class="name">${w(o.slice(0,4))}</td><td class="name">${w(o.slice(-4).reverse())}</td></tr>`}).join('')}</tbody></table></div></section>
  <section><h2>Bar or pier</h2><p class="dim">Opponents beaten on each map, biggest difference first. Differences under about 5 points can be luck.</p><div class="scroll"><table><thead><tr><th class="name">Fighter</th>${D.maps.map(m=>`<th>${esc(m)}</th>`).join('')}<th>Difference</th><th class="name wide" style="width:34%">Better on</th></tr></thead><tbody>${c.f.map(f=>{const v=f.maps.map(m=>m[0]/m[1]);return[v,v[1]-v[0],f.i]}).sort((a,b)=>Math.abs(b[1])-Math.abs(a[1])).map(([v,d,i])=>`<tr><td class="name"><a href="${link(i)}">${face(i)}${esc(F[i].name)}</a></td><td>${pc(v[0])}</td><td>${pc(v[1])}</td><td>${(n=>n+(n===1?' point':' points'))(Math.round(100*Math.abs(d)))}</td><td class="name wide">${Math.abs(d)<.03?'about the same':esc(D.maps[d>0?1:0])}</td></tr>`).join('')}</tbody></table></div></section>`}

function matches(){const op=(s,all)=>`<option value="">${all}</option>`+F.map((f,i)=>[f.name,i]).sort().map(([n,i])=>`<option value="${i}"${s===String(i)?' selected':''}>${esc(n)}</option>`).join('');
  view.innerHTML=`<section><h1>Every match</h1><div class="row"><label>Fighter<select id="m1">${op(st.m1,'Anyone')}</select></label><label>With<select id="m2">${op(st.m2,'Anyone')}</select></label><label>Map<select id="mm"><option value="">All maps</option>${D.maps.map((m,i)=>`<option value="${i}"${st.mm===String(i)?' selected':''}>${esc(m)}</option>`).join('')}</select></label></div><div id="mT"></div></section>`;matchesT()}
function matchesT(){const l=D.matches.filter(([,mp,s])=>(mode==='all'||(s.length===4)===(mode==='1'))&&(st.m1===''||s.includes(+st.m1))&&(st.m2===''||s.includes(+st.m2))&&(st.mm===''||mp===+st.mm)),P=40,last=Math.max(0,Math.ceil(l.length/P)-1);st.page=Math.min(st.page,last);
  $('#mT').innerHTML=`<p class="dim">${l.length.toLocaleString('en')} matches. Each fighter shows KOs, falls and damage dealt, best first.</p><div class="scroll"><table><thead><tr><th>No.</th><th class="name">Map</th><th class="name">Result</th><th>Seed</th></tr></thead><tbody>${l.slice(st.page*P,st.page*P+P).map(([id,mp,s,sc,fa,de])=>`<tr><td>${id}</td><td class="name">${esc(D.maps[mp])}</td><td class="name">${s.map((a,j)=>[sc[j]*1000-fa[j],a,j]).sort((x,y)=>y[0]-x[0]).map(([,a,j])=>`<a href="${link(a)}" style="display:inline-block;margin-right:20px">${face(a)}${esc(F[a].name)} <span class="dim">${sc[j]} / ${fa[j]} / ${de[j]}</span></a>`).join('')}</td><td class="dim">${id*7919}</td></tr>`).join('')}</tbody></table></div><div class="row"><button id="prev"${st.page?'':' disabled'}>Previous</button><span class="dim" style="align-self:center">Page ${st.page+1} of ${last+1}</span><button id="next"${st.page<last?'':' disabled'}>Next</button></div>`}

function show(){const h=location.hash.slice(1)||'overview',fi=h.startsWith('fighter-')?F.findIndex(f=>f.id.replace(/_/g,'-')===h.slice(8)):-1;tip.style.display='none';
  document.querySelectorAll('nav a').forEach(a=>a.classList.toggle('on',a.hash==='#'+h||(fi>=0&&a.hash==='#fighters')));
  document.querySelectorAll('#mode button').forEach(b=>b.setAttribute('aria-pressed',b.dataset.m===mode));
  ro.disconnect();fi>=0?fighter(fi):({matchups,fighters,moves,maps,matches}[h]||overview)();const p=$('#plot');if(p)ro.observe(p)}
const tip=$('#tip');
const showTip=(e,x,y)=>{const t=e.target.closest?.('[data-t]');if(!t||!t.dataset.t){tip.style.display='none';return}tip.textContent=t.dataset.t;tip.style.display='block';const r=tip.getBoundingClientRect();tip.style.left=Math.max(6,Math.min(innerWidth-r.width-6,x+14))+'px';tip.style.top=(y+18+r.height>innerHeight?y-r.height-12:y+18)+'px'};
addEventListener('pointermove',e=>showTip(e,e.clientX,e.clientY));addEventListener('focusin',e=>{if(!e.target.matches(':focus-visible'))return;const r=e.target.getBoundingClientRect();showTip(e,r.left,r.bottom-10)});
addEventListener('hashchange',()=>{show();scrollTo(0,0)});
addEventListener('click',e=>{const q=s=>e.target.closest(s);let t;
  if(t=q('#mode button')){mode=t.dataset.m;try{localStorage.lastcallMode=mode}catch{}show()}
  else if(t=q('[data-cell]')){st.pair=t.dataset.cell.split(',').map(Number);document.querySelectorAll('#heat .on').forEach(x=>x.classList.remove('on'));t.classList.add('on');pair();$('#pair').scrollIntoView({behavior:matchMedia('(prefers-reduced-motion:reduce)').matches?'auto':'smooth',block:'start'})}
  else if(t=q('[data-pair]')){e.preventDefault();st.pair=t.dataset.pair.split(',').map(Number);location.hash='matchups';setTimeout(()=>$('#pair')?.scrollIntoView(),60)}
  else if(t=q('[data-mm]')){[st.m1,st.mm]=t.dataset.mm.split(',');st.m2='';st.page=0}
  else if(q('#see')){[st.m1,st.m2]=st.pair.map(String);st.mm='';st.page=0;location.hash='matches'}
  else if(q('#prev')){st.page--;matchesT()}else if(q('#next')){st.page++;matchesT()}
  else if(t=q('th button')){const w=q('table').dataset.sort,s=st[w],k=t.dataset.k;st[w]=[k,s[0]===k?-s[1]:['name','who','slot'].includes(k)?1:-1];w==='rank'?rank():movesT()}});
addEventListener('change',e=>{const v=e.target.value;switch(e.target.id){case'heatSel':st.heat=v;matchups();break;case'pa':st.pair[0]=+v;matchups();break;case'pb':st.pair[1]=+v;matchups();break;case'fsel':location.hash=link(+v);break;case'mvF':st.mf=v;movesT();break;case'mvS':st.slot=v;movesT();break;case'm1':case'm2':case'mm':st[e.target.id]=v;st.page=0;matchesT()}});
addEventListener('input',e=>{if(e.target.id==='mvQ'){st.q=e.target.value;movesT()}});
const duels=D.matches.filter(m=>m[2].length===2).length;
$('#about').textContent=`${D.matches.length.toLocaleString('en')} Brawl matches of 90 seconds at the usual difficulty (Tipsy), with drinks and hazards on: ${duels.toLocaleString('en')} one-on-one and ${(D.matches.length-duels).toLocaleString('en')} with four players, on ${D.maps.join(' and ')}, with all ${N} playable fighters. Every pair fought 8 duels, and every fighter was in 875 matches with four players, in random groups.`;
show();
}
