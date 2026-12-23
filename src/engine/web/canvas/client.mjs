// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
import boot from "./app.mjs";
import {createScene} from "./canvas.mjs";

const host = document.querySelector("main");
if (new URLSearchParams(location.search).get("portrait")==="1") {
    host.style.width="min(100vw,46dvh)";
}
const message = document.querySelector("output");
const [world, hud] = host.querySelectorAll("canvas");
const saveKey = "wired." + host.dataset.app + ".save";
let stopped = false;
function report(error) {
    stopped = true;
    console.error(error);
    message.hidden = false;
    message.textContent = error.message;
}

async function loadArt() {
    const response=await fetch(new URL("./canvas.bin",import.meta.url));
    if (!response.ok) throw Error("Arayüz yüklenemedi.");
    const data=await response.arrayBuffer(), view=new DataView(data);
    const art=new Map();
    for (let at=0;at<data.byteLength;) {
        const name=new TextDecoder().decode(new Uint8Array(data,at,32)).split("\0")[0];
        const size=view.getUint32(at+32,true);
        at+=36;
        const bytes=data.slice(at,at+size);
        at+=size;
        if (name==="font") {
            const font=await new FontFace("CanvasDisplay",bytes).load();
            document.fonts.add(font);
        } else art.set(name,await createImageBitmap(new Blob([bytes],{type:"image/png"})));
    }
    return art;
}

async function launch() {
    const art=await loadArt();
    const ctx=hud.getContext("2d");
    let width;
    function fit() {
        width=Math.round(720*host.clientWidth/host.clientHeight);
        const scale=width<680 ? 2 : 1;
        world.width=hud.width=width*scale;
        world.height=hud.height=720*scale;
        ctx.setTransform(scale,0,0,scale,(width/2-640)*scale,0);
        ctx.textAlign="center";
        ctx.textBaseline="middle";
    }
    fit();
    const scene=await createScene(world,report);
    new ResizeObserver(()=>{
        if (width!==Math.round(720*host.clientWidth/host.clientHeight)) {
            fit();
            scene.resize();
        }
    }).observe(host);
    const app = await boot({
        submit(kind, text, heap, at) {
            if (kind) {
                const values = heap.subarray(at, at + 12);
                if (kind === 1) scene.begin(values);
                else scene.mesh(text, values);
                return;
            }
            const x = heap[at], y = heap[at+1], size = heap[at+2];
            if (text?.startsWith("@")) {
                const height=heap[at+4];
                const [name,angle]=text.slice(1).split("/");
                ctx.save();
                ctx.translate(x,y);
                if (angle) ctx.rotate(Number(angle)*Math.PI/180);
                if (name.startsWith("*")) {
                    ctx.beginPath(); ctx.arc(0,0,size/2,0,Math.PI*2); ctx.clip();
                }
                ctx.drawImage(art.get(name.replace(/^\*/,"")),-size/2,-height/2,size,height);
                ctx.restore();
                return;
            }
            if (text?.startsWith("~")) {
                const gradient=ctx.createRadialGradient(x,y,0,x,y,size);
                gradient.addColorStop(0,"#"+text.slice(1));
                gradient.addColorStop(.68,"#"+text.slice(1));
                gradient.addColorStop(1,"#"+text.slice(1,7)+"00");
                ctx.fillStyle=gradient;
                ctx.fillRect(x-size,y-size,2*size,2*size);
                return;
            }
            ctx.fillStyle = "#" + heap[at+4].toString(16).padStart(6,"0");
            if (text === null) ctx.fillRect(x,y,size,heap[at+3]);
            else {
                ctx.font = size + "px CanvasDisplay,system-ui";
                ctx.lineJoin="round";
                ctx.lineWidth=Math.max(1.4,size*.125);
                ctx.strokeStyle="#412607";
                ctx.strokeText(text,x,y);
                ctx.fillText(text,x,y);
            }
        }
    });
    const start = app.cwrap("wired_boot","number",["string"]);
    const tick = app.cwrap("wired_tick","string",["string"]);
    let save = "";
    try { save = localStorage.getItem(saveKey) || ""; } catch {}
    if (!start(save.slice(0,1024))) throw Error("Oyun başlatılamadı.");
    const actions = [];
    let x = 640, y = 360;
    function point(event) {
        const r = hud.getBoundingClientRect();
        x = Math.max(0,Math.min(1279,Math.floor(640+width*((event.clientX-r.left)/r.width-.5))));
        y = Math.max(0,Math.min(719,Math.floor((event.clientY-r.top)*720/r.height)));
    }
    function enqueue(key) {
        if (actions.length<32) actions.push([x,y,key]);
    }
    let press=null;
    host.addEventListener("pointermove",event=>{
        point(event);
        if (press && press.id===event.pointerId && Math.abs(y-press.y)>=19) {
            enqueue(y<press.y ? 6 : 7);
            press.y=y;
        }
    });
    host.addEventListener("lostpointercapture",()=>{press=null;});
    host.addEventListener("pointerdown",event=>{
        if (event.button!==0) return;
        point(event);
        press={id:event.pointerId,y};
        host.setPointerCapture(event.pointerId);
        enqueue(1);
    });
    host.addEventListener("pointerup",()=>{ if (press) enqueue(8); press=null; });
    host.addEventListener("pointercancel",()=>{ enqueue(8); press=null; });
    const keys = new Map(Object.entries({Escape:2,ArrowUp:3,ArrowLeft:3,ArrowDown:4,
        ArrowRight:4,Tab:4,Enter:5," ":5,1:11,2:12,3:13,4:14,5:15}));
    window.addEventListener("keydown",event=>{
        if (event.metaKey || event.ctrlKey || event.altKey || !keys.has(event.key)) return;
        event.preventDefault();
        if (!event.repeat) enqueue(keys.get(event.key));
    });
    let last = performance.now();
    document.addEventListener("visibilitychange",()=>{ last=performance.now(); actions.length=0; });
    function frame(now) {
        if (stopped) return;
        try {
            const dt = Math.max(0,Math.floor(now-last));
            last += dt;
            ctx.clearRect(0,0,1280,720);
            const input = actions.shift() || [x,y,0];
            const next = tick([Math.min(dt,100),...input,Math.floor(Date.now()/1000),width].join(" "));
            if (next==="!error") throw Error("Oyun sahnesi çizilemedi.");
            if (next) {
                try { localStorage.setItem(saveKey,next); }
                catch { console.warn("Kayıt saklanamadı."); }
            }
            scene.render();
            message.hidden=true;
            requestAnimationFrame(frame);
        } catch(error) { report(error); }
    }
    requestAnimationFrame(frame);
}
launch().catch(report);
