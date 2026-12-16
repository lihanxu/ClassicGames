// Run with Node.js and sharp 0.35+. Coordinates are in pixels, with the
// forward-facing character's ground pivot at (160, 304) before padding.
const sharp = require('sharp');
const fs = require('node:fs');
const path = require('node:path');
const root = path.join(__dirname, '../GodotProject/assets/characters/kung_fu_boy');
const ink = '#281828';
const p = (d, fill, w=0, stroke=ink) =>
  `<path d="${d}" fill="${fill}" stroke="${w ? stroke : 'none'}" stroke-width="${w}"/>`;
const line = (d, w, color=ink) => p(d,'none',w,color);
const oval = (x,y,a,b,fill,w=0) =>
  `<ellipse cx="${x}" cy="${y}" rx="${a}" ry="${b}" fill="${fill}" stroke="${ink}" stroke-width="${w}"/>`;
const group = (t, art) => `<g transform="${t}">${art}</g>`;
const shift = (x,y,art) => group(`translate(${x} ${y})`,art);
const rotate = (degrees,x,y,art) => group(`rotate(${degrees} ${x} ${y})`,art);
const palette = {
  hair:['#784537','#412630','#24192a'], skin:['#fff0cb','#ffcf99','#e88c63'],
  red:['#ff5430','#e42926','#921536'], silk:['#fffef1','#fff2d4','#d5ac87'],
  pants:['#56475a','#363044','#201c30'], leather:['#b56a39','#783829','#43212b'],
  gold:['#fffbb2','#ffc455','#c36127']
};
const defs = Object.entries(palette).map(([id,colors]) =>
  `<linearGradient id="${id}" x1="0" y1="0" x2="0.26" y2="1">`+
  colors.map((color,i)=>`<stop offset="${[0,.62,1][i]}" stop-color="${color}"/>`).join('')+'</linearGradient>').join('');
const [hair,skin,red,silk,pants,leather,gold] = Object.keys(palette).map(id=>`url(#${id})`);

function eye(x,y,far) {
  return group(`translate(${x} ${y}) scale(${far ? -.79 : 1} 1)`,
    p('M-15 -9 Q-16 15 2 14 Q16 13 15 -4 Q3 -12 -15 -9','#fffaf3')+
    oval(3,1,10,13,ink)+oval(4,7,7,5,'#a54722')+oval(3,-1,6,9,'#201626')+
    oval(-.6,-4,3.6,3.6,'#fff')+oval(7,5,1.7,1.7,'#ffdf7b')+
    p('M-20 -14 Q-12 -14 15 -6 L17 -1 Q-4 -8 -13 -7 L-14 0 Z',ink,1.6)+
    p('M-21 -27 Q-12 -27 15 -15 Q21 -10 13 -11 Q-10 -16 -21 -27',ink,1.5));
}

function head(sway, fierce) {
  const bun = rotate(sway,127,57,
    p('M108 57 C77 49 85 16 113 12 C150 4 169 30 148 54 Z',hair,5)+
    p('M95 38 Q98 12 131 16 Q104 22 95 38 M113 20 Q140 11 149 33 Q134 20 113 20','#ae6947')+
    line('M123 22 Q101 29 105 47 M134 21 Q151 34 137 47',2.5,'#3c2330')+
    p('M103 56 Q120 40 146 45 L148 60 L111 69Z',red,3)+line('M112 55 L128 49',2.5,'#ffad55'));
  const locks = rotate(sway,94,99,
    p('M113 64 Q90 89 62 77 Q69 94 86 96 L67 105 Q74 114 91 111 L80 128 Q103 124 113 99Z',hair,4));
  return bun+locks+
    p('M93 138 C65 74 119 35 170 39 Q236 38 243 99 L235 137 L218 149 L109 151 Z',hair,5)+
    p('M115 111 Q152 73 219 80 Q238 100 229 138 Q231 167 184 173 Q142 176 116 148 Q91 153 91 132 Q92 116 109 122 Z',skin,4.5)+
    p('M115 125 L119 144 Q132 164 171 169 Q132 169 114 147 L104 146 L111 141Z','#db765b')+
    line('M98 134 Q101 127 109 136 L106 140',3,'#b95c49')+
    p('M115 115 L136 91 L176 78 L217 77 L229 113 L214 100 Q194 119 166 121 L172 111 Q143 121 131 114 L118 141Z','#e5996a')+
    oval(137,148,10,4,'#fb9c76')+oval(219,146,7,3.6,'#fb9c76')+
    eye(153,133,false)+eye(211,131,true)+
    line('M187 143 l-2 2 3 1',1.8,'#c0744d')+
    (fierce?p('M175 154 Q184 147 194 152 L192 160 Q179 163 175 154','#b53a3b',2.6):
      line('M173 155 Q183 159 192 152',3,'#672e2b'))+
    p('M94 119 Q74 88 108 60 C133 32 201 26 232 65 Q249 78 252 98 L235 91 L241 124 Q222 111 211 88 Q188 113 160 114 L170 98 Q152 112 125 114 L129 104 Q114 113 116 135 L108 129 L103 114Z',hair,4.4)+
    p('M88 93 Q99 51 156 44 Q119 53 107 77 L118 73 L98 99 L101 89 Z M129 69 Q154 42 191 47 L174 51 L185 52 L153 65 L158 58 Z M200 53 Q230 59 243 88 L220 71 L226 72 Z','#95533b')+
    p('M128 66 L145 54 L139 62 L151 58 L139 69 Z M101 77 L112 65 L109 75Z M208 60 L220 66 L220 70Z','#dc8a55')+
    p('M134 110 Q162 93 166 79 L163 91 L183 80 L169 98Z M170 108 Q200 92 209 66 L211 87 Q196 103 170 108 M220 81 L236 113 L225 103Z','#291a28')+
    line('M133 98 Q156 85 161 71 M181 99 Q188 96 197 81 M103 104 L115 89',2,'#784135')+
    line('M112 59 Q124 48 144 44 M209 54 L220 61',2.6,'#ffbf78');
}

