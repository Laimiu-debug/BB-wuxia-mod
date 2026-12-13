"""Compile the travelling company's illustrated map, including the UI silhouettes.

The paintings are transparent sheets in art/wx_huajuan. Find the clear gutters
in each row, then let FFmpeg prepare logical canvases & coincident light passes.
The old atlases can be rebuilt from the original source directories independently.
"""
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image

from wx_shanlu_art import ff, still
from wx_chaosheng_art import cut
from compile_wuxia_brushes import compile_wx_campaign_atlases

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "art"
PAGES = SRC / "wx_huajuan"
ATLAS = PAGES / "wx_atlas"
UI = ROOT / "mod_wuxia/gfx/ui"
CITIES = "world_settlement"
COMPANY = "world_entity"
FIELDS = "wx_hinterland"
TOWNS = {
    "basin": ("set_village_01", "set_town_02", "set_prefecture_03", "set_water_market"),
    "pass": ("set_outpost_01", "set_garrison_02", "set_citadel_03", "set_oasis_city_01"),
    "temple": ("set_sect_mountain", "set_sect_monastery", "att_watchtower", "att_sect_dojo"),
    "acre": ("houses_01_01", "houses_01_02", "houses_02_01", "houses_02_02"),
    "lane": ("houses_03_01", "houses_03_02", "houses_04_01", "houses_04_02"),
    "journey": ("camp_01", "ship_junk_01", "cart_escort_01", "cart_camel_02")
}
TRADES = {
    "corn": ("wheat_fields", "beekeeper", "orchard", "plantation", "pig_farm", "goat_herd"),
    "port": ("harbor", "fishing_huts", "fishing_huts_oriental", "amber_collector", "salt_mine", "guarded_checkpoint"),
    "wood": ("herbalists_grove", "gatherers_hut", "mushroom_grove", "hunters_cabin", "trapper", "lumber_camp"),
    "kiln": ("blast_furnace", "ore_smelters", "surface_copper_vein", "surface_iron_vein", "gold_mine", "peat_pit"),
    "cloth": ("silk_farm", "dye_maker", "wool_spinner", "dye_maker_oriental", "leather_tanner", "goat_herd_oriental"),
    "shop": ("workshop", "fletchers_hut", "winery", "brewery", "incense_dryer", "gem_mine"),
}


