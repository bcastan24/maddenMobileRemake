"""Generate a local frame scrubber from the supplied footage and Godot --verify-shots."""
import json
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SHOTS = (Path(sys.argv[1]) if len(sys.argv) > 1 else
         Path(os.environ["APPDATA"]) / "Godot/app_userdata/Gridiron Classic/shots")
VIEWS = [
    ("Dropback", [(75,"Formation","36_presnap"),(123,"Set feet","42_pocket")]),
    ("Running", [(94,"Exchange","09_3d_handoff"),(148,"Outside run","37_rush"),(248,"Truck","45_truck")]),
    ("Contact", [(77,"Blocking","39_defense"),(117,"Tackle","38_tackle")]),
    ("Passing", [(135,"Windup","11_pass"),(178,"Flight","43_lob"),(221,"Approach","44_arrival")]),
    ("Camera", [(60,"Route preview","47_routes"),(121,"Pocket","42_pocket")]),
    ("Scoring", [(71,"Approach","37_rush"),(155,"Touchdown","46_score")]),
    ("Pack opening", [(65,"Store","04_store"),(180,"Card backs","20_backs"),(239,"Reveal","07_pack_reveal")]),
]


def measure(path):
    # Keep source cadence including V07's non-zero initial presentation timestamp.
    raw = subprocess.check_output(["ffmpeg","-v","error","-i",str(path),"-vf",
        "scale=128:72,format=gray","-fps_mode","passthrough","-f","rawvideo","-"])
    stride = 128 * 72
    assert len(raw) % stride == 0
    changes = [0]
    for offset in range(stride,len(raw),stride):
        before = raw[offset-stride:offset]
        after = raw[offset:offset+stride]
        changes.append(round(sum(abs(a-b) for a,b in zip(before,after))/stride, 2))
    return changes


clips = []
for i,(label, targets) in enumerate(VIEWS,1):
    path, = (ROOT/"replica/screens").glob(f"V{i:02d}-*.mp4")
    frames = measure(path)
    print(label,len(frames))
    views = []
    for frame, name, shot in targets:
        image = (SHOTS/(shot+".png")).resolve(strict=True)
        views.append([frame,name,image.as_uri()])
    clips.append(dict(label=label,path="screens/"+path.name,changes=frames,views=views))

page = """<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Gridiron Classic | Motion review</title>
<style>
body{background:#09111b;color:#eaf2fb;margin:4vw;font:16px system-ui}
h1{font-size:24px}small,figcaption{color:#96b1ce}figure{margin:0}
section{display:grid;grid-template-columns:1fr 1fr;gap:18px;margin:24px 0}
figcaption{margin-bottom:8px;font-weight:600}img,video{width:100%;aspect-ratio:16/9;background:black}
button,select{border:1px solid #416078;border-radius:5px;padding:10px;color:white;background:#172638;font:inherit;cursor:pointer}
button:hover,button.active{background:#146c91}nav,footer{display:flex;gap:8px;flex-wrap:wrap;align-items:center}
input,canvas{display:block;width:100%;accent-color:#56cefa;margin:8px 0}canvas{height:65px}
output{font-variant-numeric:tabular-nums} @media(max-width:800px){section{grid-template-columns:1fr}}
</style>
<h1>Gridiron Classic &nbsp; / &nbsp; Motion review</h1>
<nav><select aria-label="Clip"></select><footer></footer></nav>
<section><figure><figcaption>REFERENCE VIDEO</figcaption><video muted playsinline></video></figure>
<figure><figcaption>GODOT CAPTURE · Comparable moment</figcaption><img alt="Godot capture"></figure></section>
<nav><button id="prev">−1 frame</button><button id="play">Play / pause</button>
<button id="next">+1 frame</button><output></output></nav>
<canvas width="1200" height="65"></canvas>
<input type="range" aria-label="Frame" min="0" value="0">
<small>Each bar shows the average brightness change from the preceding frame. Camera moves, edits and menus also affect this value. Use the arrow keys to step through the footage. The game image stays fixed until you select another moment.</small>
<script>
const clips=DATA, $=s=>document.querySelector(s), v=$('video'), slider=$('input'), menu=$('select')
let clip, frame=0, step, start
function draw(n){
  frame=Math.max(0,Math.min(clip.changes.length-1,n))
  slider.value=frame
  $('output').textContent='Frame '+frame+' / '+slider.max+'    ·    '+(frame*step).toFixed(3)+' s    ·    Δ '+clip.changes[frame]
  const ctx=$('canvas').getContext('2d'), w=1200/clip.changes.length
  ctx.clearRect(0,0,1200,65)
  clip.changes.forEach((x,i)=>{ctx.fillStyle=i===frame?'#ffbd42':'#4789b2';ctx.fillRect(i*w,65,w-1,i===frame?-65:-Math.min(63,x*4+1))})
}
function seek(n){v.pause();draw(n);v.currentTime=(frame+.25)*step}
function pick(i){
  const [n,label,url]=clip.views[i]
  Array.from($('footer').children).forEach((b,j)=>b.classList.toggle('active',i===j))
  $('img').src=url;seek(n)
}
function load(){
  clip=clips[menu.selectedIndex];v.pause();v.src=clip.path;step=menu.selectedIndex===6?1.001/30:1/30
  slider.max=clip.changes.length-1;$('footer').replaceChildren()
  clip.views.forEach(([,name],i)=>{let b=document.createElement('button');b.textContent=name;b.onclick=()=>pick(i);$('footer').append(b)})
  pick(0)
}
clips.forEach((c,i)=>menu.add(new Option('0'+(i+1)+'  '+c.label,i)))
menu.onchange=load;slider.oninput=()=>seek(+slider.value)
$('#prev').onclick=()=>seek(frame-1);$('#next').onclick=()=>seek(frame+1)
$('#play').onclick=()=>v.paused?v.play():v.pause()
document.onkeydown=e=>{if(e.target!==menu&&['ArrowRight','ArrowLeft'].includes(e.key)){e.preventDefault();seek(frame+(e.key==='ArrowRight'?1:-1))}}
function tick(){if(!v.paused)draw(Math.floor(v.currentTime/step));requestAnimationFrame(tick)}
load();tick()
</script></html>"""
(ROOT/"replica/motion-review.html").write_text(page.replace("DATA",json.dumps(clips)),encoding="utf8")
