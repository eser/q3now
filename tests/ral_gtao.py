# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Hidden static and turning camera AO pairs. Run with the private mac_probe_build client."""
from pathlib import Path
import argparse
import json
import csv
import datetime
import re
import statistics
import subprocess
import time
import runpy
import struct

bench = runpy.run_path(str(Path(__file__).with_name("ral-gpu-benchmark.py")))
poses = {"arena1":"846 1478 86 70 18", "arena7":"1250 -210 -210 169 0", "arena17":"453 -873 378 109 0"}


def gpu_conditions(folder, log, api, duration, offset):
    # The sensor records interval ends in CLOCK_UPTIME_RAW. Only include
    # whole sampling periods inside the timed frames, excluding map load.
    if api == "webgpu":
        end = json.loads((folder/"timestamps.json").read_text())["windowEndMs"] / 1000
    else:
        stamp = re.findall(r"([0-9:.]+[+-]\d\d:\d\d) .*frame intervals v1:",log)[-1]
        clock = datetime.time.fromisoformat(stamp)
        now = datetime.datetime.now(clock.tzinfo)
        end = datetime.datetime.combine(now.date(),clock)
        if end > now:
            end -= datetime.timedelta(days=1)
        end = end.timestamp()
    with (folder/"clock.csv").open() as stream:
        readings = list(csv.DictReader(stream))
    selected = [b for a,b in zip(readings,readings[1:])
                if end-duration <= int(a["ns"])/1e9+offset < int(b["ns"])/1e9+offset <= end]
    if not selected:
        raise RuntimeError(f"No complete GPU clock interval in {folder}")
    return {key:statistics.mean(float(r[key]) for r in selected) for key in ("mhz","cpu_busy_pct","thermal")} | {"clock_samples":len(selected)}


def capture(args, api, mode):
    folder = args.output / api / args.arena / mode
    folder.mkdir(parents=True, exist_ok=True)
    enabled = int(mode in ("on", "debug"))
    settings = dict(bench["SETTINGS"], r_lightCache=int(mode != "baked"), fixedtime=8, r_hdr=1,
                    r_bloom=1, cg_drawHUD=1, r_dither=1, r_pinFrameTime=0, r_pinShaderTime=5,
                    r_ao=enabled, r_showAO=int(mode == "debug"))
    width,height = map(int,args.resolution.split("x"))
    settings.update(r_customwidth=width,r_customheight=height,r_renderScale=0)
    if mode == "steady":
        settings["r_lightCacheTemporal"] = 0
    if mode == "unpacked":
        if api != "vulkan":
            raise ValueError("Only Vulkan exposes r_mergeLightmaps")
        settings["r_mergeLightmaps"] = 0
    pos = "setviewpos " + poses[args.arena]
    actions = [["set r_csm 1; set r_shadowModels 1; set r_shadows 1; set r_dlightShadows 1; "
                "set r_dlightShadowTest 0; set cg_drawGun 1", 20],
               ["noclip; " + pos, 100], [pos, 80]]
    if api == "metal":
        actions.insert(0, ["log renderer info", 1])
    if args.live:
        # Exercise both directions after map load without a renderer restart.
        settings.update(r_ao=0, r_showAO=0)
        if api == "vulkan":
            actions[0:0] = [["set r_asyncCompute 0", 4], ["set r_asyncCompute 1", 4]]
        actions[0:0] = [
            ["set r_ao 1; set r_aoQuality 1; set r_aoRadius 8; set r_aoIntensity 0.5; set r_showAO 1", 12],
            ["set r_showAO 0; set r_ao 0", 12],
            ["set r_aoQuality 2; set r_aoRadius 12; set r_aoIntensity 1; "
             f"set r_ao {enabled}; set r_showAO {int(mode=='debug')}", 12],
        ]
    if args.turn:
        actions.append(["set cl_yawspeed 24; +right", 48])
    actions.append(["viewpos", 12])
    if api != "webgpu":
        settings["cg_drawGun"] = 1
    else:
        # The web host reserves a bounded startup command list. Apply gameplay
        # controls after connection and leave room for +map.
        for key in ("r_hdrDisplay", "r_textureMode", "r_renderScale", "r_pinFrameTime", "r_hdrAutoExposure", "con_notifytime"):
            settings.pop(key)
        dynamic = {k:settings.pop(k) for k in list(settings) if k.startswith("cg_")}
        dynamic.update(cg_drawGun=1, con_notifytime=0, r_pinFrameTime=0, r_hdrAutoExposure=0)
        actions.insert(0, ["; ".join(f"set {k} {v}" for k,v in dynamic.items()),10])
    run = bench["browser" if api == "webgpu" else "native"]
    if args.sensor:
        with (folder/"clock.csv").open("w") as stream:
            offset = time.time() - time.monotonic()
            with subprocess.Popen([args.sensor, "150"], stdout=stream) as clock:
                try:
                    rows, fps = run(args, api, folder, settings, actions)
                finally:
                    clock.terminate()
    else:
        rows, fps = run(args, api, folder, settings, actions)
    log = (folder / "log").read_text(errors="replace")
    controls = ("r_ao", "r_showAO", "r_aoRadius", "r_aoQuality", "r_aoIntensity", "r_asyncCompute")
    if any(f"{name} will be changed upon restarting" in log for name in controls):
        raise RuntimeError(f"AO configuration required restart in {folder}")
    if "present failure stage=" in log or "lifecycle failure" in log:
        raise RuntimeError(f"Renderer failure in {folder}")
    if "maps/" + args.arena + ".bsp" not in log:
        raise ValueError("Map not confirmed")
    if struct.unpack(">II",(folder/"frame.png").read_bytes()[16:24]) != (width,height):
        raise ValueError(f"Capture size mismatch in {folder}")
    if api == "vulkan" and f"output={width}x{height} render={width}x{height} capture={width}x{height}" not in log:
        raise ValueError(f"Internal render resolution mismatch in {folder}")
    samples = sum(n for n, _ in rows)
    result = dict(width=width,height=height,api=api, arena=args.arena, mode=mode, turning=args.turn, live=args.live, fps=fps, samples=samples,
                  gpu_ms=sum(n*ms for n,ms in rows)/samples if samples else None)
    if args.sensor:
        result.update(gpu_conditions(folder, log, api, args.frames/fps, offset))
    (folder/"result.json").write_text(json.dumps(result, indent=2)+"\n")
    print(result, flush=True)


