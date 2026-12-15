// Run once from the repository with Node.js and @napi-rs/canvas 0.1.100.
// The game uses the resulting PNGs and has no runtime dependency on Node.
const {createCanvas}=require('@napi-rs/canvas');
const fs=require('node:fs');
const path=require('node:path');
const paint=require('./draw.cjs');
const {rest,gait,air,land}=require('./poses.cjs');
const directory=path.resolve(__dirname,'../../assets/characters/hero/motion');
const w=384,h=320,columns=6;
fs.mkdirSync(directory,{recursive:true});

function bake(name,count,loop,sample) {
  if (process.argv[2] && process.argv[2]!==name) return;
  const page=createCanvas(w*columns,h*Math.ceil(count/columns));
  const c=page.getContext('2d');
  const frame=createCanvas(w*2,(h+120)*2);
  const f=frame.getContext('2d');
  c.imageSmoothingQuality='high';
  let top=h,bottom=0,left=w,right=0;
  for(let i=0;i<count;i++) {
    f.clearRect(0,0,frame.width,frame.height);
    f.save();
    f.scale(2,2); f.translate(w/2,304);
    paint(f,sample(i/(loop?count:count-1)));
    f.restore();
    let dy=0;
    if(name==="death"){
      // Ground each rotating pose by its lowest opaque pixel.
      const rgba=f.getImageData(0,0,frame.width,frame.height).data;
      let n=rgba.length-1;
      while(n>0 && rgba[n]<100)n-=4;
      dy=Math.floor(n/(frame.width*4))-607;
    }
    c.drawImage(frame,0,dy,w*2,h*2,(i%columns)*w,Math.floor(i/columns)*h,w,h);
    const data=f.getImageData(0,dy,w*2,h*2).data;
    for(let j=3;j<data.length;j+=4) {
      if(data[j]<35)continue;
      const x=(j>>2)%(w*2), y=Math.floor(j/(w*8));
      left=Math.min(left,x/2);right=Math.max(right,x/2);
      top=Math.min(top,y/2);bottom=Math.max(bottom,y/2);
    }
  }
  console.log(name,count,'bounds',left,top,right,bottom);
  if(left<1||top<1||right>w-2||bottom>h-2)throw Error('Frame clipping: '+name);
  fs.writeFileSync(path.join(directory,name+'.png'),page.toBuffer('image/png'));
}
bake('walk',42,true,t=>gait(t,false));
bake('run',36,true,t=>gait(t,true));
bake('idle',48,true,rest);
bake('jump',24,false,t=>air(.5*t));
bake('fall',24,false,t=>air(.5+.5*t));
bake('land',12,false,land);
const {action,reaction}=require('./poses.cjs');
for(let n=1;n<=3;n++)bake('attack_'+n,18,false,t=>action(t,n));
bake('hurt',18,false,t=>reaction(t,false));
bake('death',30,false,t=>reaction(t,true));
bake('brake',12,false,require('./poses.cjs').brake);
