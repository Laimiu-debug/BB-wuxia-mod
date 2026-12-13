"""Pack the Chaosheng paintings into the game's world, town and event formats."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from compile_wuxia_brushes import write_brush_binary
from wx_shanlu_art import ff, still
from wx_fengchen_art import cells

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / 'art/wx_huajuan'
MOD = ROOT / 'mod_wuxia'
GFX = MOD / 'gfx'
TOWN = GFX / 'ui/wx_tides'
JOBS = GFX / 'ui/events'
STAGE = ROOT / 'dist/wx_qa/wx_chaosheng'
REGIONS = ('river', 'hamlet', 'fort', 'peak', 'oasis', 'city')
GIGS = ('box', 'cart', 'mill', 'trail', 'rubbing', 'gate')
SIGNS = ('post', 'call', 'lamp', 'guild', 'letter', 'fish')


def cut(rect):
    x, y, w, h = rect
    return f"format=rgba,crop={w}:{h}:{x}:{y}:exact=1,lutrgb=a='clip((val-8)*1.05,0,255)'"


def pack(group, items, layer, size, step, columns):
    """Emit one .brush with the same local orientation as existing mod actors."""
    name = 'wx_' + group + '_0'
    pack_args, records, coords = [], [], []
    for i, (src, rect, sprite, w, h, x0, y1, ow, oh, oy) in enumerate(items):
        path = STAGE / (sprite + '.png')
        ff('-i', src, '-vf', cut(rect) + f',scale={w}:{h}:flags=lanczos,format=rgba,setsar=1,vflip',
           *still(path))
        x, y = (i % columns)*step[0]+3, (i//columns)*step[1]+3
        assert x + w < size[0] and y + h < size[1] and w+4 < step[0] and h+4 < step[1]
        coords.append(f'{x}_{y}')
        pack_args.extend(['-i', path])
        a = np.asarray(Image.open(path))
        records.append(dict(id=sprite, w=ow, h=oh, ox=0, oy=oy, src_rel=layer+'\\'+sprite+'.png',
                            avg_rgba=tuple(int(n) for n in a[a[:, :, 3] > 32].mean(axis=0)),
                            uv_quad=(x/size[0], (x+w)/size[0], y/size[1], (y+h)/size[1], x0, x0+w, y1-h, y1)))
    n = len(items)
    graph = ''.join(f'[{i}:v]' for i in range(n)) + f'xstack=inputs={n}:layout=' + '|'.join(coords)
    graph += f':fill=black@0,format=rgba,pad={size[0]}:{size[1]}:0:0:color=black@0[out]'
    ff(*pack_args, '-filter_complex', graph, '-map', '[out]', *still(GFX / (name+'.png')))
    write_brush_binary(str(MOD / 'brushes' / (name+'.brush')), 'gfx/'+name+'.png', size, records)
    print(name, n)


def night(family):
    # Match the nighttime shop light. Leave the old paper lanterns warm.
    mask = 'clip((r(X,Y)-183)/55,0,1)*clip((r(X,Y)-b(X,Y)-85)/76,0,1)'
    lamp = mask if family == 'glow' else '0'
    tint = (",format=gbrap,geq="
            f"r='min(255,6+.46*r(X,Y)+146*{lamp})':"
            f"g='min(255,12+.53*g(X,Y)+84*{lamp})':"
            "b='min(255,18+.67*b(X,Y)+.04*r(X,Y))':a='alpha(X,Y)',format=rgba")
    return tint


def plaza():
    # Distant group on the market apron. The main street and shop labels
    # stay unobscured. Each work party has a counterpart after the fair opens.
    TOWN.mkdir(parents=True, exist_ok=True)
    for n, name in enumerate(('river','pass','fish')):
        src = ART / ('wx_tides_plaza_'+name+'.png')
        for i, rect in enumerate(cells(src, 2, 2)):
            family = 'glow' if i % 2 else 'want'
            key = REGIONS[n*2 + i//2]
            filt = cut(rect) + (',scale=428:204:force_original_aspect_ratio=decrease:flags=lanczos,format=rgba,'
                                'setsar=1,pad=440:212:(ow-iw)/2:oh-ih-3:color=black@0')
            dest = 'wx_tide_plaza_'+family+'_'+key
            ff('-i',src,'-vf',filt,*still(TOWN / (dest+'.png')))
            ff('-i',src,'-vf',filt+night(family),*still(TOWN / (dest+'_night.png')))
    print('12 groups, two times of day')


def town():
    TOWN.mkdir(parents=True, exist_ok=True)
    for family, ids in [('want', REGIONS), ('glow', REGIONS), ('posts', SIGNS)]:
        src = ART / f'wx_tides_{family}.png'
        tiles = list(cells(src, 3, 2))
        for tag, rect in zip(ids, tiles):
            name = tag if family == 'posts' else family + '_' + tag
            h = 210 if family != 'posts' or tag == 'post' else 128
            inset = 4
            dim = h - 2*inset
            filt = cut(rect) + (f',scale={dim}:{dim}:force_original_aspect_ratio=decrease:flags=lanczos,'
                                 f'format=rgba,setsar=1,pad={h}:{h}:(ow-iw)/2:oh-ih-{inset}:color=black@0')
            ff('-i', src, '-vf', filt, *still(TOWN / ('wx_tide_'+name+'.png')))
            if h != 210:
                continue
            ff('-i', src, '-vf', filt + night(family), *still(TOWN / ('wx_tide_'+name+'_night.png')))
    # Right of the gate, clear of the banner pole, anchored just above the road.
    pack('tide_signals', [(src, tiles[1], 'wx_tide_call', 60, 70, 47, 14, 244, 171, 5),
                          (src, tiles[2], 'wx_tide_lamp', 46, 73, 63, 17, 244, 171, 5)],
         'world', (128, 128), (66, 88), 2)


def lanterns():
    TOWN.mkdir(parents=True, exist_ok=True)
    source = ART / 'wx_tides_lanterns.png'
    lamps = []
    for k, rect in zip(REGIONS, cells(source, 3, 2)):
        h = 28
        w = round(h * rect[2] / rect[3])
        lamps.append((source, rect, 'wx_wm_lamp_'+k, w, h, 16, -7, 112, 110, 20))
        ff('-i', source, '-vf', cut(rect) +
           ',scale=238:238:flags=lanczos:force_original_aspect_ratio=decrease,setsar=1,'
           'format=rgba,pad=248:248:(ow-iw)/2:(oh-ih)/2:color=black@0', *still(TOWN / ('wx_tide_light_'+k+'.png')))
    pack('lanterns', lamps, 'world', (128, 128), (39, 37), 3)
    ff('-i', ART / 'wx_tides_homecoming.png', '-vf', 'scale=1680:-2:flags=lanczos,setsar=1',
       '-q:v','2','-pix_fmt','yuvj444p', *still(TOWN/'wx_tide_homecoming.jpg'))


def paintings():
    TOWN.mkdir(parents=True, exist_ok=True)
    for jobs, source, names in [(True, ('post','wood','watch'), GIGS), (False, ('shore','heights','lamps'), REGIONS)]:
        for no, sheet in enumerate(source):
            src = ART / (('wx_jobs_' if jobs else 'wx_tides_') + sheet + '.png')
            w, h = Image.open(src).size
            for i in range(4):
                k = names[2*no+i//2]
                x, y = (i%2)*(w//2)+4, (i//2)*(h//2)+4
                filt = f'format=rgb24,crop={w//2-8}:{h//2-8}:{x}:{y}:exact=1,scale='
                if jobs:
                    name = 'wx_job_' + k + ('_end' if i%2 else '') + '.png'
                    ff('-i', src, '-vf', filt+'420:420:flags=lanczos,setsar=1', *still(JOBS / name))
                else:
                    name = 'wx_tide_' + ('glow_' if i%2 else 'want_') + k + '.jpg'
                    ff('-i', src, '-vf', filt+'720:480:flags=lanczos,setsar=1',
                       '-q:v', '2', '-pix_fmt', 'yuvj444p', *still(TOWN / name))
    print('12 scenes, 12 contract illustrations')


SASHES = {'blades': ('crane', 'wolf'), 'hand': ('lotus', 'dragon'),
          'shade': ('bamboo', 'turtle'), 'wing': ('moon', 'eagle'),
          'light': ('sun', 'plum'), 'heart': ('deer','snake'),
          'wind': ('swallow','mountain')}


def mirror():
    path = GFX / 'ui/wx_regalia'
    path.mkdir(exist_ok=True)
    ff('-i', ART / 'wx_silk_mirror.png', '-vf', 'scale=1350:450:flags=lanczos',
       '-q:v','2','-pix_fmt','yuvj444p', *still(path/'wx_silk_mirror.jpg'))


def silk():
    cards = GFX / 'ui/wx_regalia'
    cards.mkdir(exist_ok=True)
    on_map, in_fight = [], []
    for group, tags in SASHES.items():
        src = ART / f'wx_silk_{group}.png'
        for i, rect in enumerate(cells(src, 3, 2)):
            tier = 1 + i % 3
            suffix = tags[i // 3] + '_' + str(tier)
            name = 'wx_silk_' + suffix
            # Fit the waist between the robe hem and the shoulder mantle.
            width, height = [(61, 23), (65, 25), (69, 28)][tier-1]
            in_fight.append((src, rect, name, width, height, 4-width//2, height-55, 128, 164, 35))
            w, h = [(27, 10), (29, 11), (31, 12)][tier-1]
            on_map.append((src, rect, 'wx_silk_map_'+suffix, w, h, 2-w//2, h-41, 68, 106, 20))
            ff('-i', src, '-vf', cut(rect) +
               ',scale=256:124:flags=lanczos:force_original_aspect_ratio=decrease,setsar=1,'
               'format=rgba,pad=260:128:(ow-iw)/2:(oh-ih)/2:color=black@0', *still(cards / (name+'.png')))
    pack('silk', in_fight, 'entity', (1024, 256), (76, 36), 12)
    pack('silk_map', on_map, 'world', (512, 128), (40, 20), 12)
    portrait_index()


def portrait_index():
    """UI preview uses the same layers and offsets as the game, no snapshot of a save."""
    from wx_shanlu_album import read_brush_records
    import json
    import re
    textures, parts = [], {}
    for stem in ['busts', 'travelers', 'line_colors', 'waycoats', 'waymantles', 'silk']:
        path, size, records = read_brush_records(str(MOD / f'brushes/wx_{stem}_0.brush'))
        sheet = len(textures)
        textures.append([path, size[0], size[1]])
        for r in records:
            k = r['id']
            if not re.match(r'wx_(body_|hat_|helm_|hair_|head_|beard_|scar_|up_|wrap_|friend_|wish_|waycoat_|travel_coat_|char_|silk_|armor_)', k):
                continue
            u, _, v, _, x, end, bottom, top = r['uv_quad']
            parts[k] = [sheet, round(u*size[0]), round(v*size[1]), x, top, end-x, top-bottom]
    out = MOD / 'ui/mods/mod_wuxia/wx_portrait_atlas.js'
    obj = json.dumps(dict(textures=textures, parts=parts), separators=(',', ':'))
    out.write_text('// Generated by tools/wx_chaosheng_art.py silk\nwindow.WX_PortraitAtlas = ' + obj + ';\n', encoding='utf8')
    print(len(parts), 'registered costume layers')


if __name__ == '__main__':
    STAGE.mkdir(parents=True, exist_ok=True)
    for action in (sys.argv[1:] or ['town', 'paintings', 'silk', 'mirror', 'lanterns', 'plaza']):
        {'town': town, 'paintings': paintings, 'silk': silk, 'mirror': mirror, 'lanterns': lanterns, 'plaza': plaza}[action]()
