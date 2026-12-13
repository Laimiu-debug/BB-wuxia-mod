"""Pack the hand-painted 山河行路 sheets into game resources. FFmpeg does all PNG transforms."""
from pathlib import Path
import subprocess
import sys

from compile_wuxia_brushes import write_brush_binary

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "art/wx_huajuan"
MOD = ROOT / "mod_wuxia"
GFX = MOD / "gfx"
ITEMS = GFX / "ui/items/armor"
STAGE = ROOT / "dist/wx_qa/wx_shanlu"
STROKES = ("edge", "saber", "point", "cross", "weight", "sweep", "palm", "shaft",
           "miss", "block", "split", "pair")
CLOTHES = ("town", "escort", "watch", "steel", "frontier", "sect")
SIZE = (1024, 512)


def ff(*args):
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
                    "-filter_complex_threads", "1", *map(str, args)], check=True)


def still(name):
    return ["-frames:v", "1", "-update", "1", str(name)]


def brushes(name, records, effects=False):
    write_brush_binary(str(MOD / "brushes" / (name + ".brush")), "gfx/" + name + ".png",
                       SIZE, records, is_effect_sheet=effects)
    print(name, len(records))


def strokes():
    name = "wx_river_fx_0"
    ff("-i", ART / "wx_river_strokes.png", "-filter_complex",
       "[0:v]format=rgba,scale=512:342:flags=lanczos,format=rgba,vflip,split[a][b];"
       "[b]hflip[c];[a][c]hstack=inputs=2,pad=1024:512:0:0:color=black@0[tex]",
       "-map", "[tex]", *still(GFX / (name + ".png")))
    recs = []
    for i, key in enumerate(STROKES):
        row, col = divmod(i, 4)
        for flip in (False, True):
            x = (7 - col if flip else col) * 128 + 1
            y = (271, 172, 67)[row] - 36
            sid = "wx_river_" + key + ("_L" if flip else "")
            recs.append(dict(id=sid, w=126, h=72, ox=0, oy=18, avg_rgba=(0, 0, 0, 0),
                             src_rel="effects\\" + sid + ".png",
                             uv_quad=(x/1024, (x+126)/1024, y/512, (y+72)/512, -63., 63., -36., 36.)))
    brushes(name, recs, True)


def bounds(a):
    # Read only the alpha mask to find painted extents and inter-sprite gutters.
    import numpy as np
    def bands(x):
        return np.flatnonzero(np.diff([0, *((x > 52).sum(axis=0) >= 4), 0])).reshape(-1, 2)
    rows = [r for r in bands(a.T) if r[1] - r[0] > 100]
    assert len(rows) == 2, rows
    for y1, y2 in rows:
        v = a[y1:y2]
        cols = [c for c in bands(v) if c[1] - c[0] > 150]
        assert len(cols) == 3, cols
        for x1, x2 in cols:
            ys = np.flatnonzero((v[:, x1:x2] > 52).sum(axis=1) > 3)
            yield tuple(map(int, (x2-x1+4, ys[-1]-ys[0]+5, x1-2, y1+ys[0]-2)))


