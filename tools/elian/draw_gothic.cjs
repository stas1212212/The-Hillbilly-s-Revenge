// Original side-view character artwork. All shapes are drawn at the solved
// joints for this frame, including the silhouette and folds of the mantle.
const {Path2D} = require('@napi-rs/canvas');
const {rad} = require('./poses.cjs');
const ink = '#211e20';
const gold = '#b29a72';
const light = '#e4d4b5';
const wine = '#423332';

function paint(c,pose) {
  const {lean,wind,wave,arms,legs,h,twist,nod} = pose;
  c.lineJoin='round';
  c.lineCap='round';
  function group(x,y,degrees,draw) {
    c.save(); c.translate(x,y); c.rotate(degrees*rad); draw(); c.restore();
  }
  function path(d,fill,stroke=ink,width=1.6) {
    const shape=new Path2D(d);
    if(fill) {c.fillStyle=fill;c.fill(shape);}
    if(stroke) {c.lineWidth=width;c.strokeStyle=stroke;c.stroke(shape);}
  }
  const line=(d,col,width=1)=>path(d,null,col,width);
  const fill=(d,col)=>path(d,col,null);
  function disk(x,y,r,col,stroke=null) {
    c.beginPath(); c.arc(x,y,r,0,Math.PI*2); c.fillStyle=col; c.fill();
    if(stroke) {c.strokeStyle=stroke; c.lineWidth=1.1; c.stroke();}
  }
  function shade(x1,y1,x2,y2,...colors) {
    const g=c.createLinearGradient(x1,y1,x2,y2);
    colors.forEach((v,i)=>g.addColorStop(i/(colors.length-1),v));
    return g;
  }

  function leg([x,y,pitch],near) {
    // Analytic two-link IK, knee bends forward. Heel and toe are independent
    // of the shin so planted soles stay parallel to the ground.
    const bend=Math.acos(Math.min(1,Math.hypot(x,y)/128))/rad;
    const angle=Math.atan2(-x,y)/rad;
    const thigh=angle-bend, shin=angle+bend;
    const kx=-64*Math.sin(thigh*rad), ky=64*Math.cos(thigh*rad);
    const leather=near?shade(-12,0,13,0,'#252327','#5b5045','#302a2a','#756350'):'#35282c';
    const edge=near?'#c08c60':'#745345';
    group(0,0,thigh,()=>{
      path('M-16 -6 Q-3 -18 16 -6 L15 26 18 32 14 40 16 50 11 56 9 66 -10 67 -14 55 -12 51 -17 46 -15 37Z',
        near?shade(-15,0,13,0,'#1d1e22','#454247','#28272b','#504a44'):'#261f28');
      fill('M-15 35L6 44 -9 42 -3 54 13 49 1 60 -11 55 -12 51 -16 46Z','#201923');
      line('M-10 24L-10 34 M-11 39L-2 42 M11 37L7 42 M-10 49L-6 54',near?'#88695a':'#54404a',1.1);
      path('M-13 54Q-1 59 12 53L13 60Q3 66 -12 61Z',leather,ink,1);
    });
    group(kx,ky,shin,()=>{
      path('M-10 -3Q-8 -13 6 -11L12 -5 11 10 8 25 6 48 9 55 7 66 -8 66 -11 57 -8 52 -11 46 -14 22Z',leather);
      path('M-14 1L-4 -5 13 -2 11 14 4 20 -12 14Z',leather);
      line('M-13 2L-5 -2 11 0 M-11 11L3 16 9 12 M6 22L3 43 M-6 46L6 51 M-7 56L5 54',edge,1.45);
      fill('M-12 16L-5 19 -6 35 2 44 -7 40 -4 49 -9 44Z','#261d24');
      line('M-12 7L10 9 M-9 47L7 43',ink,3.2);
      path('M-7 4L-1 5 -1 10 -8 10Z',null,near?gold:edge,1.4);
      disk(6,5,1.3,edge);
    });
    group(x,y,pitch,()=>{
      path('M-9 -6L5 -8 Q10 -1 17 1 Q26 2 26 10L25 12 -9 12Q-12 5 -9 -6Z',leather);
      path('M-9 7Q-3 9 5 7L16 9 26 8 25 13 5 13 1 11 0 13 -10 13Z','#241b21',ink,1);
      line('M-8 7L2 6 M6 7Q19 10 24 8 M9 -2L5 3 M13 1L11 5 M18 3L22 5',edge,1.15);
    });
  }

  function arm([a,b],near) {
    const color=near?shade(-10,0,11,0,'#6d6864','#d9d2c5','#a39b8e','#eee8db'):'#785c57';
    const cuff=near?shade(-9,0,10,0,'#262427','#605448','#393132','#81705b'):'#37272b';
    const rim=near?gold:'#915e46';
    group(0,0,a,()=>{
      path('M-11 0Q-11 -15 7 -10Q15 -8 12 16L15 27 10 30 13 38 8 45 -6 45 -13 37 -11 28 -14 20Z',color);
      fill('M-11 7L9 21 -6 15 1 25 -10 23 -12 16Z',near?'#876461':'#483036');
      line('M-10 24L2 31 10 28 M-9 35L1 38 M8 22L12 26','#53353a',1.5);
      group(0,40,b-a,()=>{
        path('M-10 -3L-1 -8 10 -2 8 10 6 31 -7 33 -10 16Z',cuff);
        path('M-11 -1L11 0 10 5 -11 4Z',cuff);
        line('M-10 0L10 1 M-7 7L-4 24 M-7 26L6 23 M-7 30L6 29',rim,1.35);
        line('M7 7L-6 15 7 19 M-8 21L5 14',ink,1.7);
        disk(-6,3,1.3,rim);
        path('M-6 32L5 30 9 37 8 46 4 50 -5 48 -8 42Z',near?shade(-7,32,8,46,'#9b7466','#d8b29c','#b28c7e'):'#765c54');
        line('M4 35L2 42 7 43 M-4 41L-3 46 M-1 42L0 47',ink,1);
        line('M6 35L7 39 M-6 37L-3 36',rim,1.1);
      });
    });
  }

  function torso() {
    const dark=shade(-20,0,20,0,'#242327','#514b4b','#302d30','#534b42');
    path('M-20 -63Q-17 -86 8 -78L18 -69 22 -45 16 -12 24 23 8 33 -20 22 -15 -20Z',dark);
    fill('M-14 -56L16 -39 0 -40 16 -31 -9 -39 -1 -27 -14 -28Z','#231c25');
    line('M13 -60L10 -22 M17 -47L12 -46 M16 -40L11 -39 M15 -33L11 -32','#ca9465',1.3);
    path('M-20 -68L-10 -72 21 -33 18 -22Z','#754838',ink,1.1);
    line('M-14 -68L17 -29','#d7955f',1);
    path('M1 -51L8 -56 14 -48 7 -43Z',null,gold,1.8);
    path('M-19 -18L-6 -19 -12 30 -38 34 -33 24 -43 29Z','#3e2732');
    path('M-16 -16L-3 -12 -10 28 -33 30 -25 22 -30 23Z',shade(-30,23,0,-10,'#917069','#f0d0ad','#855745'));
    line('M-25 25L-13 23 -7 -4','#764849',1.6);
    path('M3 -14L17 -16 23 23 16 20 14 30 5 26Z','#dac0ab');
    fill('M6 -8L16 10 11 7 15 27 6 24Z','#91675a');
    path('M-19 -23Q-5 -17 19 -22L20 -10Q1 -5 -20 -11Z','#4c302d');
    line('M-18 -21Q1 -16 18 -20 M-17 -12Q3 -8 19 -12','#ae7150',1.25);
    for(const x of [-11,-6,0])disk(x,-15,1,gold);
    path('M6 -20L17 -21 17 -12 6 -11Z','#3a2125',gold,2);
    line('M12 -16L18 -16',light,1.3);
    path('M-23 -18L-10 -16 -12 -2 -26 -3Z','#59352b');
    line('M-23 -13L-18 -10 -11 -11','#ba8658',1.4);
    disk(-17,-9,1.5,gold);
  }

  function head() {
    path('M-10 2L12 4 10 28 -11 23Z','#ae6551');
    path('M-16 -11Q-13 -25 7 -22L19 -13 18 -4 20 1 23 5 20 7 19 13 16 18Q13 20 0 14L-14 6Z',
      shade(-8,4,20,2,'#8d6960','#d7b3a0','#e9cdb8'));
    fill('M-12 -7L18 -13 17 -4 13 -2 10 -5 2 4 1 12 -8 4Z','#ad8879');
    path('M-5 2Q-14 -6 -12 4Q-11 11 -5 8','#c8a08d',ink,1.1);
    line('M-9 3L-6 5 -8 6 M16 10L20 10','#763740',1.1);
    if (!pose.blink) {
      fill('M9 0L17 0 15 4 11 3Z','#fff2dd');
      disk(14.7,1.8,2.05,'#38262b');
      disk(15,.9,.75,light);
    }
    line('M9 -4L17 -2 M8 -1Q12 1 17 0',ink,1.4);
    const ivory=shade(-4,-27,6,13,'#4e4744','#332f30','#242226','#17171b');
    path('M-16 12L-25 15 -21 8Q-28 10 -31 4L-25 5 -30 -6 -25 -5Q-31 -11 -30 -15L-24 -13 -26 -20 -20 -19Q-15 -27 -7 -26L-11 -30Q-3 -30 1 -27L7 -29 6 -26Q16 -26 21 -20L29 -18 24 -15Q29 -9 25 -4L21 -10Q20 -4 14 -2L15 -9 5 -2 6 -8 -4 5 -8 -2 -13 3 -16 7 -12 12 -16 10 -13 15Z',ivory);
    fill('M-28 -13Q-17 -11 -7 -22L-15 -12 -10 -14 -19 -6 -13 -6 -17 0 -23 3 -19 -5 -24 -2 -23 -9Z','#201e22');
    fill('M-24 -17Q-9 -30 7 -25L1 -21 9 -22Q-2 -19 -9 -12L-6 -19 -18 -13 -14 -18Z','#4b4441');
    fill('M-5 -12Q4 -19 11 -24Q8 -17 -2 -10L1 -16Z','#514947');
    fill('M12 -23L24 -17 18 -18 21 -12Z','#403a3a');
    line('M-20 3Q-15 -8 -6 -10 M-24 -3Q-12 -9 -9 -16 M-12 -5L-7 -10 M-10 -19Q-16 -11 -25 -11 M-5 -3Q0 -14 9 -17 M4 -6Q13 -16 12 -20 M17 -8L16 -16 M-21 7L-16 3','#211f22',1.15);
    line('M-18 -19Q-9 -28 -3 -26 M4 -25L12 -24 19 -20 M20 -18L23 -16 M21 -14L24 -10','#5a504a',1.55);
    group(-9,-22,Math.sin(wave-.8)*6,()=>{
      path('M15 -2Q0 -11 -7 -20Q-7 -11 2 -5L-4 -5Q-10 -4 -17 -9Q-13 -1 -4 0',ivory,'#493847',1.25);
      line('M-6 -18Q-3 -11 9 -5','#514846',1.4);
    });
  }

  function collar() {
    path('M-25 -81L-21 -94Q-5 -86 21 -86L19 -72 24 -60 10 -59Z','#392731');
    line('M-19 -90L15 -83 17 -75 M10 -78L13 -73','#8f795e',1.5);
    path('M-31 -74Q-27 -86 -19 -84L-6 -80Q7 -71 21 -74L24 -64 19 -57 9 -57 14 -52Q-8 -55 -30 -68Z',
      shade(-16,-84,7,-55,'#292729','#484143','#252327'));
    line('M-24 -82Q-2 -73 8 -70L21 -72 M-4 -67Q10 -61 19 -62','#716353',1.4);
    line('M-21 -77Q-8 -67 16 -67L10 -65 M-8 -64L9 -57','#242226',1.65);
    path('M-26 -67Q-19 -75 -10 -72L10 -62Q-14 -65 -24 -48Z','#4d4440');
    disk(-6,-65,8,ink);
    disk(-6,-65,6.6,gold);
    disk(-6,-65,5,'#703933');
    fill('M-6 -70L-3 -65 -6 -60 -9 -65Z',light);
    disk(-6,-65,1.4,'#cc693e');
  }

  function cape() {
    // Travelling folds. Cloth lags the shoulder, with freer motion at its hem.
    const l=158-Math.max(0,120-h)*.85, sin=Math.sin;
    const ripple=(s)=>s*(9*sin(wave-4*s)+5*sin(wave*2-7*s));
    const edge=(s,w)=>[w+ripple(s),s*l].join(' ');
    const lower=edge(1,-19);
    const vertex=(s,w)=>'L'+edge(s,w);
    const fold=(s,w,v,k)=>'Q'+edge(s,w)+' '+edge(v,k);
    const side=fold(.25,-23,.49,-28)+fold(.77,-39,.91,-33);
    const hem=vertex(.865,-22)+vertex(.99,-29)+vertex(.95,-14)+vertex(.965,-8)+
      vertex(.89,-4)+vertex(.92,-4)+vertex(.86,4)+vertex(.935,3)+vertex(.91,13)+vertex(.98,19);
    path('M-9 -5'+side+'L'+lower+'L'+edge(.91,-8)+vertex(1,15)+vertex(.94,28)+
      vertex(1.05,45)+vertex(1,59)+vertex(1.025,65)+fold(.72,47,.41,42)+'Q33 13 9 0Z',
      shade(2,12,20,164,'#1a191d','#2c282b','#443b39','#221f22'));
    fill('M10 7'+fold(.48,41,1,44)+vertex(.81,40)+vertex(.94,27)+'Z','#211e22');
    line('M20 35'+fold(.51,40,.88,55),'#65564b',1.9);
    path('M-10 -5'+side+hem+fold(.72,25,.52,20)+fold(.35,23,.24,15)+'Q21 15 9 -3Z',
      shade(2,2,-17,157,'#514a45','#2d2a2c','#3f3937','#201f23'));
    fill('M-6 1'+fold(.26,-15,.55,-19)+fold(.77,-32,.9,-29)+
      fold(.78,-26,.63,-16)+fold(.32,-4,.05,4)+'Z','#4c4540');
    fill('M6 3'+fold(.38,13,.55,0)+fold(.72,-6,.94,-8)+
      fold(.72,4,.64,10)+fold(.35,18,.07,11)+'Z','#292629');
    fill('M1 10'+fold(.5,6,.87,-16)+fold(.56,-6,.45,-6)+'Z','#3d3736');
    line('M7 5'+fold(.47,25,.88,15),'#88755b',1.75);
    line('M-5 1'+fold(.28,-20,.45,-25)+fold(.65,-34,.8,-32),'#524943',1.2);
    line('M-6 2'+fold(.15,-3,.32,-16)+'M9 12'+fold(.23,14,.42,9),'#242225',1.45);
    line('M'+edge(.63,-30)+fold(.76,-34,.88,-29),'#8c795d',.75);
    for(let i=0;i<7;i++){
      const s=.59+i*.043;
      line('M'+edge(s,-26)+'L'+edge(s+.012,-21)+'L'+edge(s+.022,-25),'#82715a',.72);
      line('M'+edge(s,15)+'L'+edge(s+.015,11)+'L'+edge(s+.024,16),'#6c5d4d',.65);
    }
    for (let i=0;i<12;i++){
      const u=.35+.046*i;
      disk(14+ripple(u)+3*sin(i*11),u*l,.8+.45*sin(i*12),'#756653');
    }
  }

  const sx=67*Math.sin(lean*rad), sy=-67*Math.cos(lean*rad);
  group(pose.x||0,-h,pose.roll||0,()=>{
    group(sx-13,sy,wind,cape);
    group(sx-14,sy-8,wind+22,()=>{
      const k=7*Math.sin(wave-.5);
      path('M-7 0Q-14 19 -7 43Q-4 63 '+k+' 86L'+(k+5)+' 79 '+(k+12)+' 88Q6 69 2 43Q-2 25 8 0Z',wine);
      line('M-6 7Q-9 30 -4 44L'+(k+2)+' 74','#68564a',1.6);
    });
    group(sx+7+twist*5,sy+1,0,()=>arm(arms[1],false));
    leg(legs[1],false);
    leg(legs[0],true);
    group(0,0,lean,torso);
    group(sx-5-twist*6,sy,0,()=>arm(arms[0],true));
    group(0,0,lean,()=>{
      group(5,-104,nod-lean*.58,head);
      collar();
    });
  });
}

module.exports=paint;
