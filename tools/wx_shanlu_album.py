"""Build a portable local illustrated guide from the same sprites, sounds and text as the mod."""
import base64
import json
from pathlib import Path
import re

from build_wx_mirrored_vfx import read_brush_records
from wx_shanlu_art import LANDMARKS, SEALS, STROKES

ROOT = Path(__file__).resolve().parents[1]
MOD = ROOT/'mod_wuxia'
GFX = MOD/'gfx'
UI = GFX/'ui'
DEST = ROOT/'dist/wx_shanlu'
SYS = MOD/'mod_wuxia/systems'
# Face, hair, beard and hat from existing, layered portrait sets. Zero means bare.
DRESS = [(2,2,1,2), (49,3,3,0), (50,20,0,0), (41,21,0,12), (55,7,7,7), (5,2,4,13),
         (9,6,3,25), (57,8,5,0), (54,7,4,26), (15,2,6,31), (51,6,4,27), (22,4,7,28),
         (21,3,6,0), (16,2,2,0), (40,21,0,15), (8,0,1,0), (52,19,0,8), (24,11,0,0)]
STAMP_LABELS = ['回护','破绽','失衡','回锋架势','蓄势','点穴封气','寒凝封穴','寸劲伏脉','兵刃淬膏','暗器剧毒','断续封生','烟幕蔽目']
FORMS = ['剑锋','刀弧','直进','短打','沉击','横扫','拳掌','飞矢','落空','格挡','碎甲','接招']
WEAPONS = ['sword_02','saber_03','spear_03','dagger_02','hammer_03','pole_02','fist_04','bow_02']
SFX = ['jian_flick_1','dao_arc_1','pole_knock','jian_return_1','dao_weight_1','team_swing','quan_pulse_1',
       'team_signal','evade','block','mail_split','follow','guard_return','team_cover','open']


def read(path):
    return path.read_text(encoding='utf-8-sig')


def data(path):
    mime = {'.wav':'audio/wav','.ogg':'audio/ogg'}.get(path.suffix,'image/png')
    return 'data:' + mime + ';base64,' + base64.b64encode(path.read_bytes()).decode('ascii')


def extract():
    images, sounds, sprites, gear, inn = {}, {}, {}, [], []
    for idx, stem in enumerate(['busts', 'travelers', 'waycoats', 'weapons', 'river_fx', 'seal_mini', 'waymantles']):
        path, size, records = read_brush_records(str(MOD/f'brushes/wx_{stem}_0.brush'))
        images['s'+str(idx)] = data(MOD/path)
        for rec in records:
            u, _, v, _, x, r, bot, y = rec['uv_quad']
            sprites[rec['id']] = [idx, round(size[0]*u), round(size[1]*v), x, y, r-x, y-bot]
    images['scene_camp'] = data(UI/'wx_wayside/wx_scene_camp.png')
    sounds['town'] = data(MOD/'music/wx_wanjia.ogg')
    equip = read(SYS/'wx_equipment_visuals.nut')
    keys = re.findall(r'(wx_body_\w+)\s*=\s*"(wx_waycoat_\d\d)"', read(SYS/'wx_waycoats.nut'))
    for pos,(legacy,base) in enumerate(keys):
        titles = re.findall(r'\["'+legacy+r'",\s*"([^"]+)"', equip)
        gear.append(dict(key=base, name=titles[0], dress=DRESS[pos]))
        for s in [base,base+'_worn']:
            images[s] = data(UI/'items/armor'/(s+'_70x70.png'))
    for k, title in zip(SEALS,STAMP_LABELS):
        images['seal_'+k] = data(UI/'skills'/('wx_seal_'+k+'.png'))
    config = read(MOD/'mod_wuxia/config/wx_scenery.nut')
    for k in LANDMARKS:
        body = config.split('Key = "'+k+'"',1)[1].split('}',1)[0]
        d = dict(re.findall(r'(\w+) = "([^"]+)"', body))
        d.update(Key=k, Pay=int(re.search(r'Pay = (\d+)',body)[1]))
        inn.append(d)
        for prefix in ['token_', 'scene_', 'way_', 'wrap_']:
            images[prefix+k] = data(UI/'wx_wayside'/('wx_'+prefix+k+'.png'))
        sounds[k] = data(MOD/'sounds/wx_ritual'/('wx_place_'+k+'.wav'))
    for k in SFX:
        sounds[k] = data(MOD/'sounds/wx_combat'/('wx_'+k+'.wav'))
    for k in ['wx_xuan_paper_bg','wx_btn_04_default','wx_btn_04_hover','wx_dialog_ebony_800x720']:
        images[k] = data(UI/'wx_skin'/(k+'.png'))
    images['ridge'] = data(UI/'engage/wx_engage_grass_hills.png')
    images['dusk'] = data(UI/'engage/wx_engage_grass_hills_night.png')
    profiles = {}
    for key, raw in re.findall(r'(\w+)\s*=\s*(\[[-.\d, \t]+\])', read(SYS/'wx_river_forms.nut')):
        profiles[key] = json.loads(raw)
    assert len(profiles)==8 and len(gear)==18 and len(inn)==6
    return dict(img=images, sound=sounds, sprites=sprites, gear=gear, places=inn, seals=list(zip(SEALS,STAMP_LABELS)),
                forms=list(zip(STROKES,FORMS,SFX)), poses=profiles, weapons=WEAPONS)


if __name__ == '__main__':
    DEST.mkdir(parents=True,exist_ok=True)
    html = read(Path(__file__).with_suffix('.html'))
    payload = json.dumps(extract(),ensure_ascii=False,separators=(',',':')).replace('</','<\\/')
    output = DEST/'wx_山河行路画册.html'
    output.write_text(html.replace('/*wx_assets*/null',payload),encoding='utf8')
    print(output.name,output.stat().st_size)
