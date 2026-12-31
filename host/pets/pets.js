const PETS={
 Cat:{n:'Mochi',c:'#F6A94A',s:'#DB8428',b:'#FFF1DC',i:'#F8B7B0'},
 Dog:{n:'Biscuit',c:'#E3B27A',s:'#9A6234',b:'#FFF4E4',i:'#9A6234'},
 Fox:{n:'Rusty',c:'#EE7440',s:'#C9531F',b:'#FFF3EA',i:'#4A2A20'},
 Panda:{n:'Bao',c:'#FBFAF7',s:'#3A3838',b:'#FFFFFF',i:'#3A3838'},
 Penguin:{n:'Pip',c:'#4C5B7C',s:'#35425F',b:'#FFFFFF',i:'#35425F'},
 Bunny:{n:'Clover',c:'#F3E9F2',s:'#D9C6DA',b:'#FFFFFF',i:'#F7B4C6'},
 Frog:{n:'Lily',c:'#8CC858',s:'#64A336',b:'#EEF8D9',i:'#64A336'},
 Dragon:{n:'Ember',c:'#7CC9C0',s:'#4C9F97',b:'#FFF3D0',i:'#F2A65A'}};
const FX={
 heart:'<path d="M0 7C-13-2-7-12 0-5C7-12 13-2 0 7Z" fill="#FF6288" stroke="#C93A62" stroke-width="1.6"/>',
 drop:'<path d="M0-9Q8 2 6 5Q4 9 0 9Q-4 9-6 5Q-8 2 0-9Z" fill="#55B7F5" stroke="#2479BC" stroke-width="1.6"/>',
 spark:'<path d="M0-10Q2-2 10 0Q2 2 0 10Q-2 2-10 0Q-2-2 0-10Z" fill="#FFCB3D" stroke="#C98A00" stroke-width="1.3"/>',
 note:'<path d="M-2 5V-8L8-10V2" fill="none" stroke="#8F7CF5" stroke-width="3" stroke-linejoin="round"/><ellipse cx="-5" cy="6" rx="4.5" ry="3.6" fill="#8F7CF5"/><ellipse cx="5" cy="3" rx="4.5" ry="3.6" fill="#8F7CF5"/>',
 zed:'<path d="M-6-7H6L-6 7H6" fill="none" stroke="#8F7CF5" stroke-width="3.8" stroke-linecap="round" stroke-linejoin="round"/>'};