def report(root, repeat=None, motion=None, baseline=None):
    import html

    def read_sample(folder):
        row = json.loads((folder/"result.json").read_text())
        log = (folder/"log").read_text(errors="replace")
        if row["api"] == "vulkan":
            times = re.findall(r'(?:gtao_prepare=([\d.]+)\s+)?gtao_horizon=([\d.]+)\s+gtao_denoise=([\d.]+)',log)
            row["ao_samples"] = len(times)
            row["ao_pass_ms"] = statistics.mean(float(a or 0)+float(b)+float(c) for a,b,c in times) if times else None
            if times:
                row["horizon_ms"],row["resolve_ms"] = [statistics.mean(map(float,lane)) for lane in list(zip(*times))[1:]]
                if all(t[0] for t in times):
                    row["prepare_ms"] = statistics.mean(float(t[0]) for t in times)
            row["ibl_draws"] = sum(map(int,re.findall(r'ibl_draws=\d+/f\(total=(\d+)\)',log)))
        elif row["api"] in ("metal", "webgpu"):
            if row["api"] == "metal":
                lanes = [[int(n) for n in re.findall(rf"pass=gtao work={work} scope=stages valid=1 ns=(\d+)", log)]
                         for work in ("prepare", "horizon", "filter")]
                ns = [int(n) for n in re.findall(r"pass=gtao work=prepare-horizon-filter scope=stages valid=1 ns=(\d+)", log)]
            else:
                stamps = json.loads((folder/"timestamps.json").read_text())
                lanes = zip(*(t for t in stamps.get("aoStagesNs", []) if t and len(t)==3))
                ns = [n for n in stamps.get("aoNs", []) if n]
            for key,lane in zip(("prepare_ms","horizon_ms","resolve_ms"),lanes):
                if lane:
                    row[key] = statistics.mean(lane)/1e6
            row["ao_samples"] = len(ns)
            row["ao_pass_ms"] = statistics.mean(ns) / 1e6 if ns else None
        return row

    first = json.loads(next(root.glob("*/*/off/result.json")).read_text())
    width,height = first.get("width",1280), first.get("height",720)
    margin = round(height*70/720)
    body = ['''<!doctype html><html lang="tr"><meta charset=utf-8><title>Wired · GTAO</title>
<style>
body{background:#101419;color:#edeff3;font:16px system-ui;margin:3vw}
p{color:#bac6d1}main{max-width:1660px;margin:auto}
h1,h2{letter-spacing:-.03em}h2{margin-top:48px} h3{color:#9addde}
nav{display:flex;gap:1em;position:sticky;top:0;z-index:2;background:#101419;padding:14px 0}
a{color:#a2ddea}section{display:grid;grid-template-columns:repeat(3,1fr);gap:8px}
img{display:block;width:100%;margin-top:10px}small{color:#bccbd7;font-variant-numeric:tabular-nums}
article{padding:8px 0 20px;border-top:1px solid #45515a}
details{margin:18px 0}summary{cursor:pointer;color:#a2ddea}
.compare{position:relative;margin-top:12px;--split:50%}
.compare img{margin:0}.compare img+img{position:absolute;inset:0;clip-path:inset(0 0 0 var(--split))}
.compare::after{content:"";position:absolute;top:0;bottom:0;left:var(--split);width:1px;background:#eee}
input{width:100%;accent-color:#9addde;margin:14px 0}
@media(max-width:720px){section{grid-template-columns:1fr}}
</style><main><h1>Wired · GTAO</h1><p>''' + f'{width} × {height}' + ''' · 400 kare · Gizli arka plan. Metal aşamaları piksel işleme süresini gösterir. WebGPU geçişleri örtüşebilir. GTAO toplamı ilk başlangıç ve son bitiş arasındaki süredir.</p>
<p>İlk iki sütun oyun görüntüsü. Sağda tanı için zorla üretilen AO katmanı var. Süreler toplam GPU süresini gösteriyor. Tanı görünümü farklı çıktı işlemleri kullandığından tek başına AO süresini vermez.</p>
<nav>'''+''.join(f'<a href="#{m}">{m}</a>' for m in poses)+'</nav>']
    results = []
    previous = {}
    if baseline:
        metrics = baseline/"metrics.json"
        entries = (json.loads(metrics.read_text()) if metrics.exists()
                   else [read_sample(path.parent) for path in baseline.glob("*/*/on/result.json")])
        for entry in entries:
            if (entry.get("width",1280),entry.get("height",720)) != (width,height):
                raise ValueError(f"Baseline size mismatch in {baseline}")
            if entry["mode"]=="on" and not entry.get("turning") and entry.get("run")!="motion":
                previous.setdefault((entry["api"],entry["arena"]), entry)
    for arena in poses:
        body.append(f'<h2 id="{arena}">{arena}</h2>')
        pairs = []
        for api in ("vulkan", "metal", "webgpu", "opengl"):
            base = root / api / arena
            folders = [base / mode for mode in ("off", "on", "debug")]
            if not all((p/"result.json").exists() for p in folders):
                body.append(f'<p>{api} · Ölçüm yok</p>')
                continue
            body.append(f'<article><h3>{api}</h3><section>')
            raw = []
            order = "AB" if (folders[0]/"result.json").stat().st_mtime < (folders[1]/"result.json").stat().st_mtime else "BA"
            rows = []
            for folder,label in zip(folders,("Kapalı","Açık","AO katmanı")):
                row = read_sample(folder)
                row["run"] = order
                results.append(row)
                rows.append(row)
                image = folder/"frame.png"
                url = html.escape(image.relative_to(root).as_posix())
                timing = f'{row["gpu_ms"]:.3f} ms' if row["gpu_ms"] else "—"
                if "mhz" in row:
                    timing += f' · {row["mhz"]:.0f} MHz · CPU %{row["cpu_busy_pct"]:.1f}'
                body.append(f'<div>{label}<br><small>{row["fps"]:.2f} FPS · {timing} · {row["samples"]} GPU örneği</small><a href="{url}"><img src="{url}" alt="{label}"></a></div>')
                raw.append(subprocess.check_output(["ffmpeg","-v","error","-i",image,"-vf",f"crop=iw:ih-{margin*2}:0:{margin}","-pix_fmt","rgb24","-f","rawvideo","-"]))
            if len(raw[0]) != width*(height-2*margin)*3 or len(set(map(len,raw))) != 1:
                raise ValueError(f"{base} inconsistent capture extents")
            same = raw[0] == raw[1]
            rows[1]["mean_abs_rgb_8bit"] = sum(abs(a-b) for a,b in zip(*raw[:2]))/len(raw[0])
            if raw[1] == raw[2]:
                raise ValueError(f"{base} missing debug output")
            note = "Önce kapalı, sonra açık." if order == "AB" else "Önce açık, sonra kapalı."
            if arena == "arena17" and (width, height) == (2560, 1440):
                # Fixed camera. The left wall also differs with AO disabled.
                controls = []
                for name in ("baked","steady","unpacked"):
                    folder = base / name
                    if (folder/"result.json").exists():
                        control = read_sample(folder)
                        if control["turning"] or (control["width"],control["height"]) != (width,height):
                            raise ValueError(f"Incompatible wall control in {folder}")
                        control["run"] = "control"
                        controls.append((folder,control))
                        results.append(control)
                for folder, row in [*zip(folders[:2], rows[:2]), *controls]:
                    gray = subprocess.check_output([
                        "ffmpeg", "-v", "error", "-i", folder/"frame.png",
                        "-vf", "crop=400:64:0:420,format=gray", "-f", "rawvideo", "-"])
                    row["wall_luma"] = statistics.mean(gray)
                note += f' Sol duvar parlaklığı {rows[0]["wall_luma"]:.2f} → {rows[1]["wall_luma"]:.2f} / 255.'
                for folder,control in controls:
                    label = {"baked":"Işık önbelleği kapalı", "steady":"Zamansal ışık güncellemesi kapalı",
                             "unpacked":"Lightmap birleştirme kapalı"}[control["mode"]]
                    note += f' <a href="{folder.relative_to(root)}/frame.png">{label}</a> (GTAO kapalı) {control["wall_luma"]:.2f} / 255.'
            if same:
                note += " Orta bölgede tüm pikseller aynı."
            note += f' Orta bölgede ortalama mutlak RGB farkı {rows[1]["mean_abs_rgb_8bit"]:.3f} / 255.'
            print(api,arena,note,rows[1].get("ao_pass_ms"))
            if rows[1].get("ao_pass_ms") is not None:
                note += f' GTAO ve filtre süresi {rows[1]["ao_pass_ms"]:.3f} ms ({rows[1]["ao_samples"]} ölçüm).'
            if all(key in rows[1] for key in ("prepare_ms","horizon_ms","resolve_ms")):
                note += f' Hazırlık {rows[1]["prepare_ms"]:.3f}, ufuk {rows[1]["horizon_ms"]:.3f}, filtre {rows[1]["resolve_ms"]:.3f} ms.'
            if all(r["gpu_ms"] for r in rows[:2]):
                note += f' Toplam GPU farkı {rows[1]["gpu_ms"]-rows[0]["gpu_ms"]:+.3f} ms.'
            old = previous.get((api,arena))
            if old:
                note += f'<br>Önceki sürüm açıkken {old["fps"]:.2f} FPS / {old["gpu_ms"]:.3f} ms.'
                if old.get("ao_pass_ms") and rows[1].get("ao_pass_ms"):
                    note += f' GTAO geçişleri {old["ao_pass_ms"]:.3f} → {rows[1]["ao_pass_ms"]:.3f} ms.'
                    if api == "vulkan" and all(lane in r for lane in ("horizon_ms","resolve_ms") for r in (old,rows[1])):
                        note += f' Hazırlık ve ufuk araması {old.get("prepare_ms",0)+old["horizon_ms"]:.3f} → {rows[1].get("prepare_ms",0)+rows[1]["horizon_ms"]:.3f} ms.'
                        note += f' Filtre {old["resolve_ms"]:.3f} → {rows[1]["resolve_ms"]:.3f} ms.'
                if old.get("mean_abs_rgb_8bit") is not None:
                    note += f' Önceki ortalama mutlak RGB farkı {old["mean_abs_rgb_8bit"]:.3f} / 255.'
            delta = base/"difference.png"
            subprocess.run(["ffmpeg","-v","error","-y","-i",folders[0]/"frame.png","-i",folders[1]/"frame.png",
                            "-filter_complex","format=gbrp[a];[1:v]format=gbrp[b];[a][b]blend=all_expr='min(255,abs(A-B)*10)'",delta],check=True)
            note += f' <a href="{delta.relative_to(root)}">Mutlak fark ×10</a>'
            if motion:
                paths = [motion/api/arena/mode for mode in ("off","on")]
                if all((path/"result.json").exists() for path in paths):
                    note += '<br>Kamera dönerken'
                    for path,label in zip(paths,("Kapalı","Açık")):
                        moving = read_sample(path)
                        if not moving["turning"]:
                            raise ValueError(f"Expected a camera turn in {path}")
                        moving["run"]="motion"
                        results.append(moving)
                        image = base/("turn-"+path.name+".png")
                        image.write_bytes((path/"frame.png").read_bytes())
                        note += f' · <a href="{image.relative_to(root)}">{label}</a> {moving["fps"]:.2f} FPS / {moving["gpu_ms"]:.3f} ms'
            comparisons = list(rows[:2])
            if repeat:
                for mode,label in (("on","Açık"), ("off","Kapalı")):
                    path = repeat / api / arena / mode / "result.json"
                    if path.exists():
                        again = read_sample(path.parent)
                        if again["turning"] or (again["width"],again["height"]) != (width,height):
                            raise ValueError(f"Incompatible repeat in {path}")
                        again["run"] = "BA"
                        comparisons.append(again)
                        results.append(again)
                        note += f' · Tekrar {label} {again["fps"]:.2f} FPS / {again["gpu_ms"]:.3f} ms'
                        if "mhz" in again:
                            note += f' · {again["mhz"]:.0f} MHz · CPU %{again["cpu_busy_pct"]:.1f}'
                        if again.get("ao_pass_ms") is not None:
                            note += f' (GTAO {again["ao_pass_ms"]:.3f} ms)'
            clocks = [r for r in comparisons if r.get("mhz") and r.get("gpu_ms")]
            # Select by frequency only. Never pick a pair by its measured cost.
            pairs_by_clock = [(abs(a["mhz"]-b["mhz"])/min(a["mhz"],b["mhz"]),a,b)
                              for a in clocks if a["mode"]=="off"
                              for b in clocks if b["mode"]=="on"]
            if pairs_by_clock:
                gap,a,b = min(pairs_by_clock, key=lambda pair:pair[0])
                note += f'<br>En yakın GPU frekansları {a["mhz"]:.0f} → {b["mhz"]:.0f} MHz (%{gap*100:.1f} fark).'
                if gap <= .05:
                    note += f' Kapalı ({a["run"]}) → açık ({b["run"]}) {a["fps"]:.2f} → {b["fps"]:.2f} FPS, {a["gpu_ms"]:.3f} → {b["gpu_ms"]:.3f} ms.'
                else:
                    note += ' Frekans farkı %5 üzeri. GPU süreleri doğrudan karşılaştırılamıyor.'
            body.append(f'</section><p>{note}</p></article>')
            body.append(f"""<details><summary>Kaydırarak karşılaştır · {arena} · {api}</summary>
<p>Sol taraf kapalı, sağ taraf açık. Ok tuşlarıyla ayarlayabilir veya Home ve End ile iki görüntü arasında geçiş yapabilirsin.</p>
<div class="compare"><img loading="lazy" src="{api}/{arena}/off/frame.png" alt="GTAO kapalı">
<img loading="lazy" src="{api}/{arena}/on/frame.png" alt="GTAO açık"></div>
<input type="range" aria-label="Karşılaştırma çizgisi" value="50" oninput="this.previousElementSibling.style.setProperty('--split',this.value+'%')">
<a href="{api}/{arena}/pair.png">Tam boy yan yana</a></details>""")
            pair = base/"pair.png"
            subprocess.run(["ffmpeg","-y","-v","error","-i",folders[0]/"frame.png","-i",folders[1]/"frame.png","-filter_complex","hstack",pair],check=True)
            pairs.append(pair)
        if pairs:
            inputs = [v for path in pairs for v in ("-i",path)]
            stack = "".join(f"[{i}:v]scale=1280:360[im{i}];" for i in range(len(pairs)))
            stack += "".join(f"[im{i}]" for i in range(len(pairs)))+f"vstack=inputs={len(pairs)}"
            if len(pairs)>1:
                subprocess.run(["ffmpeg","-y","-v","error",*inputs,"-filter_complex",stack,root/(arena+".png")],check=True)
            if arena == "arena17" and (width, height) == (2560, 1440) and len(pairs) > 1:
                crops = "".join(
                    f"[{i}:v]split[l{i}][r{i}];[l{i}]crop=500:324:0:280[a{i}];"
                    f"[r{i}]crop=500:324:{width}:280[b{i}];[a{i}][b{i}]hstack[row{i}];"
                    for i in range(len(pairs)))
                crops += "".join(f"[row{i}]" for i in range(len(pairs))) + f"vstack=inputs={len(pairs)}"
                subprocess.run(["ffmpeg", "-y", "-v", "error", *inputs,
                                "-filter_complex", crops, root/"wall.png"], check=True)
                labels = " / ".join(pair.parent.parent.name for pair in pairs)
                body.append(f'<h3>Sol duvar · {labels}</h3><p>Solda kapalı, sağda açık.</p><img src="wall.png" alt="Sol duvar">')
    debug = [root / api / arena / "debug/frame.png" for arena in poses for api in ("vulkan","metal","webgpu")]
    if all(path.exists() for path in debug):
        inputs = [v for path in debug for v in ("-i",path)]
        subprocess.run(["ffmpeg","-v","error","-y",*inputs,"-filter_complex",
                        "xstack=inputs=9:grid=3x3,scale=1440:-1",root/"debug.png"],check=True)
        body.append('<h2>AO · Vulkan / Metal / WebGPU</h2><p>Satırlar arena1, arena7 ve arena17. Üçü de uzak örneklerde yarım çözünürlüklü derinlik kullanıyor. Vulkan güneş yönünde ek temas gölgeleri hesaplayabiliyor.</p><img src="debug.png" alt="AO">')
    (root/"index.html").write_text("".join(body)+"</main></html>",encoding="utf-8")
    (root/"metrics.json").write_text(json.dumps(results,indent=2)+"\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--resolution", choices=["1280x720","2560x1440"], default="1280x720")
    parser.add_argument("--engine", type=Path)
    parser.add_argument("--report", action="store_true", help="Build comparison sheets from completed runs with ffmpeg")
    parser.add_argument("--baseline", type=Path, help="Prior static report directory")
    parser.add_argument("--repeat", type=Path, help="Optional reverse-order run directory for --report")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--apis", nargs="+", choices=("vulkan","metal","opengl","webgpu"), default=["vulkan","metal"])
    parser.add_argument("--maps", nargs="+", choices=poses, default=list(poses))
    parser.add_argument("--modes", nargs="+", choices=["off","on","debug","baked","steady","unpacked"], default=["off","on","debug"])
    parser.add_argument("--motion", type=Path, help="Optional --turn comparison directory for --report")
    parser.add_argument("--sensor", type=Path, help="mac_gpu_clock executable for timed-window GPU and CPU samples")
    parser.add_argument("--live", action="store_true", help="Toggle AO and its debug route during warmup")
    parser.add_argument("--turn", action="store_true", help="Hold +right through capture and timing")
    parser.add_argument("--chrome")
    parser.add_argument("--web-build", type=Path, default=bench["BUILD"],
                        help="Pinned browser build containing WASM, JS and browser-content")
    parser.add_argument("--scale", type=int, default=2)
    parser.set_defaults(frames=400, install=None, lighting=True, vk_split=None, arena1=True,
                        webgpu_fps_limit=0, webgpu_frames_in_flight=2, webgpu_windowed=False,
                        webgpu_throughput=False)
    args = parser.parse_args()
    if args.report:
        report(args.output, args.repeat, args.motion, args.baseline)
        raise SystemExit
    if not args.engine:
        parser.error("--engine is required for capture")
    for api in args.apis:
        for args.arena in args.maps:
            for mode in args.modes:
                capture(args, api, mode)
