/* Desk pets. petSvg(kind,pose,size) gives markup (any such svg put in the page comes alive by itself);
   makePet(el,kind,size) gives {pose,come,level,look,stop,at}. look(x,y) takes -1..1. */
const PETS={
 Cat:{n:'Mochi',c:'#F6A94A',l:'#FFD08A',d:'#D9772A',b:'#FFF4E2',i:'#F8A9A6',o:'#B9621F',hz:2.6,hop:11},
 Dog:{n:'Biscuit',c:'#E6B77E',l:'#F9D9AC',d:'#BC8550',b:'#FFF6E8',i:'#9A6234',o:'#94613A',hz:3,hop:13},
 Fox:{n:'Rusty',c:'#F0763C',l:'#FFA468',d:'#C24B1C',b:'#FFF5EC',i:'#55301F',o:'#A8431A',hz:3.3,hop:12},
 Panda:{n:'Bao',c:'#F4F1EC',l:'#FFFFFF',d:'#C9C3BC',b:'#FFFFFF',i:'#6A6370',o:'#9B958F',k:'#4A4552',kl:'#6C6577',hz:1.9,hop:7},
 Penguin:{n:'Pip',c:'#53669A',l:'#7E93C6',d:'#344270',b:'#FFFFFF',i:'#344270',o:'#8496C4',hz:3.6,hop:5},
 Bunny:{n:'Clover',c:'#EFE4F0',l:'#FFFFFF',d:'#CBB3CF',b:'#FFFFFF',i:'#F7A9C0',o:'#A98BAE',hz:3.1,hop:20},
 Frog:{n:'Lily',c:'#86C851',l:'#B8E67C',d:'#579A30',b:'#F1FBD8',i:'#579A30',o:'#47832A',hz:1.6,hop:24},
 Dragon:{n:'Ember',c:'#6FC8BF',l:'#A6EBE0',d:'#3F948F',b:'#FFF1C4',i:'#F5A556',o:'#327A76',hz:2.2,hop:9}};