function ribbon(phase,wind) {
  const a = Math.sin(phase)*8-wind*13, b=Math.sin(phase-.9)*9-wind*24;
  return p(`M153 176 Q108 ${158+a} 77 ${174+a} Q53 ${184+b} 29 ${170+b} L39 ${185+b} L23 ${196+b} Q61 ${206+b} 89 ${189+a} Q116 175 154 189Z`,red,3.5)+
    p(`M149 176 C104 186 65 ${116+a} 9 ${144+b} L31 ${151+b} L20 ${163+b} C63 ${146+a} 91 199 143 187Z`,red,3.8)+
    p(`M20 ${142+b} Q53 ${129+b} 94 ${162+a} Q59 ${143+b} 32 ${147+b} Z`,'#ff8b4c')+
    line(`M41 ${193+b} Q63 ${196+b} 86 ${183+a}`,2,'#ff6b3b');
}

function torso() {
  return p('M125 178 Q149 155 190 175 L197 209 L211 235 L185 248 L166 235 L145 251 L105 241 L123 211 Z',silk,4.5)+
    p('M128 183 L152 211 L135 211 L129 236 L113 240 L126 216Z M182 179 L191 204 L174 214 L170 238 L158 229Z','#c39478')+
    p('M137 175 L152 170 L176 199 L165 211Z M183 175 L192 183 L150 224 L138 217Z',leather,3)+
    line('M181 181 L149 214 M145 182 L160 199',2.6,'#f4c578')+
    line('M112 237 L144 245 L164 230 M175 234 L185 242 L205 233',2.6,'#9d674b')+
    p('M120 208 Q158 216 196 205 L199 221 Q164 231 117 222Z',leather,4)+
    line('M123 213 Q155 220 193 210',2,'#e4a360')+
    p('M163 220 L149 244 L161 242 L157 255 L177 224Z',red,3)+
    p('M173 206 L188 216 L174 230 L158 218Z',gold,3)+
    p('M173 212 L180 217 L173 223 L166 218Z','#81372a')+
    p('M119 159 Q155 166 194 161 L198 178 Q180 187 166 189 Q136 183 119 174Z',red,4)+
    line('M128 171 Q154 181 170 181',3,'#ff823c');
}

function leg(side,hip,knee,foot) {
  const [x,y]=hip, [kx,ky]=knee, [fx,fy,tilt]=foot;
  const shoe=rotate(tilt,fx,fy-9,shift(fx,fy,
    p('M-14 -33 L13 -33 L13 -12 L-15 -10Z',leather,3.5)+
    line('M-13 -27 L12 -22 M-12 -19 L10 -26',3,'#ebbc80')+
    group(`scale(${side} 1)`,p('M-16 -16 Q-7 -12 8 -18 Q27 -16 28 -4 L22 -2 L-17 -2Z',leather,4)+
    p('M-15 -9 L-2 -10 Q5 -16 15 -14 L5 -5 L-14 -5Z','#4a2430')+
    line('M-14 -5 L23 -5',3.5,'#f7c887')+line('M11 -14 L19 -11',2,'#ffca84'))));
  const seam = `M${x} ${y} L${kx} ${ky} L${fx} ${fy-32}`;
  return line(seam,43,ink)+line(seam,35,pants)+
    oval(kx,ky,23,21,pants,3.5)+line(`M${x} ${y} L${kx} ${ky}`,34,pants)+
    shift(kx,ky,p('M-19 2 Q-8 11 5 8 L0 12 L16 7 Q10 20 -7 18Z','#211a2b')+
      line('M-15 -5 L-8 -11',3.2,'#806270'))+shoe;
}