def grid(src, cols):
    """Find the true gutters. A roof tip can easily cross the theoretical midline."""
    with Image.open(src) as page:
        alpha = np.asarray(page)[:, :, 3]
    h, w = alpha.shape

    def nearest(hist, c):
        span = min(90, len(hist)//9)
        return min(range(c-span, c+span), key=lambda n:(hist[n], abs(n-c)))

    split = nearest((alpha>86).sum(1), h//2)
    for y, end in ((0, split), (split, h)):
        mask = alpha[y:end]>86
        xs = [0] + [nearest(mask.sum(0), i*w//cols) for i in range(1, cols)] + [w]
        for a,b in zip(xs, xs[1:]):
            iy,ix = np.where(mask[:, a:b])
            x0,y0 = max(0,ix.min()-3), max(0,iy.min()-3)
            x1,y1 = min(b-a,ix.max()+4),min(end-y,iy.max()+4)
            yield a+x0, y+y0, x1-x0, y1-y0


def export(src, rect, w, h, out, ratio=1.0, align="oh-ih-4"):
    mw,mh = round((w-8)*ratio),round((h-8)*ratio)
    vf = (cut(rect)+f",scale={mw}:{mh}:force_original_aspect_ratio=decrease:flags=lanczos,"
          f"format=rgba,setsar=1,pad={w}:{h}:(ow-iw)/2:{align}:color=black@0")
    ff("-i",src,"-vf",vf,*still(out))


def lights(source, dest, ghost=False):
    # The engine composites these in the evening, ignoring ambient colour.
    # Use only hand-painted lamps/windows and fire rather than the building walls.
    if ghost:
        a = "clip((g(X,Y)-142)/64,0,1)*clip((g(X,Y)-r(X,Y)-15)/40,0,1)"
        rgb = "r='r(X,Y)*.88+10':g='min(255,g(X,Y)*1.16+10)':b='min(255,b(X,Y)+21)'"
    else:
        a = "clip((r(X,Y)-205)/35,0,1)*clip((r(X,Y)-b(X,Y)-114)/47,0,1)*clip((r(X,Y)-g(X,Y)-40)/25,0,1)"
        rgb = "r='min(255,r(X,Y)*1.12)':g='min(245,g(X,Y)*1.09+16)':b='min(192,b(X,Y)+17)'"
    vf = f"format=gbrap,geq={rgb}:a='alpha(X,Y)*{a}',format=rgba"
    ff("-i", source, "-vf", vf, *still(dest))


def towns():
    records = []
    meta = {}
    for group in (CITIES, COMPANY):
        folder = ATLAS / group
        folder.mkdir(parents=True, exist_ok=True)
        for row in json.loads((SRC/group/"_meta.json").read_text(encoding="utf8")):
            meta[row["id"]] = row
    for label, names in TOWNS.items():
        versions = [""] if label == "journey" else ["", "_ruins"]
        if label in ("basin", "pass", "temple"):
            versions.append("_undead")
        for variant in versions:
            src = PAGES / f"wx_map_{label}{variant}.png"
            for key, rect in zip(names, grid(src,2)):
                if variant=="_undead" and key.startswith("att_"):
                    continue
                row = meta["wx_"+key]
                folder = ATLAS / (COMPANY if key.startswith("cart_") else CITIES)
                name = "wx_"+key+variant
                path = folder/(name+".png")
                ratio = (.82 if key.startswith("houses_") else .85 if key=="set_outpost_01" else
                         .89 if key in ("set_village_01","camp_01") else 1)
                export(src, rect, row["w"], row["h"], path, ratio)
                if key.startswith("set_") and not variant:
                    export(src, rect, 244, 208, UI/"settlement_sprites"/path.name, align="(oh-ih)/2")
                if variant=="_ruins" or key.startswith(("cart_", "ship_")):
                    continue
                suffix = "_fire" if key=="camp_01" else "_lights" if variant else "_light"
                lamp = name+suffix
                lights(path,folder/(lamp+".png"),bool(variant))
                for brush in (name,lamp):
                    if brush not in meta:
                        records.append(dict(row, id=brush, file=brush+".png"))
        print("Painted",label)
    (ATLAS/CITIES/"wx_meta.json").write_text(json.dumps(records,indent=2),encoding="utf8")


def trades():
    folder=ATLAS/FIELDS
    folder.mkdir(parents=True, exist_ok=True)
    ui = UI / FIELDS
    ui.mkdir(parents=True, exist_ok=True)
    records = []
    for page, names in TRADES.items():
        for variant in ("","_ruins"):
            src = PAGES / f"wx_map_{page}{variant}.png"
            for key,rect in zip(names, grid(src,3)):
                name = "wx_att_"+key+variant
                path = folder/(name+".png")
                w,h = (212,158) if key in ("harbor","guarded_checkpoint") else (178,134)
                export(src,rect,w,h,path)
                records.append(dict(id=name,file=path.name,w=w,h=h,ox=0,oy=0))
                if not variant:
                    lamp = name+"_light"
                    lights(path, folder/(lamp+".png"))
                    records.append(dict(id=lamp,file=lamp+".png",w=w,h=h,ox=0,oy=0))
                    export(src,rect,264,208,ui/path.name,align="(oh-ih)/2")
        print("Painted",page)
    (folder/"wx_meta.json").write_text(json.dumps(records,indent=2),encoding="utf8")


def journeys():
    # On the school board a local workshop and the named master are separate
    # sprites. The very same six roads appear in the illustrated guide.
    ui = UI / FIELDS
    ui.mkdir(parents=True, exist_ok=True)
    keys = ("river","hamlet","fort","peak","oasis","city")
    for j,label in enumerate(("meadow", "hills", "silk")):
        src = PAGES / ("wx_journey_"+label+".png")
        with Image.open(src) as sheet:
            w,h=sheet.width//2,sheet.height//2
        for i in range(4):
            key = keys[j*2+i//2]
            suffix = "_night" if i%2 else ""
            vf = f"format=rgb24,crop={w-10}:{h-10}:{i%2*w+5}:{i//2*h+5}:exact=1,scale=744:496:flags=lanczos,setsar=1"
            ff("-i",src,"-vf",vf,"-q:v",2,"-pix_fmt","yuvj444p",*still(ui / ("wx_road_"+key+suffix+".jpg")))
    src = PAGES / "wx_journey_teachers.png"
    for key,rect in zip(keys,grid(src,3)):
        export(src,rect,278,278,ui/("wx_master_"+key+".png"))
    for k in ("wx_att_watchtower", "wx_set_outpost_01", "wx_att_sect_dojo"):
        src = ATLAS / CITIES / (k+".png")
        ff("-i",src,"-vf","format=rgba,scale=256:200:force_original_aspect_ratio=decrease:flags=lanczos,"
           "setsar=1,pad=264:208:(ow-iw)/2:(oh-ih)/2:color=black@0",*still(ui/src.name))
    print("12 landscapes, six craft teachers")


if __name__ == "__main__":
    parts = set(sys.argv[1:] or ["towns", "trades", "journeys"])
    if "towns" in parts:
        towns()
    if "trades" in parts:
        trades()
    if "journeys" in parts:
        journeys()
    if "towns" in parts or "trades" in parts:
        compile_wx_campaign_atlases()