(function(){
'use strict';
const has=(o,k)=>Object.prototype.hasOwnProperty.call(o,k);
const NS='http://www.w3.org/2000/svg',DT=1/60,TAU=Math.PI*2,INK='#2E2222',MAXP=24;
let uid=0;
const test=()=>window.PET_TEST,still=()=>window.matchMedia&&matchMedia('(prefers-reduced-motion:reduce)').matches;
const clamp=(v,a,b)=>v<a?a:v>b?b:v,n=v=>Math.round(v*100)/100;
/* 0..1 ramps: up between a and b, and a window that rises and falls */
const ramp=(t,a,b)=>{const u=clamp((t-a)/(b-a),0,1);return u*u*(3-2*u)},win=(t,a,b,e=.15)=>ramp(t,a,a+e)*(1-ramp(t,b-e,b));
const arc=(t,a,b)=>t>a&&t<b?Math.sin(Math.PI*(t-a)/(b-a)):0;

/* ---------- drawing ---------- */
function markup(k,size){
 const p=PETS[k],u='p'+(++uid).toString(36)+(test()?'':Math.floor(Math.random()*1e6).toString(36));
 const {c,l,d,b,i,o}=p,lc=p.k||c,ll=p.kl||l,g=x=>`url(#${u}${x})`;
 const rg=(id,a,m,z,cx=.38,cy=.3)=>`<radialGradient id="${u}${id}" cx="${cx}" cy="${cy}" r=".78"><stop offset="0" stop-color="${a}"/><stop offset=".55" stop-color="${m}"/><stop offset="1" stop-color="${z}"/></radialGradient>`;
 const path=(dd,f,x='')=>`<path d="${dd}" fill="${f}" ${x}/>`,line=(dd,s,w,x='')=>`<path d="${dd}" fill="none" stroke="${s}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${x}/>`;
 const ell=(x,y,rx,ry,f,a='')=>`<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${f}" ${a}/>`;
 const G=(name,inner,x='')=>`<g data-p="${name}" ${x}>${inner}</g>`,edge=`stroke="${o}" stroke-width="1.6" stroke-linejoin="round"`;
 const rim=(dd,w=2.2)=>line(dd,'#fff',w,'opacity=".55"');
 let earL='',earR='',front='',mark='',back='',top='';
 const ear=(a,m,inner,il)=>path(a,g('h'),edge)+path(inner,i);
 if(k=='Cat'){earL=ear('M26 42Q18 8 30 9Q42 13 53 25Z',0,'M30 33Q27 18 32 17Q39 20 45 26Z');earR=ear('M94 42Q102 8 90 9Q78 13 67 25Z',0,'M90 33Q93 18 88 17Q81 20 75 26Z')}
 if(k=='Fox'){earL=ear('M24 44Q13 2 27 2Q42 8 55 25Z',0,'M27 34Q21 12 28 11Q37 15 45 25Z')+path('M20 17Q17 2 27 2Q34 3 39 7Z','#55301F');earR=ear('M96 44Q107 2 93 2Q78 8 65 25Z',0,'M93 34Q99 12 92 11Q83 15 75 25Z')+path('M100 17Q103 2 93 2Q86 3 81 7Z','#55301F')}
 if(k=='Panda'){const e=x=>`<circle cx="${x}" cy="23" r="13.5" fill="${g('k')}" stroke="${ll}" stroke-width="1.4"/><circle cx="${x}" cy="25" r="6" fill="${i}"/>`;earL=e(31);earR=e(89)}
 if(k=='Bunny'){earL=path('M38 32Q18 -16 36 -18Q53 -16 55 24Z',g('h'),edge)+path('M41 22Q30 -9 37 -10Q47 -8 48 20Z',i);earR=path('M82 32Q102 -16 84 -18Q67 -16 65 24Z',g('h'),edge)+path('M79 22Q90 -9 83 -10Q73 -8 72 20Z',i)}
 if(k=='Dog'){const dg=`fill="${g('e2')}" stroke="${o}" stroke-width="1.6"`;front=G('earL',`<path d="M35 24Q11 21 9 50Q9 70 23 68Q35 62 38 35Z" ${dg}/>`)+G('earR',`<path d="M85 24Q109 21 111 50Q111 70 97 68Q85 62 82 35Z" ${dg}/>`)}
 if(k=='Frog'){const e=x=>`<circle cx="${x}" cy="28" r="15.5" fill="${g('h')}" ${edge}/>`;earL=e(39);earR=e(81)}
 if(k=='Dragon'){earL=path('M34 33Q18 20 22 5Q40 9 49 24Z',g('e2'),`stroke="#B86D2C" stroke-width="1.4"`);earR=path('M86 33Q102 20 98 5Q80 9 71 24Z',g('e2'),`stroke="#B86D2C" stroke-width="1.4"`);back=path('M50 22L55 9L61 19L66 7L71 22Z',i)}
 if(k=='Penguin')top=line('M59 20Q53 8 63 7M60 19Q66 11 71 14',c,3.6);
 const HEAD={Cat:'M60 19C84 19 96 33 98 49L104 62L94 63C88 76 76 82 60 82C44 82 32 76 26 63L16 62L22 49C24 33 36 19 60 19Z',
  Fox:'M60 19C86 19 97 36 98 50L108 63L95 64C87 75 73 83 60 83C47 83 33 75 25 64L12 63L22 50C23 36 34 19 60 19Z',
  Dog:'M60 18C86 18 96 34 96 52C96 71 81 83 60 83C39 83 24 71 24 52C24 34 34 18 60 18Z',
  Panda:'M60 17C89 17 101 36 101 53C101 72 83 83 60 83C37 83 19 72 19 53C19 36 31 17 60 17Z',
  Penguin:'M60 17C83 17 94 34 94 54C94 74 80 86 60 86C40 86 26 74 26 54C26 34 37 17 60 17Z',
  Bunny:'M60 20C81 20 92 34 94 50C100 70 82 82 60 82C38 82 20 70 26 50C28 34 39 20 60 20Z',
  Frog:'M60 30C90 30 104 46 104 60C104 75 86 83 60 83C34 83 16 75 16 60C16 46 30 30 60 30Z',
  Dragon:'M60 19C83 19 94 34 94 50C94 56 99 62 97 68C93 79 78 83 60 83C42 83 27 79 23 68C21 62 26 56 26 50C26 34 37 19 60 19Z'}[k];
 if(k=='Cat')mark=line('M60 21V31M50 23L52 30M70 23L68 30',d,4)+ell(60,68,17,11,b);
 if(k=='Dog')mark=path('M60 20Q54 38 49 55Q40 80 60 82Q80 80 71 55Q66 38 60 20Z',b);
 if(k=='Fox')mark=path('M16 62Q38 50 60 67Q82 50 104 62L95 64C87 75 73 83 60 83C47 83 33 75 25 64Z',b);
 if(k=='Panda'){const a=(x,r)=>ell(x,54,12.5,14.5,g('k'),`transform="rotate(${r} ${x} 54)"`);mark=a(42,28)+a(78,-28)}
 if(k=='Penguin')mark=path('M60 40Q50 27 38 33Q26 42 31 60Q38 81 60 82Q82 81 89 60Q94 42 82 33Q70 27 60 40Z',g('y'));
 if(k=='Frog')mark=ell(60,72,29,10,g('y'));
 if(k=='Dragon')mark=ell(60,70,23,12,g('y'));
 const frog=k=='Frog',ey=frog?28:53,ex=frog?[39,81]:[43,77];
 const eye=(x,s)=>G(s?'eyeR':'eyeL',G(s?'openR':'openL',(frog||k=='Panda'?ell(0,0,frog?11:8.6,frog?11.5:9.4,'#fff'):'')+ell(0,0,frog?7.6:k=='Panda'?6.4:7.4,frog?8.4:k=='Panda'?7.2:9,g('v'))
   +G(s?'glR':'glL','<circle cx="2.5" cy="-3.6" r="3.1" fill="#fff"/><circle cx="-2.6" cy="3" r="1.5" fill="#fff"/><path d="M-3 6Q1 8 4 5" fill="none" stroke="#C99C8A" stroke-width="1.3" stroke-linecap="round" opacity=".7"/>'))
   +line('',k=='Panda'?'#fff':INK,3.4,`data-p="${s?'lidR':'lidL'}"`),`transform="translate(${x} ${ey})"`);
 let nose='';
 if(k=='Cat'||k=='Bunny')nose=path('M55.5 62Q60 59.5 64.5 62Q62 66.5 60 66.5Q58 66.5 55.5 62Z','#EC7F8E');
 if(k=='Dog'||k=='Panda'||k=='Fox')nose=path('M54 61.5Q60 58 66 61.5Q63 67.5 60 67.5Q57 67.5 54 61.5Z',INK)+ell(58,61.5,1.8,1,'#fff','opacity=".7"');
 if(k=='Dragon')nose=ell(54,63,1.8,1.5,d)+ell(66,63,1.8,1.5,d);
 const mouth=k=='Penguin'?path('','#6E2633','data-p="mouth"')+G('jaw',path('M52 66Q60 68 68 66Q62 72 60 72Q58 72 52 66Z','#E98B1F'))+path('M49 63Q60 56 71 63Q66 68 60 68Q54 68 49 63Z','#FFB340','stroke="#D97C12" stroke-width="1"')
  :path('','#77293A',`data-p="mouth" stroke="${INK}" stroke-width="1.8" stroke-linejoin="round"`)+ell(60,73,4.6,2.6,'#F78C9B','data-p="tongue"')+line('',INK,frog?2.8:2.3,'data-p="smile"');
 const bunt=k=='Bunny'?G('teeth',path('M57 69.5H63V75Q60 76 57 75Z','#fff',`stroke="${d}" stroke-width=".8"`)+line('M60 70V75',d,.7)):k=='Dragon'?path('M50 71L52.5 76L55 72.5Z','#fff'):'';
 const whisk=k=='Cat'?line('M21 62L33 64M23 70L34 69M99 62L87 64M97 70L86 69','#FFF1DC',1.5):'';
 const cheek=x=>ell(x,66,7,4.5,g('r'));
 let tail='';
 if(k=='Cat'||k=='Dog')tail=line('',o,13.5,'data-p="tail0"')+line('',c,10.5,'data-p="tail1"')+`<circle data-p="tip" r="5.4" fill="${k=='Cat'?d:b}"/>`;
 if(k=='Fox')tail=G('tail',path('M76 112Q92 126 108 110Q122 92 112 70Q108 84 96 90Q88 94 76 102Z',g('h'),edge)+path('M112 70Q108 82 98 89Q108 100 117 93Q119 81 112 70Z',b));
 if(k=='Panda')tail=G('tail',`<circle cx="83" cy="111" r="7" fill="${g('k')}"/>`);
 if(k=='Bunny')tail=G('tail',`<circle cx="86" cy="109" r="10.5" fill="${g('y')}" ${edge}/>`);
 if(k=='Penguin')tail=G('tail',path('M76 110L97 121L76 122Z',d));
 if(k=='Dragon')tail=G('tail',line('M74 110Q100 126 111 98',o,13)+line('M74 110Q100 126 111 98',c,10)+path('M101 100L115 80L121 103Z',g('e2'),'stroke="#B86D2C" stroke-width="1.2"'));
 const wing=s=>G(s>0?'wingR':'wingL',path(s>0?'M76 92Q96 62 118 70Q110 76 113 84Q104 82 103 92Q94 88 90 99Q84 96 76 102Z':'M44 92Q24 62 2 70Q10 76 7 84Q16 82 17 92Q26 88 30 99Q36 96 44 102Z',g('e2'),'stroke="#B86D2C" stroke-width="1.3" stroke-linejoin="round"'));
 const foot=s=>line('',o,15,`data-p="leg${s}0"`)+line('',lc,12,`data-p="leg${s}1"`)+G('foot'+s,k=='Penguin'?path('M-12 4Q-10-7 0-6Q10-7 12 4Q6 2 4 6Q0 2-4 6Q-6 2-12 4Z','#FFAE38','stroke="#D97C12" stroke-width="1.2"')
   :frog?path('M-14 3Q-14-7 0-6Q14-7 14 3Q10 8 7 3Q3 9 0 4Q-3 9-7 3Q-10 8-14 3Z',g('h'),edge):ell(0,0,11,8,g('k'),`stroke="${p.kl||o}" stroke-width="1.4"`)+line('M-3.5 6V2.5M3.5 6V2.5',p.k?'#8B8496':d,1.4));
 const arm=s=>line('',p.k?ll:o,13.6,`data-p="arm${s}0"`)+line('',lc,10.8,`data-p="arm${s}1"`)+G('hand'+s,`<circle r="7" fill="${g('k')}" stroke="${p.k?ll:o}" stroke-width="1.4"/>`+ell(0,.8,2.9,2.5,p.k?'#8B8496':b,'opacity=".9"'));
 const body=k=='Penguin'?'M60 68C82 68 90 90 90 104C90 118 76 123 60 123C44 123 30 118 30 104C30 90 38 68 60 68Z':'M60 72C77 72 86 92 86 105C86 118 74 122 60 122C46 122 34 118 34 105C34 92 43 72 60 72Z';
 return `<svg xmlns="${NS}" class="pt k-${k.toLowerCase()}" data-pet="${k}" width="${size}" height="${n(size*1.1)}" viewBox="0 -8 120 138" aria-hidden="true"><defs>`
 +rg('h',l,c,d)+rg('k',ll,lc,p.k?'#38333F':d)+rg('y','#fff',b,k=='Penguin'?'#D5DDF0':k=='Dragon'?'#F2D48C':'#EAD9C6',.45,.3)+rg('v','#6B4A43',INK,'#140E0E',.5,.8)
 +rg('e2',k=='Dog'?'#C98C58':'#FFCB80',k=='Dog'?'#9A6234':i,k=='Dog'?'#744622':'#D9772E')
 +`<radialGradient id="${u}r"><stop offset="0" stop-color="#FF6F86" stop-opacity=".65"/><stop offset="1" stop-color="#FF6F86" stop-opacity="0"/></radialGradient>`
 +`<radialGradient id="${u}s"><stop offset="0" stop-color="#000" stop-opacity=".55"/><stop offset=".65" stop-color="#000" stop-opacity=".3"/><stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>`
 +`<radialGradient id="${u}a"><stop offset=".35" stop-color="#B9A2FF" stop-opacity=".55"/><stop offset="1" stop-color="#B9A2FF" stop-opacity="0"/></radialGradient></defs>`
 +`<ellipse data-p="shadow" cx="60" cy="124" rx="38" ry="7" fill="${g('s')}"/><circle data-p="halo" cx="60" cy="66" r="66" fill="${g('a')}" opacity="0"/>`
 +G('root',(k=='Dragon'?wing(-1)+wing(1):'')+tail
  +G('torso',path(body,g('h'),edge)+ell(60,106,k=='Penguin'?21:17,k=='Penguin'?17:15,g('y'))+rim('M76 84Q83 93 83 105'))
  +foot('L')+foot('R')
  +G('head',back+G('ears',k=='Dog'?'':G('earL',earL)+G('earR',earR))+path(HEAD,g('h'),edge)+rim(frog?'M80 38Q96 45 98 58':'M73 24Q89 32 92 48')+ell(43,32,10,5.5,'#fff','opacity=".22" transform="rotate(-28 43 32)"')+top
    +G('face',G('mark',mark)+cheek(31)+cheek(89)+eye(ex[0],0)+eye(ex[1],1)+mouth+bunt+nose+whisk)+front
    +G('band',path('M24 36Q60 18 96 36L96 45Q60 28 24 45Z','#F0525F')+path('M95 38L112 30L106 41L114 49L96 45Z','#C93A48'),'opacity="0"'))
  +(frog?ell(60,84,18,11,g('y'),`data-p="throat" ${edge}`)+line('',"#F0718A",8,'data-p="lick"'):'')
  +G('glass',path('M-13-14H13L9.5 17Q0 20-9.5 17Z','#DDF2FF',`fill-opacity=".55" stroke="#7FC4EE" stroke-width="2.4" stroke-linejoin="round"`)+path('','#4DB4F5','data-p="water"')+line('M-8-9L-6 12','#fff',2.4),'opacity="0"')
  +arm('L')+arm('R'))
 +G('fx','<path opacity="0"/>'.repeat(MAXP))+'</svg>';
}

/* ---------- particles ---------- */
const FX={heart:['M0 7C-13-2-7-12 0-5C7-12 13-2 0 7Z','#FF6B90','#C93A62'],drop:['M0-9Q8 2 6 5Q4 9 0 9Q-4 9-6 5Q-8 2 0-9Z','#6CC6FF','#2479BC'],
 spark:['M0-10Q2-2 10 0Q2 2 0 10Q-2 2-10 0Q-2-2 0-10Z','#FFD34D','#C98A00'],note:['M-1 5V-8L8-10V-6L1-4.5V6Q-2 11-7 8Q-8 3-1 5Z','#A896FF','#6B57D6'],
 zed:['M-6-8H7V-5L-1 4H7V8H-7V5L1-4H-6Z','#A896FF','#6B57D6'],dust:['M-7 3Q-11-3-4-4Q-2-10 4-6Q11-7 9 0Q13 5 5 5Q0 9-7 3Z','#B9B4C2','none'],
 q:['M-6-6Q-5-12 1-12Q9-11 7-4Q6-1 2 1V4H-2V-1Q3-3 3-6Q3-9 0-8Q-2-8-2-5ZM-2 7H2V11H-2Z','#A896FF','#6B57D6'],
 flame:['M0-11Q9-1 6 6Q3 11 0 10Q-7 10-7 3Q-6-2-3 0Q-4-6 0-11Z','#FF9A33','#E5601B'],dot:['M0-4.5A4.5 4.5 0 1 1-.1-4.5Z','#fff','#8F7CF5'],
 wave:['M-3-10Q7 0-3 10','none','#A896FF'],bit:['M-3-3H3V3H-3Z','#FFD34D','none'],speed:['M-11-1.8H11V1.8H-11Z','#8E89A8','none']};

/* ---------- acting ---------- */
/* spring per part: stiffness, damping, resting value */
const SPR={x:[260,26,0],y:[520,30,0],rot:[200,17,0],sq:[380,15,0],hx:[190,17,0],hy:[210,14,0],hr:[150,14,0],
 lx:[260,26,0],ly:[260,26,0],lid:[900,55,0],open:[800,45,0],eL:[150,8,0],eR:[130,8,0],tl:[80,7,0],tt:[60,5,0],wg:[600,30,0],
 lhx:[220,20,37],lhy:[220,20,103],rhx:[220,20,83],rhy:[220,20,103],lfx:[420,30,47],lfy:[520,32,117],rfx:[420,30,73],rfy:[520,32,117],
 band:[200,28,0],halo:[40,13,0],gl:[260,30,0],gy:[150,19,106],wat:[60,16,1],throat:[300,18,0],lick:[500,30,0],breath:[900,60,0]};

/* length, frame rate, the moment used for a still picture, and what happens (t = seconds in) */
const P={
 '':{fps:30,rep:.01,f(){}},
 come:{dur:1.7,fps:60,rep:1.4,f(t,T,a){ENTER[a.k](t,T,a)}},
 poke:{dur:1.35,fps:60,rep:.45,f(t,T,a){
   T.eyes=t<.95?'squint':'happy';T.lid=t<1.15?1:0;T.open=.6*win(t,.1,.9);
   POKE[a.k](t,T,a);
   if(a.at(.35))a.emit('heart',84,26,{vx:16,vy:-26,s:1.3});if(a.at(.55))a.emit('heart',32,32,{vx:-14,vy:-24});}},
 talk:{dur:2.6,fps:30,rep:.5,f(t,T,a){
   if(a.every(.13))a.m.syl=a.rnd()<.2?0:.25+a.rnd()*.75;
   const on=win(t,.1,2.3);T.open=a.m.syl*on;T.hy+=-a.m.syl*2.4*on;T.hr+=Math.sin(t*3.3)*4*on;T.rot+=Math.sin(t*2.1)*1.6*on;
   T.eL+=a.m.syl*5;T.eR-=a.m.syl*4;
   const h=win(t,.25,2,.3);T.rhx+=17*h+Math.sin(t*8)*3*h;T.rhy+=-17*h-a.m.syl*5*h;
   if(a.at(.3)||a.at(1.5))a.emit('note',100,36,{vx:9,vy:-20});}},
 listen:{fps:24,rep:1.2,f(t,T,a){
   const v=a.level,in_=ramp(t,0,.35);
   T.rot+=(6+v*5)*in_;T.sq+=-.02-v*.07;T.hy+=2-v*3;T.hr+=4*in_;T.ly=-.1;
   T.eL+=-9*in_-v*9;T.eR+=9*in_+v*11;T.open=v>.5?.2:0;T.wide=1+v*.12;T.wg=v*12;
   T.rhx=a.k=='Frog'?106:104;T.rhy=a.k=='Frog'?66:54-v*4;
   if(a.every(v>.25?.25:.55,.2))a.emit('wave',112,40,{vx:12+v*18,s:1+v*.7,life:.8});}},
 think:{fps:30,rep:1.9,f(t,T,a){
   const c=(t%5.2);T.hr+=-10+(c>2.6?17:0);T.lx=c>2.6?-.8:.85;T.ly=-.9;T.smile=.25;T.eL+=c>2.6?8:-5;T.eR+=c>2.6?-10:4;
   T.rhx=70;T.rhy=80+(a.every(.01)&&Math.sin(t*9)>.3&&c<1.4?-3:0);T.rfy+=-4*Math.max(0,Math.sin(t*8))*win(c,1,2.4);
   for(let j=0;j<3;j++)if(a.every(1.8,.15+j*.22))a.emit('dot',92+j*9,30-j*10,{s:.7+j*.3,life:1.3,vy:-3,fade:1});}},
 yay:{dur:2.3,fps:60,rep:.75,f(t,T,a){
   T.eyes='happy';T.lid=win(t,.25,1.95,.05);T.open=.85*win(t,.25,1.8,.1);T.smile=1.4;
   const up=win(t,.28,1.8,.12),w=Math.sin(t*15)*4*up;
   T.lhx+=-28*up+w;T.lhy+=-50*up;T.rhx+=28*up+w;T.rhy+=-50*up;
   YAY[a.k](t,T,a);
   if(a.at(.45)){for(let j=0;j<8;j++){const g=j/8*TAU;a.emit(j%2?'spark':'bit',60+Math.cos(g)*46,48+Math.sin(g)*38,{vx:Math.cos(g)*40,vy:Math.sin(g)*32-12,g:60,s:j%2?1:1.2,life:.95,spin:200})}}
   if(a.at(1.05))a.emit('heart',60,6,{vy:-12,s:1.3});}},
 run:{dur:6.5,fps:30,rep:1.11,f(t,T,a){
   const go=win(t,.25,6,.35),hz=a.p.hz,ph=t*hz*TAU/1.15,s=Math.sin(ph),h=a.p.hop*.45;
   T.sq+=win(t,0,.3,.12)*.14;T.band=ramp(t,.05,.25)*(1-ramp(t,6.2,6.5));
   T.y+=-Math.abs(s)*h*go;T.sq+=(Math.abs(s)<.45?.07:-.035)*go;T.rot+=5*go+(a.k=='Penguin'||a.k=='Panda'?s*7:s*1.5)*go;T.hr-=3*go;
   T.lfy-=Math.max(0,s)*18*go;T.rfy-=Math.max(0,-s)*18*go;T.lfx+=(Math.cos(ph)*7-4)*go;T.rfx-=(Math.cos(ph)*7-4)*go;T.x+=Math.sin(ph/2)*5*go;
      if(a.every(.21,.1)&&go>.6)a.emit('speed',14,48+a.rnd()*50,{vx:-52,s:.8+a.rnd()*.5,life:.34,fade:1});
   T.lhx+=(-6-s*5)*go;T.lhy+=(-13-s*13)*go;T.rhx+=(6-s*5)*go;T.rhy+=(-13+s*13)*go;
   T.eL+=14*go;T.eR+=14*go;T.tl+=20*go+s*10*go;T.wg=s*34*go;if(a.k=='Frog'||a.k=='Bunny'){T.lfy=117+(Math.abs(s)>.5?3:0)*go;T.rfy=T.lfy;T.y*=1.8}
   if(a.k=='Dragon'){T.y=-12*go+Math.sin(t*6)*3*go;T.wg=Math.sin(t*22)*32*go}
   T.open=.3*go;T.lx=.5*go;
   if(a.every(.34)&&go>.6)a.emit('dust',34,120,{vx:-40-a.rnd()*20,vy:-6-a.rnd()*8,s:.6+a.rnd()*.4,life:.5,grow:1});
   if(a.every(.8,.5)&&go>.6)a.emit('drop',94,30,{vx:20,vy:-14,g:70,s:.8,life:.7});
   if(t>5.9){T.eyes='happy';T.lid=1;T.open=.5*win(t,5.9,6.5)}}},
 water:{dur:7.6,fps:30,rep:2,hold:1,f(t,T,a){
   const c=(t-.7)%2.3,n_=Math.floor((t-.7)/2.3),on=t>.7&&n_<3,sip=on?win(c,.15,1.5,.35):0,ah=on?win(c,1.55,2.15,.15):0;
   T.gl=ramp(t,0,.2);T.gy=106-30*sip;T.wat=t<.7?1:clamp(1-(Math.min(n_,2)+ramp(c,.5,1.4))*.3,.1,1);if(t>7.2)T.wat=.1;
   T.hr+=-7*sip;T.hy+=-2*sip+2*ah;T.sq+=ah*.05-sip*.02;T.rot-=sip*3;
   T.eyes=sip>.4||ah>.2||t>7?(ah>.2||t>7?'happy':'sleep'):'open';T.lid=sip>.4||ah>.2||t>7?1:0;T.ly=sip<.3&&t<7?.8:0;T.open=ah*.7;
   const gy=a.v('gy'),ga=ramp(t,0,.2);
   T.lhx=47;T.lhy=gy+4;T.rhx=73;T.rhy=gy+4;
   if(on&&sip>.9&&a.every(.34))a.emit('bit',67,gy+2,{vy:-10,s:.5,life:.4,c:'#CDEBFF'});
   if(a.at(2.35)||a.at(4.65)||a.at(6.95))a.emit('spark',98,34,{vy:-10});
   if(a.at(2.3)||a.at(4.6))a.emit('drop',24,44,{vy:-18,g:50,life:.8});}},
 stretch:{dur:7,fps:30,rep:1.3,f(t,T,a){
   const c=t%3.2,k2=Math.floor(t/3.2),on=t<6.4,u=on?win(c,.45,2.4,.55):0,pre=on?win(c,0,.55,.25):0,side=on?win(c,1.1,2.2,.45)*(k2?-1:1):0;
   T.sq+=pre*.1-u*.13;T.y-=u*3;T.rot+=side*11;T.hr+=side*5;T.hy+=pre*3-u*2;
   T.lhx+=-29*u+side*13;T.lhy+=-66*u;T.rhx+=29*u+side*13;T.rhy+=-66*u;T.lfy-=u*2;T.rfy-=u*2;
   T.eyes='sleep';T.lid=u>.5?1:0;T.open=win(c,.8,1.9,.4)*(k2?0:.95)*(on?1:0);T.eL+=u*16;T.eR-=u*16;T.tl+=u*26;T.wg=u*30;
   const sh=win(c,2.55,3.05,.12)*(on?1:0);T.rot+=Math.sin(t*38)*5*sh;T.eL+=Math.sin(t*38)*12*sh;
   if(a.at(1.4)||a.at(4.6)){a.emit('spark',12,26,{vy:-8});a.emit('spark',108,22,{vy:-8})}
   if(t>6.4){T.eyes='happy';T.lid=1;T.smile=1.4}}},
 calm:{fps:20,rep:3.2,f(t,T,a){
   const s=ramp(t,0,.8),br=.5-.5*Math.cos(Math.max(0,t-.6)*TAU/7);
   T.y+=(-5-br*7)*s;T.halo=.35+br*.65;T.sq+=(.03-br*.06)*s;T.hy+=(1-br*2.5)*s;T.hr*=.2;T.lx=0;T.ly=0;
   T.lfx=60+17*s;T.lfy=117;T.rfx=60-17*s;T.rfy=119;T.cross=1;
   T.lhx=28;T.lhy=103-br*2;T.rhx=92;T.rhy=103-br*2;T.eyes='sleep';T.lid=t>.25?1:0;T.smile=1.2;T.eL-=4;T.eR+=4;T.tl=Math.sin(t*.9)*12;T.wg=Math.sin(t*.9)*8;
   if(a.every(2.4,1.2))a.emit('spark',a.rnd()<.5?12:106,30+a.rnd()*30,{vy:-9,s:.7,life:2});}},
 ask:{dur:5.5,fps:30,rep:1,hold:1,f(t,T,a){
   const s=ramp(t,0,.25),nod=win(t,2.6,3.6,.3);
   T.hr+=(13-nod*24)*s;T.hx+=2*s;T.rot+=(4-nod*8)*s;T.eL+=-16*s+nod*28;T.eR+=2*s;T.wide=1+.1*s;T.ly=-.25;
   T.rhx=a.k=='Frog'?98:96;T.rhy=74-Math.sin(t*7)*4*win(t,.3,2);T.smile=.4;T.open=.22*win(t,.2,1.6);T.sq-=.03*arc(t,0,.5);
   if(a.at(.15)||a.at(3.8))a.emit('q',101,26,{vy:-2,s:1.5,life:2.6,wob:14});}},
 sleep:{fps:15,rep:4.2,f(t,T,a){
   const s=ramp(t,.6,2),yawn=win(t,.1,1.3,.4),br=Math.sin(t*1.5),nodoff=arc(t,1.7,2.6);
   T.open=yawn*.9;T.lhx-=18*yawn;T.lhy-=34*yawn;T.rhx+=18*yawn;T.rhy-=34*yawn;T.sq+=-.07*yawn+(.09+br*.025)*s;
   T.eyes='sleep';T.lid=t>.25?1:0;T.hr+=(11+br*2)*s+nodoff*8;T.hy+=(8+br*1.6)*s+nodoff*5;T.rot+=2*s;T.smile=.6;T.lx=0;T.ly=0;
   T.eL-=22*s;T.eR+=18*s;T.tl=-14*s;T.wg=-12*s;T.lhx+=7*s;T.rhx-=7*s;T.lhy+=3*s;T.rhy+=3*s;
   if(t>2&&a.every(1.15))a.emit('zed',90,30,{vx:11,vy:-19,s:.7,life:2.4,grow:.8});}}};

/* how each one arrives */
const hopper=(t,T,a,list,x0,h)=>{let prev=0,px=x0;for(const [s,e,x1,hh] of list){
  if(t>=prev&&t<s){T.x=px;T.sq+=.16*ramp(t,prev,s)} /* gather */
  if(t>=s&&t<e){const u=(t-s)/(e-s);T.x=px+(x1-px)*u;T.y=-4*u*(1-u)*hh;T.sq+=-.12*Math.abs(1-2*u);T.lfy-=6*Math.sin(u*Math.PI);T.rfy-=6*Math.sin(u*Math.PI);T.eL+=(u<.5?-18:22);T.eR+=(u<.5?18:-22)}
  if(a.at(e))a.land(hh/h);prev=e;px=x1}
 if(t>=prev)T.x=px};
const wave=(t,T,s)=>{const w=win(t,s,s+.65,.18);T.rhx+=26*w+Math.sin(t*22)*7*w;T.rhy-=44*w};
const ENTER={
 Cat(t,T,a){ /* slinks low, stops, wiggles, pounces */
  if(t<.75){const u=ramp(t,0,.75);T.x=-135+85*u;T.sq+=.15;T.y=Math.abs(Math.sin(t*13))*-2;T.hy+=8;T.lfy-=Math.max(0,Math.sin(t*16))*8;T.rfy-=Math.max(0,-Math.sin(t*16))*8;T.tl=-30;T.eL-=8;T.eR+=8;T.lid=.3}
  else if(t<1.02){T.x=-50;T.sq+=.2;T.rot=Math.sin(t*34)*5;T.hy+=8;T.wide=1.15;T.tl=Math.sin(t*26)*28;T.lx=.9}
  else if(t<1.35){const u=(t-1.02)/.33;T.x=-50+50*u;T.y=-4*u*(1-u)*24;T.sq-=.13;T.rot=10-20*u;T.lhy-=18;T.rhy-=18;T.lhx-=6;T.rhx+=6;T.tl=34}
  else{T.eyes='happy';T.lid=t<1.65?1:0;T.tl=18}
  if(a.at(1.35))a.land(1)},
 Dog(t,T,a){ /* gallops in too fast, skids past, scrambles back */
  const s=Math.sin(t*19);
  if(t<.75){T.x=-140+158*(t/.75);T.y=-Math.abs(s)*13;T.rot=9+s*4;T.lfy-=Math.max(0,s)*12;T.rfy-=Math.max(0,-s)*12;T.eL-=26;T.eR+=26;T.open=.8;T.lhx+=s*9;T.rhx+=s*9;if(a.every(.17))a.emit('dust',T.x+40,120,{vx:-30,vy:-9,s:.7,life:.45,grow:1})}
  else if(t<1.05){T.x=18;T.rot=-14;T.sq+=.1;T.eyes='squint';T.lid=1;T.lfx+=9;T.rfx+=9;T.eL+=24;T.eR+=24}
  else{T.x=18*(1-ramp(t,1.1,1.4));T.y=-arc(t,1.1,1.4)*9;T.open=.7;T.hr=arc(t,1.3,1.7)*9}
  T.tl=Math.sin(t*30)*30;if(a.at(.77))a.land(.8);if(a.at(.8))for(let j=0;j<3;j++)a.emit('dust',72+j*10,121,{vx:30+j*18,vy:-10-j*6,life:.6,grow:1});if(a.at(1.4))a.land(.5)},
 Fox(t,T,a){ /* two darts with a sharp look between, then a high dive */
  if(t<.22){T.x=-140+75*ramp(t,0,.22);T.rot=16;T.sq-=.08;T.tl=36}
  else if(t<.62){T.x=-65;T.lx=t<.42?1:-1;T.hr=t<.42?11:-11;T.eL-=14;T.eR+=14;T.wide=1.12;T.sq+=.05}
  else if(t<.8){T.x=-65+35*ramp(t,.62,.8);T.rot=16;T.sq+=.08;T.tl=36}
  else if(t<1.3){const u=(t-.85)/.45,v=clamp(u,0,1);T.x=-30+30*v;T.y=-4*v*(1-v)*27;T.sq+=u<0?.18:-.1;T.rot=u<0?0:-24+52*v;T.lhy-=v>.5?0:20;T.rhy-=v>.5?0:20;T.tl=40-70*v}
  else{T.tl=-10+arc(t,1.3,1.7)*30;T.eyes='happy';T.lid=t<1.6?1:0}
  if(a.at(.24)||a.at(.8))a.emit('dust',T.x+40,120,{vx:-26,vy:-8,s:.8,life:.5,grow:1});if(a.at(1.3))a.land(1)},
 Panda(t,T,a){ /* one slow heavy roll, sits up, dusts himself */
  if(t<1){const u=t/1;T.x=-130*(1-u*u*(2-u));T.spin=-360*(1-ramp(t,0,1));T.sq+=.04;T.y=-arc((t*2)%1,0,1)*5;T.lhx+=10;T.rhx-=10;T.lfy-=9;T.rfy-=9;T.eyes='happy';T.lid=1;if(a.every(.25))a.emit('dust',T.x+52,121,{vx:-18,vy:-7,s:.9,life:.55,grow:1})}
  else{T.sq+=arc(t,1,1.3)*.06;T.hr=Math.sin((t-1)*17)*9*win(t,1.05,1.55);T.eyes='sleep';T.lid=t<1.4?1:0}
  if(a.at(1.02))a.land(1.5)},
 Penguin(t,T,a){ /* slides in on his belly, pops up, waddles */
  if(t<.85){const u=1-Math.pow(1-t/.85,2.2);T.x=-150+150*u;T.rot=24;T.sq+=.2;T.hy+=9;T.hr-=12;T.lhx-=17;T.lhy-=13;T.rhx+=17;T.rhy-=13;T.lfx-=10;T.rfx-=4;T.lfy-=7;T.rfy-=2;T.open=.7;T.eyes='happy';T.lid=1;if(a.every(.12))a.emit('drop',T.x+22,116,{vx:-30,vy:-26,g:90,s:.55,life:.4})}
  else{const w=win(t,1.05,1.65,.12);T.y=-arc(t,.85,1.1)*14;T.rot=Math.sin((t-1.05)*19)*11*w;T.lhx-=9*w;T.rhx+=9*w;T.lhy-=7*w;T.rhy-=7*w;T.lfy-=Math.max(0,Math.sin(t*19))*6*w;T.rfy-=Math.max(0,-Math.sin(t*19))*6*w}
  if(a.at(1.1))a.land(.9)},
 Bunny(t,T,a){ /* three quick boings, smaller each, then a nose twitch */
  hopper(t,T,a,[[.1,.45,-86,22],[.53,.86,-40,19],[.95,1.28,0,15]],-140,22);
  if(t>1.3){T.hy+=Math.sin(t*40)*1.2*win(t,1.35,1.7);T.eL+=arc(t,1.4,1.7)*-20}},
 Frog(t,T,a){ /* a long crouch, one huge leap, a flat splat, a ribbit */
  if(t<.42){T.x=-118;T.sq+=.22*ramp(t,.05,.4);T.lfx-=8;T.rfx+=8;T.wide=1.1}
  else if(t<1){const u=(t-.42)/.58;T.x=-118*(1-u);T.y=-4*u*(1-u)*30;T.sq-=.17*Math.abs(1-1.6*u);T.lfy+=8;T.rfy+=8;T.lfx+=u<.6?4:-10;T.rfx-=u<.6?4:-10;T.lhx-=16;T.rhx+=16;T.lhy-=22;T.rhy-=22}
  else{T.sq+=win(t,1,1.15,.05)*.24;T.throat=Math.max(0,Math.sin((t-1.25)*14))*win(t,1.25,1.7);T.eyes='happy';T.lid=t>1.25&&t<1.65?1:0}
  if(a.at(1))a.land(1.4)},
 Dragon(t,T,a){ /* flaps down from above-left, hovers, plops */
  const u=ramp(t,0,1.15);
  T.wg=Math.sin(t*23)*34*(1-ramp(t,1.2,1.5));
  if(t<1.2){T.x=-135*(1-u);T.y=-23-8*Math.sin(u*Math.PI)+Math.sin(t*23-1)*-4;T.rot=14*(1-u)-4;T.lfy+=3;T.rfy+=3;T.lhy-=6;T.rhy-=6;T.tl=Math.sin(t*9)*16}
  else if(t<1.32)T.y=-23*(1-(t-1.2)/.12);
  else{T.open=.6*win(t,1.45,1.8)}
  if(a.at(1.32))a.land(1);if(a.at(1.5))a.emit('flame',76,66,{vx:30,vy:-8,s:1.2,life:.5,rot:80})}};

/* each one celebrates its own way */
const jump=(t,T,a,s,e,h)=>{T.sq+=.2*win(t,s-.25,s,.1);const u=(t-s)/(e-s);if(u>0&&u<1){T.y-=4*u*(1-u)*h;T.sq-=.12*Math.abs(1-2*u);T.lfy-=5*arc(u,0,1);T.rfy-=5*arc(u,0,1)}if(a.at(e))a.land(h/22)};
const YAY={
 Cat(t,T,a){jump(t,T,a,.3,.85,25);jump(t,T,a,1.15,1.55,15);T.rot+=Math.sin(t*9)*9*win(t,.3,1.9);T.tl+=Math.sin(t*9-1.5)*32},
 Dog(t,T,a){const w=win(t,.15,1.9);jump(t,T,a,.3,.65,14);jump(t,T,a,.8,1.15,14);jump(t,T,a,1.3,1.65,14);T.rot+=Math.sin(t*18)*8*w;T.tl=Math.sin(t*36)*34*w;T.eL+=Math.sin(t*18)*24*w;T.eR+=Math.sin(t*18)*24*w},
 Fox(t,T,a){jump(t,T,a,.3,1.05,27);T.spin=360*ramp(t,.36,.98);T.tl+=Math.sin(t*12)*25*win(t,.3,2);jump(t,T,a,1.35,1.7,11)},
 Panda(t,T,a){const w=win(t,.2,2,.2);T.rot+=Math.sin(t*7.5)*15*w;T.sq+=Math.abs(Math.cos(t*7.5))*.09*w;T.lfy-=Math.max(0,Math.sin(t*7.5))*10*w;T.rfy-=Math.max(0,-Math.sin(t*7.5))*10*w;for(const s of[.5,.92,1.34])if(a.at(s))a.land(.35)},
 Penguin(t,T,a){const w=win(t,.25,1.9),s=Math.sin(t*12);T.rot+=s*13*w;T.y-=Math.abs(s)*7*w;T.lfy-=Math.max(0,s)*9*w;T.rfy-=Math.max(0,-s)*9*w;T.wg=s*20;T.lhy+=18*w*(s>0?1:0);T.rhy+=18*w*(s<0?1:0)},
 Bunny(t,T,a){jump(t,T,a,.3,.9,22);jump(t,T,a,1.15,1.65,16);T.rot+=arc(t,.35,.85)*24-arc(t,1.2,1.6)*20;T.lfx+=arc(t,.35,.9)*12;T.eL+=arc(t,.3,.9)*-30;T.eR+=arc(t,.3,.9)*30},
 Frog(t,T,a){jump(t,T,a,.35,1,29);T.lfy+=arc(t,.35,1)*11;T.rfy+=arc(t,.35,1)*11;T.throat=Math.max(0,Math.sin((t-1.15)*13))*win(t,1.1,2)},
 Dragon(t,T,a){const w=win(t,.2,1.9,.3);T.y-=w*17+Math.sin(t*11)*4*w;T.wg=Math.sin(t*24)*36*w;T.spin=Math.sin(t*TAU/1.7)*16*w;T.x+=Math.sin(t*3.7)*9*w;if(a.every(.11)&&t>.9&&t<1.4)a.emit('flame',a.v('x')+70,52+a.v('y'),{vx:40+a.rnd()*20,vy:-22,s:.7+a.rnd()*.7,life:.45,rot:65})}};

/* and takes a poke its own way */
const POKE={
 Cat(t,T,a){const s=win(t,.05,.8,.08);T.sq+=arc(t,0,.14)*.2-s*.15;T.y-=arc(t,.1,.5)*19;T.eL-=30*s;T.eR+=30*s;T.tl=40*s+Math.sin(t*40)*8*s;T.lfx+=3*s;T.lhy+=5*s;if(a.at(.5))a.land(.7)},
 Dog(t,T,a){T.sq+=arc(t,0,.18)*.22;T.spin=360*ramp(t,.2,.85);T.y-=arc(t,.2,.85)*16;T.tl=Math.sin(t*34)*30;if(a.at(.85))a.land(.9)},
 Fox(t,T,a){T.sq+=arc(t,0,.12)*.22;T.x+=24*win(t,.12,.95,.18);T.y-=arc(t,.12,.45)*20+arc(t,.8,1.1)*12;T.rot+=13*win(t,.15,.9);T.lx=-1*win(t,.3,1);T.tl=30*win(t,.2,.9);if(a.at(.45)||a.at(1.1))a.land(.5)},
 Panda(t,T,a){T.rot+=Math.sin(t*9)*30*Math.exp(-t*1.9);T.sq+=arc(t,0,.2)*.12;T.lhx-=16*win(t,.05,.7);T.rhx+=16*win(t,.05,.7);T.lhy-=18*win(t,.05,.7);T.rhy-=18*win(t,.05,.7);T.lfy-=Math.max(0,Math.sin(t*9))*12*Math.exp(-t*2)},
 Penguin(t,T,a){const s=Math.sin(t*20)*Math.exp(-t*2.4);T.rot+=s*24;T.wg=s*30;const f=win(t,.05,.85);T.lhx-=20*f;T.rhx+=20*f;T.lhy-=12*f+s*26;T.rhy-=12*f-s*26;T.sq+=arc(t,0,.15)*.18},
 Bunny(t,T,a){T.sq+=arc(t,0,.14)*.18;T.y-=arc(t,.1,.42)*17;if(t>.45&&t<1)T.rfy-=Math.max(0,Math.sin((t-.45)*34))*12;T.eL+=28*win(t,.4,1);T.eR+=-6;if(a.at(.42))a.land(.8);for(const s of[.55,.73,.92])if(a.at(s)){a.land(.2);a.emit('dust',84,121,{vx:24,vy:-6,s:.5,life:.35,grow:1})}},
 Frog(t,T,a){T.sq+=win(t,0,.45,.08)*.3;T.lfx-=9*win(t,0,.5);T.rfx+=9*win(t,0,.5);T.lick=win(t,.45,1,.12);T.y-=arc(t,.45,.7)*9},
 Dragon(t,T,a){T.sq+=arc(t,0,.3)*-.14+arc(t,.3,.55)*.2;T.hr-=12*arc(t,0,.35);T.x-=12*win(t,.35,.9,.08);T.wg=Math.sin(t*26)*30*win(t,.3,1);T.open=.9*win(t,.3,.8,.06);
   if(a.every(.06)&&t>.32&&t<.7)a.emit('flame',a.v('x')+66,68,{vx:55+a.rnd()*30,vy:-10+a.rnd()*24,s:.8+a.rnd()*.8,life:.4,rot:95})}};

/* ---------- the rig ---------- */
function Rig(kind,svg){
 const k=has(PETS,kind)?kind:'Cat',p=PETS[k],parts={},S={},rigs=this;
 let pose='',pt=0,prevT=0,queued=null,time=0,raf=0,timer=0,last=0,acc=0,seed=0,level=0,levelNow=0,lookT=[0,0],looking=0,dead=false;
 const m={syl:0},fx=[];let life;
 const rnd=()=>{seed=(seed+0x6D2B79F5)|0;let t=Math.imul(seed^seed>>>15,1|seed);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296};
 function bind(s){svg=s;s.querySelectorAll('[data-p]').forEach(e=>parts[e.getAttribute('data-p')]=e);parts.pool=parts.fx.children}
 function reset(){seed=test()?k.length*977+7:(Math.random()*2e9)|0;for(const q in SPR)S[q]={x:SPR[q][2],v:0};time=0;fx.length=0;
  life={blink:1+rnd()*2,bk:-9,dbl:0,glance:1.5,gx:0,gy:0,shift:3,side:0,fid:3+rnd()*4,fk:-9,kind:0,ph:0,rate:1.6,rt:1.6}}
 function emit(type,x,y,o){if(fx.length>=MAXP)fx.shift();fx.push(Object.assign({type,x,y,vx:0,vy:0,g:0,s:1,life:1.2,age:0,rot:0,spin:0},o))}
 const ctx={k,p,m,rnd,emit,v:q=>S[q].x,level:0,
  at:s=>prevT<s&&pt>=s,
  every:(per,off=0)=>pt>=off&&Math.floor((pt-off)/per)!==Math.floor((prevT-off)/per),
  land:f=>{S.sq.v+=2.6*f;S.hy.v+=40*f;S.eL.v+=170*f;S.eR.v-=150*f;S.tl.v+=90*f;if(f>.45)for(const d of[-1,1])emit('dust',60+S.x.x+d*24,121,{vx:d*(22+rnd()*20)*f,vy:-4-rnd()*9,s:.4+f*.28,life:.5,grow:1})}};

 /* one fixed step of life and acting */
 function step(){
  time+=DT;prevT=pt;pt+=DT;
  let def=P[pose];
  if(def.dur&&pt>=def.dur){
   if(queued!==null){const q=queued;queued=null;start(q);def=P[pose]}
   else if(!def.hold){start('');def=P[pose]}}
  const T={eyes:'open',smile:1,wide:1,spin:0,cross:0};for(const q in SPR)T[q]=SPR[q][2];
  const L=life,asleep=pose=='sleep',quiet=pose=='calm'||asleep;
  /* breathing that never keeps one tempo */
  if(rnd()<DT/3)L.rt=1.25+rnd()*.9;L.rate+=(L.rt-L.rate)*DT;L.ph+=DT*L.rate*1.6;
  const br=Math.sin(L.ph);
  if(!quiet){T.sq+=br*.016;T.hy+=Math.sin(L.ph-.8)*.9;T.lhy+=br*.8;T.rhy+=br*.8}
  /* uneven blinks, sometimes two */
  if(time>L.blink){L.bk=time;L.blink=time+(L.dbl?.24:1.6+rnd()*4.2);L.dbl=!L.dbl&&rnd()<.2}
  if(time-L.bk<.11)T.lid=1;
  /* glances: eyes first, the head follows */
  if(time>L.glance){L.glance=time+.9+rnd()*3.2;const c=rnd()<.45;L.gx=c?0:(rnd()-.5)*1.7;L.gy=c?0:(rnd()-.45)*1.2}
  if(time>L.shift){L.shift=time+4+rnd()*6;L.side=rnd()<.3?0:(rnd()-.5)*2}
  T.lx=looking>0?lookT[0]:L.gx;T.ly=looking>0?lookT[1]:L.gy;looking-=DT;
  if(!quiet){T.x+=L.side*2.6;T.rot+=L.side*2.2;T.hr-=L.side*3.5}
  /* little things only this animal does */
  if(!pose){
   if(time>L.fid){L.fk=time;L.fid=time+5+rnd()*8;L.kind=Math.floor(rnd()*3)}
   const f=time-L.fk;if(f<1.6)FIDGET(f,T,L.kind)}
  ctx.level=levelNow;def.f(pt,T,ctx);
  if(level&&pose!='listen'){T.sq-=levelNow*.05;T.eL-=levelNow*10;T.eR+=levelNow*10}
  levelNow+=(level-levelNow)*(level>levelNow?.4:.12);
  /* the head and face turn toward where it looks */
  T.hx+=T.lx*2.6;T.hy+=T.ly*1.8;T.hr+=T.lx*2;
  /* loose parts trail behind the body */
  const vy=S.y.v+S.hy.v,vx=S.x.v+S.hx.v+S.rot.v*.8;
  T.eL+=clamp(vy*.13-vx*.09,-32,32);T.eR+=clamp(-vy*.13-vx*.09,-32,32);T.tl+=clamp(vy*.14+vx*.1,-30,30);T.tt=S.tl.x*1.15+clamp(vy*.1,-20,20);
  if(!quiet)T.tl+=Math.sin(L.ph*1.7)*7+(k=='Dog'&&!pose?Math.sin(time*13)*14*(Math.sin(time*.7)>.2):0);
  if(k=='Dragon'&&!T.wg)T.wg=br*7;
  for(const q in SPR){const s=S[q],c=SPR[q];s.v+=((T[q]-s.x)*c[0]-s.v*c[1])*DT;s.x+=s.v*DT}
  m.eyes=T.eyes;m.smile=T.smile;m.wide=T.wide;m.cross=T.cross;
  /* spin is followed directly, the short way round, so it never unwinds */
  if(m.spin===undefined)m.spin=0;let d=(T.spin-m.spin)%360;if(d>180)d-=360;if(d<-180)d+=360;m.spin+=d*.45;
  for(let j=fx.length;j--;){const q=fx[j];q.age+=DT;if(q.age>=q.life){fx.splice(j,1);continue}q.vy+=q.g*DT;q.x+=q.vx*DT;q.y+=q.vy*DT}
 }
 function FIDGET(f,T,v){
  if(v==2){T.eyes='happy';T.lid=win(f,.1,1.1,.05);T.hr+=10*win(f,0,1.3,.25);T.smile=1.4;return}
  const w=win(f,0,1.4,.2),j=Math.sin(f*22);
  if(v==1){T.eL+=j*22*win(f,0,.6,.1);T.eR+=Math.sin(f*19)*16*win(f,.5,1,.1);return}
  if(k=='Cat'){T.rhx-=15*w;T.rhy-=33*w+j*2*w;T.hr+=9*w;T.hy+=3*w;T.lid=w>.6?1:T.lid;T.eyes='happy';T.open=Math.max(0,Math.sin(f*13))*.35*w}
  if(k=='Dog'){T.open=(.55+Math.sin(f*24)*.2)*w;T.hy+=Math.sin(f*24)*.8*w;T.tl+=Math.sin(f*28)*24*w}
  if(k=='Fox'){T.tl+=Math.sin(f*5)*38*w;T.lx=Math.sin(f*4)*w;T.sq+=.05*w}
  if(k=='Panda'){T.rhx-=14*w;T.rhy-=30*w;T.open=Math.max(0,Math.sin(f*16))*.4*w;T.eyes='happy';T.lid=w>.6?1:0}
  if(k=='Penguin'){T.rot+=Math.sin(f*10)*9*w;T.lfy-=Math.max(0,Math.sin(f*10))*6*w;T.rfy-=Math.max(0,-Math.sin(f*10))*6*w;T.lhx-=8*w;T.rhx+=8*w}
  if(k=='Bunny'){T.hy+=j*1.3*w;T.lhx+=12*w;T.lhy-=24*w;T.rhx-=12*w;T.rhy-=24*w+j*3*w}
  if(k=='Frog')T.throat=Math.max(0,Math.sin(f*11))*w;
  if(k=='Dragon'){T.wg+=Math.sin(f*19)*30*w;T.y-=4*w;if(prevT!==pt&&f>.5&&f<.5+DT*1.5)for(const d of[52,68])emit('dust',d,62,{vx:(d-60)*1.4,vy:-12,s:.5,life:.8,grow:1})}
 }

 function set(e,a,v){if(!e)return;const c=e._c||(e._c={});if(c[a]!==v){c[a]=v;e.setAttribute(a,v)}}
 const tf=(q,v)=>set(parts[q],'transform',v),op=(q,v)=>set(parts[q],'opacity',v<.02?0:n(Math.min(1,v)));
 function draw(){
  const V=q=>S[q].x,x=V('x'),y=V('y'),sq=clamp(V('sq'),-.3,.34),hx=V('hx'),hy=V('hy'),hr=V('hr'),spin=m.spin||0;
  const air=clamp(-y/34,0,1),lift=(1-Math.cos(spin*Math.PI/180))*18; /* a roll never goes through the floor */
  tf('shadow',`translate(${n(60+x)} 124) scale(${n((1+Math.max(0,sq))*(1-air*.45))} ${n(1-air*.4)}) translate(-60 -124)`);op('shadow',1-air*.45);
  tf('halo',`translate(0 ${n(y*.5)})`);op('halo',V('halo'));
  tf('root',`translate(${n(x)} ${n(y-lift)}) rotate(${n(spin)} 60 82) rotate(${n(V('rot'))} 60 122) translate(60 122) scale(${n(1+sq*.85)} ${n(1-sq)}) translate(-60 -122)`);
  const head=`translate(${n(hx)} ${n(hy)}) rotate(${n(hr)} 60 80)`;tf('head',head);
  const lx=clamp(V('lx'),-1,1),ly=clamp(V('ly'),-1,1);
  tf('face',`translate(${n(lx*3)} ${n(ly*2.2)})`);tf('mark',`translate(${n(-lx*1.3)} ${n(-ly)})`);tf('ears',`translate(${n(-lx*2)} ${n(-ly*1.4)})`);
  const eb={Cat:[40,32,80,32],Fox:[40,32,80,32],Dog:[36,27,84,27],Panda:[36,30,84,30],Bunny:[47,27,73,27],Frog:[42,40,78,40],Dragon:[42,29,78,29]}[k];
  if(eb){const am=k=='Bunny'?1.1:k=='Dog'?1:k=='Frog'?.1:.6;tf('earL',`rotate(${n(V('eL')*am)} ${eb[0]} ${eb[1]})`);tf('earR',`rotate(${n(V('eR')*am)} ${eb[2]} ${eb[3]})`)}
  /* eyes */
  const lid=clamp(V('lid'),0,1),mode=lid>.5?(m.eyes=='open'?'sleep':m.eyes):'open';
  for(const s of['L','R']){
   const shut=mode!='open',w=m.wide||1;
   set(parts['open'+s],'transform',shut?'scale(0)':`scale(${n(w)} ${n(w*Math.max(.12,1-lid*1.7))})`);
   set(parts['gl'+s],'transform',`translate(${n(-lx*1.1)} ${n(-ly*.9)})`);
   const f=s=='L'?1:-1;
   set(parts['lid'+s],'d',!shut?'':mode=='happy'?'M-7 2.5Q0-7 7 2.5':mode=='squint'?`M${-6*f} -5.5L${5*f} 0L${-6*f} 5.5`:'M-7-1Q0 6 7-1');
  }
  /* mouth */
  const o=clamp(V('open'),0,1),sm=m.smile===undefined?1:m.smile,fr=k=='Frog';
  if(k=='Penguin'){tf('jaw',`translate(0 ${n(o*7)})`);set(parts.mouth,'d',o>.08?`M52 65Q60 ${n(68+o*14)} 68 65Z`:'')}
  else{const my=fr?64:67.5,w=fr?16+o*4:6+o*3.5;
   set(parts.mouth,'d',o>.08?`M${n(60-w)} ${my}Q60 ${n(my+1)} ${n(60+w)} ${my}Q${n(60+w*.8)} ${n(my+4+o*11)} 60 ${n(my+4+o*11)}Q${n(60-w*.8)} ${n(my+4+o*11)} ${n(60-w)} ${my}Z`:'');
   op('tongue',o>.25?1:0);tf('tongue',`translate(0 ${n(o*9-6+(fr?-2:0))})`);
   set(parts.smile,'d',o>.08?'':fr?`M38 62Q60 ${n(62+13*sm)} 82 62`:k=='Dragon'?`M50 69Q60 ${n(69+7*sm)} 70 69`:`M51.5 68Q55.5 ${n(68+5.5*sm)} 60 68.5Q64.5 ${n(68+5.5*sm)} 68.5 68`);
   if(parts.teeth)op('teeth',o<.3?1:0)}
  /* tail, wings */
  const tl=clamp(V('tl'),-48,48),tt=clamp(V('tt'),-60,60);
  if(k=='Cat'||k=='Dog'){
   const cat=k=='Cat',ex=(cat?104:100)+tt*.22,ey=(cat?76:90)-tl*(cat?.3:.45),d=`M78 111C${n(96+tl*.1)} ${n(118-tl*.1)} ${n((cat?114:104)+tl*.3)} ${n(104-tl*.45)} ${n(ex)} ${n(ey)}`;
   set(parts.tail0,'d',d);set(parts.tail1,'d',d);set(parts.tip,'cx',n(ex));set(parts.tip,'cy',n(ey))}
  else tf('tail',`rotate(${n(-tl*(k=='Bunny'||k=='Panda'?.3:.8))} 76 112)`);
  if(k=='Dragon'){tf('wingL',`rotate(${n(V('wg'))} 44 96)`);tf('wingR',`rotate(${n(-V('wg'))} 76 96)`)}
  /* legs: from hip to foot, crossing when sitting */
  for(const [s,hip,fx_,fy] of[['L',49,'lfx','lfy'],['R',71,'rfx','rfy']]){
   const X=V(fx_),Y=V(fy),hx0=m.cross?(s=='L'?36:84):hip,d=`M${hx0} 111Q${n((hx0+X)/2)} ${n((m.cross?122:112)+(Y-111)*.5)} ${n(X)} ${n(Y-1)}`;
   set(parts['leg'+s+'0'],'d',d);set(parts['leg'+s+'1'],'d',d);tf('foot'+s,`translate(${n(X)} ${n(Y)})`)}
  /* arms: from the shoulder to the paw, elbow bent outward */
  for(const [s,sx,X_,Y_,dir] of[['L',42,'lhx','lhy',-1],['R',78,'rhx','rhy',1]]){
   const X=V(X_),Y=V(Y_),up=clamp((95-Y)/45,0,1),sy=92,d=`M${sx} ${sy}Q${n((sx+X)/2+dir*(5+up*9))} ${n((sy+Y)/2+up*9)} ${n(X)} ${n(Y)}`;
   set(parts['arm'+s+'0'],'d',d);set(parts['arm'+s+'1'],'d',d);tf('hand'+s,`translate(${n(X)} ${n(Y)})`)}
  op('band',V('band'));op('glass',V('gl'));tf('glass',`translate(60 ${n(V('gy'))})`);
  const wl=clamp(V('wat'),0,1),top=15-25*wl,wd=9+(15-top)*.12;
  set(parts.water,'d',`M${n(-wd)} ${n(top)}Q0 ${n(top+2.5)} ${n(wd)} ${n(top)}L8 15Q0 17-8 15Z`);
  if(fr){const th=clamp(V('throat'),0,1.3);op('throat',th>.04?1:0);tf('throat',`translate(60 76) scale(${n(th)}) translate(-60 -76)`);
   const lk=clamp(V('lick'),0,1.2);set(parts.lick,'d',lk>.05?`M60 70Q${n(60+lk*6)} ${n(70+lk*24)} ${n(60+lk*40)} ${n(70+lk*24)}`:'')}
  /* particles */
  for(let j=0;j<MAXP;j++){
   const e=parts.pool[j],q=fx[j];
   if(!q){set(e,'opacity',0);continue}
   const f=FX[q.type],u=q.age/q.life,pop=q.type=='dust'?1:Math.min(1,q.age*9)*(1+.3*arc(q.age,.05,.3));
   const sc=q.s*pop*(q.grow?1+u*q.grow*.8:1);
   set(e,'d',f[0]);set(e,'fill',q.c||f[1]);set(e,'stroke',f[2]);set(e,'stroke-width',q.type=='wave'?4:1.3);set(e,'stroke-linecap','round');set(e,'stroke-linejoin','round');
   set(e,'transform',`translate(${n(q.x+(q.wob?Math.sin(q.age*5)*2:0))} ${n(q.y)}) rotate(${n(q.rot+q.spin*q.age+(q.wob?Math.sin(q.age*7)*q.wob:0))}) scale(${n(sc)})`);
   set(e,'opacity',n((q.type=='dust'?.42:1)*(q.fade?1-u:u>.7?(1-u)/.3:1)))}
 }

 /* ---------- running ---------- */
 function start(name){pose=has(P,name)?name:'';pt=0;prevT=-DT;m.syl=0}
 function moving(){let e=fx.length*9;for(const q of['x','y','rot','sq','hy','hr','eL','tl','lhy','rhy'])e+=Math.abs(S[q].v)*(q=='sq'?60:1);return e>90}
 function halt(){cancelAnimationFrame(raf);clearTimeout(timer);raf=timer=0}
 function plan(){
  if(dead||test()||still()||raf||timer)return;
  if(pose=='sleep'&&pt>9&&level==0&&looking<=0)return;
  const def=P[pose],fps=def.dur&&pt<def.dur?def.fps:pose?Math.min(def.fps,24):level>0?30:(moving()||looking>0||time-life.fk<1.6||time-life.bk<.2)?24:12;
  if(fps>=55)raf=requestAnimationFrame(tick);
  else timer=setTimeout(()=>{timer=0;raf=requestAnimationFrame(tick)},1000/fps-8);
 }
 function tick(now){
  raf=0;if(!svg.isConnected){last=0;return}
  acc+=last?Math.min(.12,(now-last)/1000):DT;last=now;
  while(acc>=DT-.001){step();acc-=DT}
  draw();plan();
 }
 function wake(){if(timer){clearTimeout(timer);timer=0}if(!raf){if(dead){dead=false;last=0}plan()}}
 function run(sec){for(let j=Math.round(sec/DT);j>0;j--)step()}
 function snap(name){reset();start(name);run(P[pose].rep);draw()}
 rigs.pose=name=>{
  name=name||'';if(!has(P,name))name='';
  if(test())rigs.first=name;
  if(still()){snap(name);svg.classList.remove('pt-fade');void svg.getBoundingClientRect();svg.classList.add('pt-fade');return rigs}
  if(pose=='come'&&pt<1.55&&name!='come'&&name!='poke'){queued=name;wake();return rigs}
  queued=null;if(name!=pose||P[name].dur){start(name);if(name=='come'){S.x.x=-140;S.x.v=0}}
  wake();return rigs};
 rigs.come=()=>rigs.pose('come');
 rigs.level=v=>{v=+v;level=isFinite(v)?clamp(v,0,1):0;if(level>.03)wake();return rigs};
 rigs.look=(x,y)=>{lookT=[clamp(+x||0,-1,1),clamp(+y||0,-1,1)];looking=2.5;wake();return rigs};
 rigs.stop=()=>{dead=true;halt();return rigs};
 rigs.at=ms=>{halt();const name=rigs.first;reset();start(name);if(name=='come'){S.x.x=-140}run(ms/1000);draw();return rigs};
 rigs.show=name=>{rigs.first=has(P,name)?name:'';snap(rigs.first)};
 rigs.begin=name=>{rigs.first=has(P,name)?name:'';reset();start(rigs.first);if(name=='come')S.x.x=-140;step();draw();if(still())snap(rigs.first);wake()};
 rigs.take=old=>{const o=old.state();for(const q in SPR){S[q].x=o.S[q].x;S[q].v=o.S[q].v}Object.assign(life,o.life);time=o.time;seed=o.seed;m.spin=o.spin;old.stop()};
 rigs.state=()=>({S,life,time,seed,spin:m.spin,pose,particles:fx.length,timer:!!(raf||timer)});
 Object.defineProperty(rigs,'svg',{get:()=>svg});
 bind(svg);reset();
}

const box=s=>{const t=document.createElement('div');t.innerHTML=s;return t.firstChild};/* our own markup only */
window.petSvg=function(kind,pose,size){
 const k=has(PETS,kind)?kind:'Cat',s=+size||62,svg=box(markup(k,s)),r=new Rig(k,svg);
 r.show(pose||'');svg.setAttribute('data-pose',has(P,pose)?pose:'');return svg.outerHTML;
};
window.makePet=function(el,kind,size){
 const k=has(PETS,kind)?kind:'Cat',svg=box(markup(k,+size||62)),r=new Rig(k,svg);
 svg._rig=r;el.textContent='';el.appendChild(svg);r.begin('');return r;
};
/* markup from petSvg that lands in the page comes alive; a new one in the same place carries on where the old one was */
const homes=new WeakMap();
function adopt(node){
 const list=node.matches&&node.matches('svg[data-pet]')?[node]:node.querySelectorAll?node.querySelectorAll('svg[data-pet]'):[];
 list.forEach(svg=>{
  if(svg._rig||!svg.isConnected||svg.getAttribute('width')<45)return;
  const k=svg.getAttribute('data-pet'),name=svg.getAttribute('data-pose')||'',r=new Rig(k,svg),home=svg.parentNode,old=homes.get(home);
  svg._rig=r;r.begin(name);
  if(old&&old.k===k&&!old.r.svg.isConnected){if(name!='come')r.take(old.r);else old.r.stop()}
  homes.set(home,{k,r});
 });
}
if(window.MutationObserver&&!test()){
 new MutationObserver(ms=>ms.forEach(q=>q.addedNodes.forEach(adopt))).observe(document.documentElement,{childList:true,subtree:true});
}
})();