// Sleeve, wrapped forearm, closed fist. The cuff follows the elbow-to-hand axis.
function arm(shoulder,elbow,hand) {
  const [x,y]=shoulder, [ex,ey]=elbow, [hx,hy]=hand;
  const degrees = Math.atan2(hy-ey,hx-ex)*180/Math.PI;
  const sleeve=`M${x} ${y} Q${ex} ${y} ${ex} ${ey}`;
  return line(sleeve,40,ink)+line(sleeve,32,silk)+
    line(`M${x-3} ${y-10} Q${ex-6} ${y-8} ${ex-10} ${ey-4}`,4,'#fffef0')+
    shift(hx,hy,rotate(degrees,0,0,
      p('M-41 -13 L-27 -18 L-9 -14 L-8 13 L-32 17 L-42 9Z',leather,3.7)+
      line('M-31 -13 L-25 13 M-22 -13 L-16 12',3,'#d99150')+
      p('M-11 -11 L-3 -16 L10 -15 L16 -10 L16 3 Q15 10 9 12 L-4 12 L-12 6Z',skin,3.5)+
      p('M-9 4 Q1 10 13 4 L10 10 L-3 10Z','#e78857')+
      line('M3 -14 L2 -8 M10 -13 L9 -7',2,'#ae5d42')+
      p('M-11 -6 Q-6 -14 2 -6 Q5 1 -3 1 L-8 3',skin,2.4,'#803d32')));
}

function pose(action,i) {
  const phase=i*Math.PI/3, breath=Math.sin(phase);
  let dx=0, dy=3*breath, lean=0, wind=0;
  let back=[[114,260],[109,304,0]], front=[[207,260],[210,304,0]];
  let nearArm=[[-60,21],[-25,13]], farArm=[[43,22],[72,-7]];
  let punch=0;
  if(action==='run') {
    const stride=[
      [[213,252],[239,299,-12]], [[199,263],[181,304,0]],
      [[154,260],[121,299,14]], [[115,257],[79,277,29]],
      [[117,250],[78,253,38]], [[144,259],[104,257,32]],
      [[183,246],[149,280,17]], [[211,238],[204,283,-12]]
    ];
    dx=8; dy=[-3,6,0,-9][i%4]; lean=15; wind=1;
    back=stride[i]; front=stride[(i+4)%8];
    const swing=Math.cos(i*Math.PI/4);
    const pump=s=>[[-10+49*s,30-6*s],[7+74*s,1-31*s]];
    nearArm=pump(-swing); farArm=pump(swing);
  } else if(action==='jump' || action==='fall') {
    const t=i+(action==='fall'?3:0);
    dy=[4,-3,-6,-6,-2,3][t]; lean=[9,7,4,0,-4,0][t];
    wind=1-t*.13;
    const bend=[0,.7,1,1,.75,.28][t];
    back=[[124,257],[105-24*bend,296-31*bend,23+18*bend]];
    front=[[206,251-24*bend],[209-12*bend,302-30*bend,-9]];
    nearArm=[[-62,16],[-81,42-14*t]];
    farArm=[[48,10],[67,-27+t*6]];
  } else if(action==='attack') {
    punch=[-.2,.15,1,.95,.54,.14][i];
    dx=13*punch; dy=5; lean=11*punch; wind=punch;
    nearArm=[[-58+113*punch,25-28*punch],[-23+118*punch,8-16*punch]];
    farArm=[[46-15*punch,18],[69-25*punch,-12+25*punch]];
  }
  const pivotY=224+dy;
  const point=([x,y])=>[160+dx+x,190+dy+y];
  const far=arm([186,186],point(farArm[0]),point(farArm[1]));
  const near=arm([128,185],point(nearArm[0]),point(nearArm[1]));
  const upper=rotate(lean,160,224,
    ribbon(phase,wind)+far+torso()+
    rotate(2*Math.cos(phase)-lean*.32,166,161,head(3*Math.sin(phase-.6),punch>.7))+near);
  return leg(1,[180+dx,pivotY],...front)+leg(action==='idle'||action==='attack'?-1:1,[141+dx,pivotY],...back)+
    shift(dx,dy,upper);
}

async function render() {
  for(const [action,count] of Object.entries({idle:6,run:8,jump:3,fall:3,attack:6})) {
    const dir=path.join(root,action);
    fs.mkdirSync(dir,{recursive:true});
    for(let i=0;i<count;i++) {
      const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="384" height="336" viewBox="-32 -16 384 336">
        <defs>${defs}</defs><g stroke-linejoin="round" stroke-linecap="round">${pose(action,i)}</g></svg>`;
      await sharp(Buffer.from(svg),{density:144}).resize(384,336).png().toFile(path.join(dir,action+'_'+i+'.png'));
    }
  }
}
render().catch(error=>{console.error(error);process.exitCode=1});
