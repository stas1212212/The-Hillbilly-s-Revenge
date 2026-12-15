// Joint coordinates in artwork pixels. The hip is the origin, +y points down.
// Each leg is [ankle x, ankle y, foot pitch]; arms use two absolute angles.
const tau = 2 * Math.PI;
const rad = Math.PI / 180;
const mix = (a,b,t) => a + (b-a)*t;
const ease = t => t*t*(3-2*t);
const clamp = t => Math.min(1,Math.max(0,t));

function interpolate(keys, t) {
  const j = keys.findIndex(k => k[0] >= t);
  if (j <= 0) return keys[j === 0 ? 0 : keys.length-1].slice(1);
  const a = keys[j-1], b = keys[j];
  const u = (t-a[0])/(b[0]-a[0]);
  return a.slice(1).map((v,i) => {
    const m = i+1;
    const prev = keys[Math.max(0,j-2)], next = keys[Math.min(keys.length-1,j+1)];
    const incoming = (b[m]-prev[m])*(b[0]-a[0])/(b[0]-prev[0]);
    const outgoing = (next[m]-a[m])*(b[0]-a[0])/(next[0]-a[0]);
    return mix(v,b[m],ease(u))+u*(1-u)*((1-u)*incoming-u*outgoing);
  });
}

// Roll about heel/toe rather than rotating the boot through the road.
function planted(x, height, pitch=0) {
  const pivot = pitch > 0 ? 25 : -9;
  const a = pitch*rad;
  return [x+pivot*(1-Math.cos(a))+13*Math.sin(a),
          height-13*Math.cos(a)-pivot*Math.sin(a), pitch];
}

function foot(t, h, fast) {
  const stance = fast ? .34 : .55;
  const stride = fast ? 255 : 210;
  const start = fast ? 45 : 55;
  const end = start-stride*stance;
  const toe = fast ? 42 : 25;
  const heel = fast ? 0 : -9;
  if (t <= stance) {
    const pitch = heel*(1-ease(clamp(t/.11)))+toe*ease(clamp((t-stance+.12)/.12));
    return planted(start-stride*t,h,pitch);
  }
  const release = planted(end,h,toe);
  const contact = planted(start,h,heel);
  return interpolate(fast ? [
    [stance,...release],[.45,-72,74,64],[.57,-87,38,85],[.68,-44,31,78],
    [.79,16,54,42],[.9,64,92,8],[.96,57,106,0],[1,...contact]
  ] : [
    [stance,...release],[.62,-57,h-37,44],[.73,-29,h-42,44],
    [.84,16,h-31,18],[.93,55,h-23,-7],[.977,59,h-20,-11],[1,...contact]
  ], t);
}

function gait(t, fast) {
  const phase = tau*t;
  const h = fast ? 123-12*Math.cos(2*(phase-.90)) : 130.5-5*Math.cos(2*(phase-.33));
  const lead = Math.cos(phase-.32);
  const arm = s => fast ? [26+53*s, -49+37*s] : [7+31*s,-13+35*s];
  return {h, lean: (fast ? 26 : 7)+2*Math.sin(2*phase), nod: 2*Math.sin(2*phase-.8),
    legs:[foot(t,h,fast),foot((t+.5)%1,h,fast)], arms:[arm(lead),arm(-lead)],
    wave:phase, wind:(fast?69:39)+4*Math.sin(2*phase-1), twist:lead};
}

function rest(t) {
  const wave=t*tau;
  const h=134+1.2*Math.sin(wave);
  return {h, wave, lean:2+Math.sin(wave-.5), nod:1.8*Math.sin(wave-.8),
    legs:[planted(-19,h),planted(22,h)], arms:[[12+2*Math.sin(wave),-7],[-8,-14]],
    wind:22+3*Math.sin(wave),twist:0,blink:t>.71 && t<.76};
}

// Ascent and descent share a pose at the apex. Body stays inside the same
// silhouette box even as the trailing foot folds up and the coat floats.
function air(t) {
  const [h,lean,wind,ax,ay,ap,bx,by,bp,arm,fore,back,hand] = interpolate([
    [0,121,14,46, -38,90,35, 36,100,0, -18,-51, 42,2],
    [.23,119,21,51, -75,82,54, 40,54,14, -37,-89, 72,26],
    [.5,124,12,69, -70,55,64, 44,68,20, -6,-72, 58,35],
    [.78,126,5,84, -49,87,35, 40,93,10, 43,3, -52,-65],
    [1,122,9,76, -32,99,24, 35,109,0, 53,12, -36,-39]
  ],t);
  return {h,lean,nod:6*t-4,wind,legs:[[ax,ay,ap],[bx,by,bp]],arms:[[arm,fore],[back,hand]],wave:tau*t,twist:.3};
}

function land(t) {
  const [h,lean,wind] = interpolate([[0,122,11,73],[.32,97,33,47],[.7,116,17,25],[1,134,3,22]],t);
  return {h,lean,wind,nod:3,legs:[planted(-25,h),planted(28,h)],
    arms:[[11+38*(1-t),5-13*t],[-31+23*t,-47+33*t]],wave:t*3,twist:0};
}

module.exports = {rad,interpolate,planted,rest,gait,air,land};

// Short reactions share the rest silhouette. The combo drives the blade arc
// already provided by the level, so timing stays with the combat controller.
function action(t,index) {
  const s=index===2 ? -1 : 1;
  const [weight,lean,upper,fore,wind] = interpolate([
    [0,0,5,25,-22,36],[.19,.45,-9,53,-52,41],
    [.48,1,index===3?38:24,-84-21*s,-92+33*s,71],
    [.65,.94,26,-91+30*s,-98+57*s,74],[1,.26,10,-8,-30,43]
  ],t);
  const h=131-weight*20;
  return {h,lean,nod:0,wind,wave:t*5,twist:0,legs:[planted(-32,h),planted(42,h)],
    arms:[[upper,fore],[14+31*weight,-15+21*weight]]};
}

function reaction(t,fallen) {
  const f=Math.sin(Math.sqrt(t)*Math.PI);
  const h=134-18*f;
  if(!fallen) return {h,lean:2-25*f,wind:24+17*f,nod:-9*f,wave:t*4,twist:0,
    legs:[planted(-19,h),planted(22,h)],arms:[[12-42*f,-7-33*f],[-8,-14-30*f]],blink:f>.4};
  const [height,roll,lean,wind,lx,ly,rx,ry] = interpolate([
    [0,129,0,-8,26,-20,116,23,116],[.28,96,-9,-15,26,-33,76,28,91],
    [.59,73,-43,-18,-9,-10,83,14,105],[.84,28,-88,-1,-4,9,100,4,119],
    [1,24,-90,0,0,7,114,-6,122]
  ],t);
  return {h:height,roll,lean,nod:0,wind,legs:[[lx,ly,0],[rx,ry,0]],
    arms:[[6+25*f,-22],[-14,-24]],blink:true,wave:4*t,twist:0};
}

module.exports.action=action;
module.exports.reaction=reaction;

// Let the shoulders and hem settle for a few frames after releasing sprint.
module.exports.brake = t => {
  const [h,lean,wind,arm,fore] = interpolate([
    [0,116,24,66,43,-31],[.24,112,17,59,27,-22],
    [.7,132,0,28,7,-5],[1,134,1.5,22,12,-7]
  ],t);
  return {h,lean,wind,nod:2*(1-t),wave:tau*t,twist:0,
    arms:[[arm,fore],[-20+12*t,-72+58*t]],
    legs:[planted(-19,h,22*(1-t)),planted(22,h)]};
};
