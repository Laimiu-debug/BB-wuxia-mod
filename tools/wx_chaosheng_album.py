"""Compose a self-contained field guide with the actual map & costume layers.

python -B tools/wx_chaosheng_album.py --sq path/to/sq.exe
Uses no installed client, saves, online resources or external UI libraries.
"""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess

from wx_shanlu_album import MOD, SYS, UI, data, read, read_brush_records
from wx_fengchen_art import STYLES, DISTRICTS, TOWN, storefront
from wx_fengchen_album import text_fields, CITY, EXTRAS
from wx_chaosheng_art import REGIONS, GIGS

ROOT = MOD.parent
OUT = ROOT / 'dist/wx_chaosheng'
CFG = MOD / 'mod_wuxia/config'
TILES = ['water_market', 'village_01', 'garrison_02', 'sect_mountain', 'oasis_city_01', 'prefecture_03']
NAMES = ['清河集', '稻香村', '雁门关', '青玉峰', '月牙泉', '金陵府']
TERRAIN = ['grass_hills', 'autumn', 'snow_hills', 'mountains', 'oasis', 'grass']


def controls(key, table):
    return re.search(r'(?m)^\s*' + key + r' = \{(.*?)\n\t\}',table,re.S)[1]


def catalog(squirrel):
    records = []
    printed = subprocess.check_output([squirrel, str(Path(__file__).with_name('wx_chaosheng_catalog.nut'))],
                                      cwd=ROOT,encoding='utf-8')
    for line in printed.splitlines():
        if not line.strip():
            continue
        ident, name, key, a, b = line.split('\t')
        records.append(dict(id=ident, name=name, key=key, xp=[int(a),int(b)]))
    return sorted(records,key=lambda r: r['name'])