const fx=(t,x,y,n,z=1)=>`<g transform="translate(${x} ${y}) scale(${z})"><g class="fx f${n}">${FX[t]}</g></g>`;
function petSvg(k,pose,size){
 const p=PETS[k],{c,s,b,i}=p,D='#2E2523',limb=k=='Panda'?s:c,o=k=='Panda'?'#8d8985':k=='Bunny'?'#B79CBB':s;
 const ears={
  Cat:`<g class="earL"><path d="M27 40Q24 14 31 12Q40 14 52 26Z" fill="${c}"/><path d="M32 33Q30 20 33 19Q38 21 44 28Z" fill="${i}"/></g><path d="M93 40Q96 14 89 12Q80 14 68 26Z" fill="${c}"/><path d="M88 33Q90 20 87 19Q82 21 76 28Z" fill="${i}"/>`,
  Fox:`<g class="earL"><path d="M25 42Q18 8 27 6Q40 10 53 27Z" fill="${c}"/><path d="M24 24Q21 8 27 6Q33 8 38 13Z" fill="${i}"/></g><path d="M95 42Q102 8 93 6Q80 10 67 27Z" fill="${c}"/><path d="M96 24Q99 8 93 6Q87 8 82 13Z" fill="${i}"/>`,
  Panda:`<g class="earL"><circle cx="32" cy="24" r="12" fill="${s}"/></g><circle cx="88" cy="24" r="12" fill="${s}"/>`,
  Bunny:`<g class="earL"><path d="M36 34Q24 -4 38 -5Q52 -4 52 28Z" fill="${c}" stroke="#B79CBB" stroke-width="1.8"/><path d="M40 26Q33 3 39 2Q46 3 47 25Z" fill="${i}"/></g><g class="earR"><path d="M84 34Q96 -4 82 -5Q68 -4 68 28Z" fill="${c}" stroke="#B79CBB" stroke-width="1.8"/><path d="M80 26Q87 3 81 2Q74 3 73 25Z" fill="${i}"/></g>`,
  Frog:`<circle cx="37" cy="25" r="14" fill="${c}"/><circle cx="83" cy="25" r="14" fill="${c}"/>`,
  Dragon:`<g class="earL"><path d="M34 32Q24 20 26 10Q40 12 47 25Z" fill="${i}"/></g><path d="M86 32Q96 20 94 10Q80 12 73 25Z" fill="${i}"/><path d="M52 21L60 8L68 21Z" fill="${s}"/>`,
  Penguin:`<path d="M56 20Q50 8 60 9Q58 13 64 10Q68 12 64 20Z" fill="${c}"/>`,Dog:''}[k];
 const over=k=='Dog'?`<g class="earL"><path d="M34 27Q14 26 15 50Q16 68 26 66Q36 60 38 36Z" fill="${s}"/></g><path d="M86 27Q106 26 105 50Q104 68 94 66Q84 60 82 36Z" fill="${s}"/>`:'';
 const tail={Cat:`<path d="M78 110Q104 112 101 90Q99 80 106 77" fill="none" stroke="${c}" stroke-width="10" stroke-linecap="round"/><path d="M101 84Q101 80 106 77" fill="none" stroke="${s}" stroke-width="10" stroke-linecap="round"/>`,
  Dog:`<path d="M78 108Q98 104 97 88" fill="none" stroke="${s}" stroke-width="11" stroke-linecap="round"/>`,
  Fox:`<path d="M76 114Q90 124 104 110Q114 96 108 78Q94 84 90 98Q86 106 76 106Z" fill="${c}"/><path d="M112 92Q112 84 108 78Q98 82 94 90Q103 94 112 92Z" fill="${b}"/>`,
  Panda:`<circle cx="82" cy="112" r="6" fill="${s}"/>`,Bunny:`<circle cx="84" cy="112" r="9" fill="${b}" stroke="${s}" stroke-width="1.5"/>`,
  Frog:'',Penguin:`<path d="M76 114L94 120L78 122Z" fill="${s}"/>`,
  Dragon:`<path d="M76 104Q100 120 108 96" fill="none" stroke="${c}" stroke-width="10" stroke-linecap="round"/><path d="M99 98L109 80L117 98Z" fill="${i}"/>`}[k];
 const wings=k=='Dragon'?`<path class="wL" d="M42 92Q18 76 14 92Q24 92 24 100Q32 98 42 104Z" fill="${i}"/><path class="wR" d="M78 92Q102 76 106 92Q96 92 96 100Q88 98 78 104Z" fill="${i}"/>`:'';
 const head=k=='Fox'?`<path d="M60 20C88 20 98 38 98 52C98 68 80 82 60 82C40 82 22 68 22 52C22 38 32 20 60 20Z" fill="${c}" stroke="${o}" stroke-width="1.8"/><path d="M23 56Q40 50 60 66Q80 50 97 56C94 70 78 82 60 82C42 82 26 70 23 56Z" fill="${b}"/>`
  :`<path d="M60 19C86 19 98 35 98 52C98 70 82 82 60 82C38 82 22 70 22 52C22 35 34 19 60 19Z" fill="${c}" stroke="${o}" stroke-width="1.8"/>`;
 const marks={Cat:`<path d="M60 20V31M51 21L53 29M69 21L67 29" stroke="${s}" stroke-width="4" stroke-linecap="round"/><ellipse cx="60" cy="68" rx="17" ry="11" fill="${b}"/>`,
  Dog:`<path d="M60 19Q54 40 50 56Q46 78 60 81Q74 78 70 56Q66 40 60 19Z" fill="${b}"/>`,
  Panda:`<ellipse cx="42" cy="54" rx="11" ry="13" transform="rotate(18 42 54)" fill="${s}"/><ellipse cx="78" cy="54" rx="11" ry="13" transform="rotate(-18 78 54)" fill="${s}"/>`,
  Penguin:`<path d="M60 40Q50 28 38 34Q26 42 30 58Q38 78 60 79Q82 78 90 58Q94 42 82 34Q70 28 60 40Z" fill="${b}"/>`,
  Frog:`<ellipse cx="60" cy="70" rx="26" ry="10" fill="${b}"/>`,Dragon:`<ellipse cx="60" cy="69" rx="19" ry="11" fill="${b}"/>`,Bunny:'',Fox:''}[k];
 const ey=k=='Frog'?26:54,ex=k=='Frog'?[37,83]:[42,78],r=k=='Panda'?6:7.5;
 const eye=x=>(k=='Frog'?`<circle cx="${x}" cy="${ey}" r="10" fill="#fff"/>`:'')+(k=='Panda'?`<circle cx="${x}" cy="${ey}" r="7.6" fill="#fff"/>`:'')+`<ellipse cx="${x}" cy="${ey}" rx="${r-.6}" ry="${r}" fill="${D}"/><circle cx="${x+2.4}" cy="${ey-2.8}" r="2.7" fill="#fff"/><circle cx="${x-2.2}" cy="${ey+2.8}" r="1.3" fill="#fff"/>`;
 const lid=k=='Panda'?'#fff':D;
 const mouth=k=='Penguin'?`<path d="M52 62Q60 57 68 62Q62 70 60 70Q58 70 52 62Z" fill="#F7A83B"/>`
  :k=='Frog'?`<path d="M42 60Q60 76 78 60" fill="none" stroke="${D}" stroke-width="2.6" stroke-linecap="round"/><path d="M54 67.500Q60 77 66 67.500Z" fill="#F08A8A"/>`
  :k=='Dragon'?`<circle cx="55" cy="62" r="1.4" fill="${s}"/><circle cx="65" cy="62" r="1.4" fill="${s}"/><path d="M52 68Q60 76 68 68" fill="none" stroke="${D}" stroke-width="2.3" stroke-linecap="round"/><path d="M54 70L56.500 75L59 72Z" fill="#fff"/>`
  :`<path d="M55.500 62.500Q60 60 64.500 62.500Q62 67 60 67Q58 67 55.500 62.500Z" fill="${k=='Cat'||k=='Bunny'?'#EE8791':D}"/><path d="M52 68Q56 73 60 68.500Q64 73 68 68" fill="none" stroke="${D}" stroke-width="2.2" stroke-linecap="round"/>`+(k=='Dog'?`<path d="M57 71Q60 79 63 71Z" fill="#F08A8A"/>`:'')+(k=='Bunny'?`<path d="M57.500 70.500H62.500V75H57.500Z" fill="#fff" stroke="${s}" stroke-width=".8"/>`:'');
 const wh=k=='Cat'?`<path d="M20 62L31 64M21 70L32 69M100 62L89 64M99 70L88 69" stroke="${s}" stroke-width="1.6" stroke-linecap="round"/>`:'';
 const foot=k=='Penguin'?'#F7A83B':limb;
 const leg=(x,cl)=>`<g class="${cl}"><ellipse cx="${x}" cy="118" rx="10" ry="7.500" fill="${foot}"/>${k=='Penguin'?'':`<path d="M${x-3} 121V118M${x+3} 121V118" stroke="${k=='Panda'?'#6b6868':s}" stroke-width="1.5" stroke-linecap="round"/>`}</g>`;
 const arm=(x,cl)=>`<g class="${cl}"><rect x="${x-5.5}" y="85" width="11" height="24" rx="5.500" fill="${limb}" stroke="${k=='Panda'||k=='Penguin'?s:s}" stroke-width="${k=='Panda'?0:1.2}"/>${cl=='aR'?`<g class="prop glass"><g transform="rotate(75 77 108)"><path d="M70 100H86L84 118H72Z" fill="#EAF6FF" stroke="#8FC4E8" stroke-width="1.500"/><path d="M71 106H85L84 117H72Z" fill="#6DB9EE"/></g></g>`:''}</g>`;
 const up=(x0,x1,cl)=>{const d=`M${x0} 92Q${x1} 86 ${x1} 56`;return `<g class="prop ${cl}"><path d="${d}" fill="none" stroke="${o}" stroke-width="14" stroke-linecap="round"/><path d="${d}" fill="none" stroke="${limb}" stroke-width="11" stroke-linecap="round"/><circle cx="${x1}" cy="54" r="8" fill="${limb}" stroke="${o}" stroke-width="1.6"/><circle cx="${x1}" cy="54" r="3.2" fill="${k=='Panda'?'#8d8985':b}"/></g>`};
 const paw=x=>`<circle cx="${x}" cy="82" r="7.5" fill="${limb}" stroke="${o}" stroke-width="1.6"/>`;
 const hold=x=>`<path d="M${x} 97L${x<60?47:73} 83" stroke="${o}" stroke-width="13" stroke-linecap="round"/><path d="M${x} 97L${x<60?47:73} 83" stroke="${limb}" stroke-width="10.5" stroke-linecap="round"/>`;
 const drink=`<g class="prop drink">${hold(41)}${hold(79)}<path d="M46 63H74L70 92H50Z" fill="#EAF7FF" stroke="#3F8FC8" stroke-width="2.6" stroke-linejoin="round"/><path class="water-in" d="M49 70H71L68.500 89.500H51.500Z" fill="#55B7F5"/><path d="M52 68L54 86" stroke="#fff" stroke-width="2.4" stroke-linecap="round"/>${paw(46)}${paw(74)}</g>`;
 const leg2=(d)=>`<path d="${d}" fill="none" stroke="${o}" stroke-width="16" stroke-linecap="round"/><path d="${d}" fill="none" stroke="${limb}" stroke-width="13" stroke-linecap="round"/>`;
 const toe=x=>`<ellipse cx="${x}" cy="112" rx="8" ry="6" fill="${k=='Penguin'?foot:b}" stroke="${o}" stroke-width="1.6"/>`;
 const lotus=`<g class="prop lotus">${leg2('M30 111Q42 123 76 119')}${leg2('M90 111Q78 124 44 119')}${toe(79)}${toe(41)}</g>`;
 const chest=`<g class="prop om"><circle cx="24" cy="103" r="6.500" fill="${limb}" stroke="${o}" stroke-width="1.6"/><circle cx="96" cy="103" r="6.500" fill="${limb}" stroke="${o}" stroke-width="1.6"/></g>`;
 const talk=k=='Penguin'?`<path d="M52 63Q60 59 68 63L60 65Z" fill="#F7A83B"/><path d="M53 65H67Q60 80 53 65Z" fill="#7A2E36" stroke="#F7A83B" stroke-width="2.4" stroke-linejoin="round"/>`
  :`<path d="M51 ${k=='Frog'?64:68}H69Q68 ${k=='Frog'?80:81} 60 ${k=='Frog'?80:81}Q52 ${k=='Frog'?80:81} 51 ${k=='Frog'?64:68}Z" fill="#7A2E36" stroke="${D}" stroke-width="1.8" stroke-linejoin="round"/><ellipse cx="60" cy="${k=='Frog'?76:77}" rx="5" ry="2.800" fill="#F5909A"/>`;
 const squint=`<g class="prop squint" fill="none" stroke="${k=='Panda'?'#fff':D}" stroke-width="3.800" stroke-linecap="round" stroke-linejoin="round"><path d="M${ex[0]-6} ${ey-5}L${ex[0]+5} ${ey}L${ex[0]-6} ${ey+5}"/><path d="M${ex[1]+6} ${ey-5}L${ex[1]-5} ${ey}L${ex[1]+6} ${ey+5}"/></g>`;
 const quirk={Cat:'',Fox:'',Dog:'',
  Panda:`<g class="leaf"><path d="M66 70L88 80" stroke="#5E9B3B" stroke-width="3.500" stroke-linecap="round"/><path d="M78 75Q84 64 93 68Q88 77 78 75ZM84 79Q86 90 96 89Q95 80 84 79Z" fill="#7CC04F"/></g>`,
  Penguin:'',Bunny:'',
  Frog:`<ellipse class="throat" cx="60" cy="80" rx="17" ry="9" fill="#EEF8D9" stroke="${o}" stroke-width="1.6"/>`,
  Dragon:`<g class="smoke" fill="#B9C4CC"><circle cx="50" cy="60" r="4"/><circle cx="70" cy="60" r="4"/></g>`}[k];
 const special={Frog:`<g class="prop tongue"><path d="M60 70Q62 84 74 90" fill="none" stroke="#F0718A" stroke-width="7" stroke-linecap="round"/><circle cx="75" cy="91" r="6" fill="#F0718A"/></g>`,
  Dragon:`<g class="prop flame"><path d="M66 73Q84 66 104 76Q94 78 102 86Q90 84 92 94Q76 90 66 73Z" fill="#FF8A2B"/><path d="M68 74Q80 72 90 78Q82 80 84 86Q74 82 68 74Z" fill="#FFD23F"/></g>`}[k]||'';
 return `<svg class="pt k-${k.toLowerCase()} ${pose||''}" width="${size}" height="${size*1.1}" viewBox="0 -8 120 138" aria-hidden="true"><g class="come-x"><ellipse cx="60" cy="125" rx="30" ry="4" fill="#000" opacity=".18"/><circle class="prop zen halo" cx="60" cy="70" r="56" fill="#C9B8F5" opacity=".5"/><g class="wad"><g class="all"><g class="tail">${tail}</g>${wings}${leg(48,'lL')}${leg(72,'lR')}<path d="M60 74C78 74 84 92 84 104C84 116 74 121 60 121C46 121 36 116 36 104C36 92 42 74 60 74Z" fill="${c}" stroke="${o}" stroke-width="1.8"/><ellipse cx="60" cy="104" rx="15" ry="14" fill="${b}"/>${lotus}${arm(42,'aL')}<g class="head">${ears}${head}${marks}${over}${wh}<ellipse cx="32" cy="65" rx="5.500" ry="3.600" fill="#FF8C8C" opacity=".5"/><ellipse cx="88" cy="65" rx="5.500" ry="3.600" fill="#FF8C8C" opacity=".5"/><g class="open">${ex.map(eye).join('')}</g>${squint}<g class="shut">${ex.map(x=>(k=='Frog'?'':'')+`<path d="M${x-6} ${ey}Q${x} ${ey+6} ${x+6} ${ey}" fill="none" stroke="${lid}" stroke-width="2.800" stroke-linecap="round"/>`).join('')}</g>${quirk&&k=='Frog'?quirk:''}<g class="nose">${mouth}</g><g class="prop talkm">${talk}</g>${k=='Frog'?'':quirk}${special}<g class="prop band"><path d="M26 38Q60 22 94 38L95 45Q60 29 25 45Z" fill="#E8505B"/><path d="M94 40L108 35L104 43L110 49L95 45Z" fill="#C73A46"/></g></g>${arm(78,'aR')}${chest}${drink}${up(42,12,'upL')}${up(78,108,'upR')}</g></g><g class="prop q"><path d="M97 8Q98-1 107 0Q116 2 112 11Q106 15 106 22" fill="none" stroke="#8F7CF5" stroke-width="5.500" stroke-linecap="round"/><circle cx="106" cy="32" r="3.600" fill="#8F7CF5"/></g><g class="prop zz">${fx('zed',94,32,1)}${fx('zed',106,17,2,1.25)}${fx('zed',112,-1,3,1.5)}<circle class="bubble" cx="73" cy="69" r="7" fill="#BFE6FF" stroke="#3F8FC8" stroke-width="1.500"/></g><g class="prop p-run">${fx('drop',104,30,1)}${fx('drop',14,40,2,.8)}<path class="speed" d="M2 78H22M-4 92H18M4 106H24" stroke="#8F9BB0" stroke-width="3.500" stroke-linecap="round"/></g><g class="prop p-water">${fx('drop',104,44,1)}${fx('spark',16,40,2)}</g><g class="prop p-stretch">${fx('spark',10,26,1)}${fx('spark',110,24,2)}</g><g class="prop p-calm">${fx('spark',10,44,1,.8)}${fx('heart',108,34,2,.8)}</g><g class="prop p-yay">${fx('spark',8,20,1,1.2)}${fx('heart',60,2,2,1.2)}${fx('spark',112,22,3,1.2)}</g><g class="prop p-poke">${fx('heart',100,20,1,1.4)}${fx('heart',18,28,2)}</g><g class="prop p-talk">${fx('note',107,30,1)}</g><g class="prop p-listen"><g class="waves" fill="none" stroke="#8F7CF5" stroke-width="3.500" stroke-linecap="round"><path d="M113 24Q120 32 115 41"/><path d="M119 15Q131 31 122 49"/></g>${fx('note',12,24,1)}</g></g></svg>`}