def clothes():
    import numpy as np
    from PIL import Image
    name, recs, pack, layers = "wx_waycoats_0", [], [], []
    stage = STAGE / "wx_coats"
    stage.mkdir(parents=True, exist_ok=True)
    for group, key in enumerate(CLOTHES):
        src = ART / ("wx_robe_" + key + ".png")
        alpha = np.asarray(Image.open(src))[:, :, 3]
        for part, (cw, ch, cx, cy) in enumerate(bounds(alpha)):
            index = 1 + group * 3 + part % 3
            sid = "wx_waycoat_%02d" % index + ("_worn" if part >= 3 else "")
            w, h = (100, 71) if 7 <= index <= 15 else (96, 68)
            j = len(layers)
            x, y = (j % 9) * 110 + 5, (j // 9) * 82 + 5
            tile = stage / (sid + ".png")
            ff("-i", src, "-filter_complex",
               f"[0:v]format=rgba,crop={cw}:{ch}:{cx}:{cy}:exact=1,split[a][b];"
               f"[a]scale={w}:{h}:flags=lanczos,format=rgba,setsar=1,vflip[atlas];"
               f"[b]scale=64:{46 if h == 68 else 48}:flags=lanczos,format=rgba,setsar=1,split[c][d];"
               "[c]pad=70:70:(ow-iw)/2:(oh-ih)/2:color=black@0[small];"
               "[d]pad=70:140:(ow-iw)/2:(oh-ih)/2:color=black@0[large]",
               "-map", "[atlas]", *still(tile),
               "-map", "[small]", *still(ITEMS / (sid + "_70x70.png")),
               "-map", "[large]", *still(ITEMS / (sid + ".png")))
            pack.extend(["-i", tile])
            layers.append(f"{x}_{y}")
            pix = np.asarray(Image.open(tile))
            avg = tuple(int(n) for n in pix[pix[:, :, 3] > 16].mean(axis=0))
            rec = dict(id=sid, w=128, h=164, ox=0, oy=35, avg_rgba=avg, src_rel="entity\\" + sid + ".png",
                       uv_quad=(x/1024, (x+w)/1024, y/512, (y+h)/512, -w/2, w/2, -53., h-53.))
            recs.extend([rec, dict(rec, id=sid + "_injured")])
    n = len(layers)
    ff(*pack, "-filter_complex", "".join(f"[{i}:v]" for i in range(n)) +
       f"xstack=inputs={n}:layout=" + "|".join(layers) +
       ":fill=black@0,format=rgba,pad=1024:512:0:0:color=black@0[tex]", "-map", "[tex]",
       *still(GFX / (name + ".png")))
    brushes(name, recs)



LANDMARKS = ("ferry", "herbs", "forge", "tower", "well", "stage")


def landmarks():
    import numpy as np
    from PIL import Image
    name, recs, pack, layers = "wx_wayside_0", [], [], []
    src = ART / "wx_wayside_map.png"
    alpha = np.asarray(Image.open(src))[:, :, 3]
    stage = STAGE / "wx_sites"
    stage.mkdir(parents=True, exist_ok=True)
    icon_dir = GFX / "ui/wx_wayside"
    icon_dir.mkdir(exist_ok=True)
    for i, (cw, ch, cx, cy) in enumerate(bounds(alpha)):
        sid = "wx_way_" + LANDMARKS[i]
        w, h = ((122, 103), (118, 105), (126, 102), (104, 116), (110, 102), (119, 103))[i]
        tile = stage / (sid + ".png")
        ff("-i", src, "-filter_complex", f"[0:v]format=rgba,crop={cw}:{ch}:{cx}:{cy}:exact=1,split[a][b];"
           f"[a]scale={w}:{h}:flags=lanczos,format=rgba,setsar=1,vflip[atlas];"
           "[b]scale=72:66:force_original_aspect_ratio=decrease:flags=lanczos,format=rgba,setsar=1,"
           "pad=74:68:(ow-iw)/2:(oh-ih)/2:color=black@0[icon]",
           "-map", "[atlas]", *still(tile), "-map", "[icon]", *still(icon_dir / (sid + ".png")))
        pack.extend(["-i", tile])
        x, y = i * 148 + 5, 4
        layers.append(f"{x}_{y}")
        pix = np.asarray(Image.open(tile))
        avg = tuple(int(n) for n in pix[pix[:, :, 3] > 16].mean(axis=0))
        recs.append(dict(id=sid, w=164, h=124, ox=0, oy=0, avg_rgba=avg, src_rel="world\\" + sid + ".png",
                         uv_quad=(x/1024, (x+w)/1024, y/128, (y+h)/128, -w/2, w/2, -h/2, h/2)))
    ff(*pack, "-filter_complex", "".join(f"[{i}:v]" for i in range(6)) +
       "xstack=inputs=6:layout=" + "|".join(layers) +
       ":fill=black@0,format=rgba,pad=1024:128:0:0:color=black@0[tex]", "-map", "[tex]",
       *still(GFX / (name + ".png")))
    write_brush_binary(str(MOD / "brushes" / (name + ".brush")), "gfx/" + name + ".png", (1024, 128), recs)
    print(name, len(recs))



def mantles():
    import numpy as np
    from PIL import Image
    name, recs, pack, layers = "wx_waymantles_0", [], [], []
    src = ART / "wx_waymantles.png"
    alpha = np.asarray(Image.open(src))[:, :, 3]
    stage = STAGE / "wx_mantles"
    stage.mkdir(parents=True, exist_ok=True)
    icon_dir = GFX / "ui/wx_wayside"
    icon_dir.mkdir(exist_ok=True)
    for i, (cw, ch, cx, cy) in enumerate(bounds(alpha)):
        sid = "wx_wrap_" + LANDMARKS[i]
        w, h = 49, 47
        tile = stage / (sid + ".png")
        ff("-i", src, "-filter_complex", f"[0:v]format=rgba,crop={cw}:{ch}:{cx}:{cy}:exact=1,split[a][b];"
           f"[a]scale={w}:{h}:flags=lanczos,format=rgba,setsar=1,vflip[atlas];"
           "[b]scale=116:120:force_original_aspect_ratio=decrease:flags=lanczos,format=rgba,setsar=1,"
           "pad=124:124:(ow-iw)/2:(oh-ih)/2:color=black@0[icon]",
           "-map", "[atlas]", *still(tile), "-map", "[icon]", *still(icon_dir / (sid + ".png")))
        pack.extend(["-i", tile])
        x, y = (i % 3) * 64 + 5, (i // 3) * 64 + 6
        layers.append(f"{x}_{y}")
        pix = np.asarray(Image.open(tile))
        avg = tuple(int(n) for n in pix[pix[:, :, 3] > 16].mean(axis=0))
        recs.append(dict(id=sid, w=128, h=164, ox=0, oy=35, avg_rgba=avg, src_rel="entity\\" + sid + ".png",
                         uv_quad=(x/256, (x+w)/256, y/128, (y+h)/128, -47., w-47., 16.-h, 16.)))
    ff(*pack, "-filter_complex", "".join(f"[{i}:v]" for i in range(len(layers))) +
       f"xstack=inputs={len(layers)}:layout=" + "|".join(layers) +
       ":fill=black@0,format=rgba,pad=256:128:0:0:color=black@0[tex]", "-map", "[tex]",
       *still(GFX / (name + ".png")))
    write_brush_binary(str(MOD / "brushes" / (name + ".brush")), "gfx/" + name + ".png", (256, 128), recs)
    print(name, len(recs))


def scenes():
    target = GFX / "ui/wx_wayside"
    target.mkdir(exist_ok=True)
    # Preserve the focal faces in both the ultra-wide and 3:1 painted originals.
    windows = ((0, 34, 1536, 412), (0, 518, 1536, 412),
               (484, 3, 1320, 354), (216, 366, 1320, 354),
               (0, 43, 1536, 412), (0, 550, 1536, 412))
    for i, key in enumerate(LANDMARKS):
        src = ART / f"wx_wayside_{i // 2 + 1}.png"
        x, y, w, h = windows[i]
        ff("-i", src, "-vf", f"crop={w}:{h}:{x}:{y},scale=1044:280:flags=lanczos,setsar=1,format=rgb24",
           *still(target / ("wx_scene_" + key + ".png")))
    ff("-i", ART / "wx_camp_scroll.png", "-vf", "crop=2172:582:0:78,scale=1044:280:flags=lanczos,setsar=1,format=rgb24",
       *still(target / "wx_scene_camp.png"))
    print("wx_wayside", len(windows) + 1)



def keepsakes():
    target = GFX / "ui/wx_wayside"
    target.mkdir(exist_ok=True)
    import numpy as np
    from PIL import Image
    src = ART / "wx_keepsakes.png"
    a = np.asarray(Image.open(src))[:, :, 3]
    for key, (cw, ch, cx, cy) in zip(LANDMARKS, bounds(a)):
        ff("-i", src, "-vf", f"format=rgba,crop={cw}:{ch}:{cx}:{cy}:exact=1,"
           "scale=108:104:force_original_aspect_ratio=decrease:flags=lanczos,format=rgba,setsar=1,"
           "pad=112:108:(ow-iw)/2:(oh-ih)/2:color=black@0",
           *still(target / ("wx_token_" + key + ".png")))
    print("wx_keepsakes", len(LANDMARKS))



SEALS = ("return", "opening", "offbalance", "counter_stance", "poise_charge", "acupoint",
         "frost_chill", "hidden_force", "blade_coating", "poison_dart", "regen_seal", "smoke_screen")


def seals():
    import numpy as np
    from PIL import Image
    stage = STAGE / "wx_seals"
    stage.mkdir(exist_ok=True)
    recs, sources, locations = [], [], []
    for i, key in enumerate(SEALS):
        x0, x1 = ((32, 370), (406, 744), (781, 1118), (1154, 1498))[i % 4]
        y0, y1 = ((10, 344), (345, 677), (679, 1018))[i // 4]
        sid = "wx_seal_" + key
        tile = stage / (sid + "_mini.png")
        ff("-i", ART / "wx_field_seals.png", "-filter_complex",
           f"[0:v]format=rgba,crop={x1-x0}:{y1-y0}:{x0}:{y0}:exact=1,split[a][b];"
           "[a]scale=20:20:flags=lanczos,format=rgba,setsar=1,vflip[mini];"
           "[b]scale=54:54:flags=lanczos,format=rgba,setsar=1,pad=56:56:1:1:color=black@0[icon]",
           "-map", "[mini]", *still(tile),
           "-map", "[icon]", *still(GFX / "ui/skills" / (sid + ".png")))
        sources.extend(["-i", tile])
        x, y = (i % 8)*30 + 4, (i // 8)*30 + 4
        locations.append(f"{x}_{y}")
        pix = np.asarray(Image.open(tile))
        avg = tuple(int(n) for n in pix[pix[:, :, 3] > 16].mean(axis=0))
        recs.append(dict(id=sid + "_mini", w=20, h=20, ox=0, oy=35, avg_rgba=avg,
                         src_rel="skills\\mini\\" + sid + "_mini.png",
                         uv_quad=(x/256, (x+20)/256, y/64, (y+20)/64, -10., 10., -10., 10.)))
    name = "wx_seal_mini_0"
    ff(*sources, "-filter_complex", "".join(f"[{i}:v]" for i in range(12)) +
       "xstack=inputs=12:layout=" + "|".join(locations) +
       ":fill=black@0,format=rgba,pad=256:64:0:0:color=black@0[tex]", "-map", "[tex]",
       *still(GFX / (name + ".png")))
    write_brush_binary(str(MOD / "brushes" / (name + ".brush")), "gfx/" + name + ".png",
                       (256, 64), recs, is_ui_sheet=True)
    print(name, len(recs))


if __name__ == "__main__":
    for part, func in (("strokes", strokes), ("clothes", clothes), ("landmarks", landmarks), ("scenes", scenes), ("keepsakes", keepsakes), ("mantles", mantles), ("seals", seals)):
        if len(sys.argv) == 1 or part in sys.argv:
            func()