def collect(squirrel):
    img, sound = {}, {}
    def image(k, p):
        if k not in img:
            uri=data(p)
            if p.suffix == '.jpg':
                uri=uri.replace('image/png','image/jpeg',1)
            img[k]=uri
    for key in ['xuan_paper_bg','btn_04_default','btn_04_hover','dialog_ebony_800x720','btn_tab_default','btn_tab_hover']:
        image(key, UI/'wx_skin'/f'wx_{key}.png')
    image('seal',UI/'wx_icons/wx_seal_cinnabar.png')
    for f in (UI/'wx_tides').glob('wx_tide_*'):
        painting=f.suffix=='.jpg' and f.stem.startswith(('wx_tide_want_', 'wx_tide_glow_'))
        image(('painting_' if painting else '') + f.stem[8:],f)
    for f in (UI/'wx_regalia').glob('wx_silk_*'):
        image(f.stem[3:],f)
    for f in (UI/'events').glob('wx_job_*.png'):
        image(f.stem[3:],f)
    for k in ['donkey','watch','lantern',*REGIONS]:
        image('walker_'+k,UI/'wx_fengchen'/f'wx_walker_{k}.png')
    for key in [*REGIONS,'feast','tally','light','knot','master']:
        prefix='silk_' if key in ('knot','master') else 'tide_'
        sound[key]=data(MOD/'sounds/wx_ritual'/f'wx_{prefix}{key}.wav')
    sound['music']=data(MOD/'music/wx_denghui.ogg')

    styles = {k:json.loads(v) for k,v in re.findall(r'(\w+) = (\[.*?\])', read(SYS/'wx_regalia.nut').split('Schools =')[0])}
    manuals = catalog(squirrel)
    assert set(styles)=={r['key'] for r in manuals}
    atlas=json.loads(read(MOD/'ui/mods/mod_wuxia/wx_portrait_atlas.js').split(' = ',1)[1].rstrip(';\n'))
    for i,(path,w,h) in enumerate(atlas['textures']):
        image('s'+str(i),MOD/path)
    sprites=atlas['parts']
    for j,stem in enumerate(['settlement','world_entity','tide_signals','silk_map','lanterns'],len(atlas['textures'])):
        path, size, rows = read_brush_records(str(MOD / f'brushes/wx_{stem}_0.brush'))
        image('s'+str(j),MOD/path)
        for row in rows:
            u,_,v,_,x,end,bottom,top = row['uv_quad']
            sprites[row['id']]=[j,round(u*size[0]),round(v*size[1]),x,top,end-x,top-bottom]

    tides=read(CFG/'wx_tides.nut')
    towns=read(SYS/'wx_street_life.nut')
    goods=read(SYS/'wx_goods.nut')
    areas=text_fields(goods.split('Regions = {',1)[1].split('}',1)[0])
    lamps=read(SYS/'wx_lanterns.nut')
    extra=dict(zip([x for k in ('craft','guild','gate') for x in DISTRICTS[k]], EXTRAS))
    places, products = [], {}
    for i,k in enumerate(REGIONS):
        section=controls(k,tides)
        entry=text_fields(section)
        entry['Pay']=int(re.search(r'Pay = (\d+)',section)[1])
        entry['Supply']=json.loads(re.search(r'Supply = (\[.*?\])',section)[1])
        entry['lantern']=text_fields(re.search(r'\b'+k+r' = \{ (Name = .*)',lamps)[1])
        g=re.search(r'\b'+k+r' = \{ (Name = .*?) \}',goods,re.S)[1]
        info=text_fields(g)
        for f in ['Cost','Margin']:
            info[f]=int(re.search(f+r' = (\d+)',g)[1])
        products[k]=dict(**info,origin=areas[k])
        image('goods_'+k,UI/'items/misc'/f'wx_goods_{k}_large.png')
        side,back=CITY[STYLES.index(k)]
        placards=json.loads(re.search(r'\b'+k+r' = (\[.*?\])',towns)[1])
        names=dict(zip(DISTRICTS[k],placards))
        names.update(extra)
        slots=[]
        for v in ['temple',back,'marketplace',side,'tavern','crowd']:
            district=k if v not in extra else next(z for z in DISTRICTS if v in DISTRICTS[z])
            stem=storefront(v,district)
            for suffix in ['', '_night']:
                image(stem+suffix,TOWN/f'{stem}{suffix}.png')
            slots.append([stem,names[v]])
        for suffix in ['', '_night']:
            image('square_'+k+suffix,TOWN/f'wx_square_{k}{suffix}.jpg')
            image('road_'+k+suffix,UI/'engage'/f'wx_engage_{TERRAIN[i]}{suffix}.png')
        places.append(dict(key=k, district=areas[k], town=NAMES[i], slots=slots,
                           sprite='wx_set_'+TILES[i], **entry))
    for suffix in ['', '_night']:
        image('wx_bldg_arena_gate_closed'+suffix,TOWN/f'wx_bldg_arena_gate_closed{suffix}.png')

    names=dict(re.findall(r'\["contract\.([a-z_0-9]+)"\]\s*=\s*\["([^"]+)"',read(SYS/'wx_contracts_and_ambitions.nut')))
    vows=read(CFG/'wx_pledges.nut')
    jobs=[]
    for k in GIGS:
        section=controls(k,vows)
        d=text_fields(section)
        for field in ['Types','Plans','Supply']:
            d[field]=json.loads(re.search(field+r' = (\[.*?\])',section,re.S)[1])
        d['Days']=int(re.search(r'Days = (\d+)',section)[1])
        jobs.append(dict(key=k,titles=[names[q] for q in d['Types']],**d))
    print(len(manuals),'manuals,',len(styles),'schools,', sum(len(q['titles']) for q in jobs),'job types')
    return dict(img=img,sound=sound,places=places,styles=styles,manuals=manuals,sprites=sprites,products=products,jobs=jobs)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--sq',default=os.environ.get('SQUIRREL_EXE','sq.exe'))
    args=parser.parse_args()
    payload=json.dumps(collect(args.sq),ensure_ascii=False,separators=(',',':')).replace('</','<\\/')
    html=read(Path(__file__).with_suffix('.html'))
    OUT.mkdir(exist_ok=True,parents=True)
    dest=OUT/'wx_山河潮生画册.html'
    dest.write_text(html.replace('/*wx_assets*/null',payload),encoding='utf8')
    print(dest.name,dest.stat().st_size)
