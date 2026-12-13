"""Pack original Fengchen art into Battle Brothers atlases and loose UI assets.

FFmpeg performs the engine-format conversions. Numpy/Pillow read alpha bounds
only. The large masters stay outside the distribution.
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from compile_wuxia_brushes import write_brush_binary
from wx_shanlu_art import ff, still

ROOT = Path(__file__).resolve().parents[1]
MOD = ROOT / 'mod_wuxia'
GFX = MOD / 'gfx'
UI = GFX / 'ui'
STAGE = ROOT / 'dist/wx_qa/wx_fengchen'
ART = ROOT / 'art/wx_huajuan'
SCOUT = UI / 'wx_fengchen'
LIVERY = ['knot','feather','sand','scale','silk','fang']
CLASPS = [k+str(i) for k in ['wing','jade'] for i in (1,2,3)]


def cells(src, across, down):
    """Return tight alpha extents within the artist's grid, in reading order."""
    alpha = np.asarray(Image.open(src))[:, :, 3]
    h, w = alpha.shape
    for j in range(down):
        for i in range(across):
            y, x = j*h//down, i*w//across
            box = alpha[y:(j+1)*h//down, x:(i+1)*w//across] > 82
            yy, xx = np.where(box)
            x0 = max(0,int(xx.min()) - 1)
            y0 = max(0,int(yy.min()) - 1)
            yield x0+x,y0+y,min(box.shape[1],int(xx.max())+2)-x0,min(box.shape[0],int(yy.max())+2)-y0


def line():
    name = 'wx_line_colors_0'
    STAGE.mkdir(parents=True,exist_ok=True)
    SCOUT.mkdir(parents=True,exist_ok=True)
    recs, pack, offsets = [], [], []
    for group, (stem, rows) in enumerate((('ways_faces1',3), ('ways_faces2',3), ('ways_colors',2), ('friend_clasps',2), ('wish_clasps',2))):
        src = ART / ('wx_'+stem+'.png')
        for i,(cx,cy,cw,ch) in enumerate(cells(src,3,rows)):
            face = group < 2
            sid = ('wx_roadface_%02d'%(group*9+i+1) if face else
                   'wx_livery_'+LIVERY[i] if group==2 else 'wx_friend_'+CLASPS[i] if group==3 else
                   'wx_wish_'+('carp','crane','peaks')[i%3]+str(i//3+1))
            tile = STAGE / (sid+'.png')
            w,h,x0,y1 = (45,53,-22,43) if face else (51,49,-50,16)
            cut = f"format=rgba,crop={cw}:{ch}:{cx}:{cy}:exact=1,lutrgb=a='clip((val-8)*1.055,0,255)'"
            ff('-i',src,'-vf',cut+f",scale={w}:{h}:flags=lanczos,format=rgba,setsar=1,vflip",*still(tile))
            if not face:
                ff('-i',src,'-vf',cut+',scale=54:54:flags=lanczos,format=rgba,setsar=1,'+
                   'pad=56:56:1:1:color=black@0', *still(SCOUT / (sid+'.png')))
            j=len(offsets)
            x, y=64*(j%8)+5,64*(j//8)+4
            pack.extend(['-i',tile])
            offsets.append(f'{x}_{y}')
            a=np.asarray(Image.open(tile))
            base=dict(id=sid, w=128, h=164, ox=0, oy=35, src_rel='entity\\'+sid+'.png',
                      avg_rgba=tuple(int(n) for n in a[a[:,:,3]>32].mean(axis=0)),
                      uv_quad=(x/512,(x+w)/512,y/320,(y+h)/320,x0,x0+w,y1-h,y1))
            recs.extend((base,dict(base,id=sid+'_injured')))
    n=len(offsets)
    ff(*pack,'-filter_complex',''.join(f'[{i}:v]' for i in range(n))+
       f'xstack=inputs={n}:layout='+'|'.join(offsets)+':fill=black@0,format=rgba,pad=512:320:0:0:color=black@0[tex]',
       '-map','[tex]',*still(GFX / (name+'.png')))
    write_brush_binary(str(MOD/'brushes'/(name+'.brush')),'gfx/'+name+'.png',(512,320),recs)
    print(name, n, 'layers',len(recs),'brushes')




# Base slot dimensions include transparent overhang. Keep the game's six anchors.
STYLES = ('hamlet', 'river', 'fort', 'peak', 'oasis', 'city')
SHOPS = ('tavern','marketplace','crowd','temple')
DISTRICTS = {key: SHOPS for key in STYLES}
DISTRICTS.update(craft=('weaponsmith','armorsmith','fletcher','training_hall'),
                 guild=('taxidermist','alchemist','barber','kennel'),
                 gate=('arena','arena_closed','port_river','port_sea'))
TOWN = UI / 'settlements'


def storefront(stem, section):
    if stem == 'arena_closed': return 'wx_bldg_arena_gate_closed'
    if stem.startswith('port_'): return 'wx_bldg_' + stem
    return 'wx_bldg_' + stem + '_' + section


def street_cells(src):
    # Divide the 2x2 layouts at their actual transparent gutters. A willow
    # branch might legitimately extend a few pixels beyond the halfway line.
    alpha = np.asarray(Image.open(src))[:, :, 3]
    h,w = alpha.shape
    def gutter(hist):
        center = len(hist)//2
        return min(range(center-45,center+45),key=lambda n:(hist[n],abs(n-center)))
    my = gutter((alpha>98).sum(1))
    for y0,y1 in ((0,my),(my,h)):
        mx = gutter((alpha[y0:y1]>98).sum(0))
        for x0,x1 in ((0,mx),(mx,w)):
            a = alpha[y0:y1,x0:x1]
            yy,xx=np.where(a>82)
            l,t=max(0,xx.min()-3),max(0,yy.min()-3)
            yield (x0+l, y0+t, min(x1-x0,xx.max()+4)-l, min(y1-y0,yy.max()+4)-t)


def slot_states(src, rect, section, stem):
    base = 'port' if stem.startswith('port_') else stem
    target = TOWN / storefront(stem,section)
    with Image.open(TOWN/f'wx_bldg_{base}.png') as im:
        w,h = im.size
    x,y,cw,ch = rect
    fit=min((w-14)/cw,(h-10)/ch)
    sw,sh=round(fit*cw),round(fit*ch)
    cut=(f"format=rgba,crop={cw}:{ch}:{x}:{y}:exact=1,lutrgb=a='clip((val-8)*1.055,0,255)',"
         f"scale={sw}:{sh}:flags=lanczos,format=rgba,setsar=1,pad={w}:{h}:(ow-iw)/2:oh-ih-3:color=black@0")
    # The lamp mask preserves warm emissive parts of the artist's daylight
    # sprite. Roofs, white plaster and paving get the same cool moonlight.
    lamp="clip((r(X,Y)-191)/42,0,1)*clip((r(X,Y)-b(X,Y)-93)/62,0,1)*clip((r(X,Y)-g(X,Y)-38)/45,0,1)"
    night=("format=gbrap,geq="
           f"r='min(255,6+.33*r(X,Y)+193*{lamp})':"
           f"g='min(255,10+.44*g(X,Y)+(60+.32*g(X,Y))*{lamp})':"
           f"b='min(255,16+.57*b(X,Y)+.08*r(X,Y)+13*{lamp})':"
           "a='alpha(X,Y)',format=rgba")
    for suffix in ('','_night'):
        file = str(target)+suffix
        ff('-i',src,'-vf',cut+(','+night if suffix else ''),*still(file+'.png'))
        # An amber rim under the original silhouette, never a bright rectangle.
        ff('-i',file+'.png','-filter_complex',
           "[0:v]format=rgba,split[a][b];"
           "[b]lutrgb=r=255:g=203:b=107:a='min(255,val*1.6)',gblur=sigma=2.1[edge];"
           "[a]lutrgb=r='val*1.13+9':g='val*1.10+6':b='val*1.03+2'[light];"
           "[edge][light]overlay=format=rgb,format=rgba[lit]",'-map','[lit]',*still(file+'_b.png'))


def streets():
    for key, shops in DISTRICTS.items():
        if len(sys.argv)>2 and key not in sys.argv[2:]: continue
        src = ART / ('wx_street_'+key+'.png')
        for stem,rect in zip(shops, street_cells(src)):
            slot_states(src, rect, key, stem)
        print('street',key,len(shops),flush=True)


BOOKS = {'river':('boats','screen'), 'hill':('drum','orchid'), 'bells':('caravan','paper')}


def vignettes():
    (UI/'events').mkdir(parents=True,exist_ok=True)
    SCOUT.mkdir(parents=True,exist_ok=True)
    for stem,poses in [('friend',('stone','cover','wing','jade')), ('wish',('carp','crane','peaks','cups'))]:
        table = ART/f'wx_{stem}_table.png'
        w,h = Image.open(table).size
        for ix,pose in enumerate(poses):
            crop=f'crop={w//2-14}:{h//2-14}:{(ix%2)*w//2+7}:{(ix//2)*h//2+7}:exact=1'
            ff('-i',table,'-vf',crop+',scale=420:420:flags=lanczos,setsar=1,format=rgb24',
               *still(UI / 'events' / f'wx_{stem}_{pose}.png'))
    for sheet, pair in BOOKS.items():
        src = ART / ('wx_tales_'+sheet+'.png')
        w,h = Image.open(src).size
        for j,key in enumerate(pair):
            # Trim a few bleed pixels inside each hand-painted division.
            for i,half in enumerate(('road','home')):
                crop=f'crop={w//2-14}:{h//2-14}:{i*w//2+7}:{j*h//2+7}:exact=1'
                for size,folder in ((210,UI/'events'),(400,SCOUT)):
                    ff('-i',src,'-vf',crop+f',scale={size}:{size}:flags=lanczos,setsar=1,format=rgb24',
                       *still(folder / f'wx_tale_{key}_{half}.png'))
        print('stories', pair)

SQUARES = STYLES + ('harbor','snow')


def squares():
    for key in SQUARES:
        src = ART / f'wx_square_{key}.png'
        w,h = Image.open(src).size
        for i,tail in enumerate(('', '_night')):
            # Keep two rows inside the painted seam. The UI is 1024 by 588.
            cut=f'crop={w}:{h//2-4}:0:{i*(h//2)+2}:exact=1'
            ff('-i',src,'-vf',cut+',scale=1024:588:flags=lanczos,setsar=1,format=yuvj444p',
               '-q:v','2',*still(TOWN/f'wx_square_{key}{tail}.jpg'))
    print('town squares',len(SQUARES))


def callers():
    """The caravan cloak crosses a mathematical cell. Cut along clear gutters."""
    src = ART / 'wx_street_people.png'
    people = ('boats','screen','drum','orchid','caravan','paper')
    SCOUT.mkdir(parents=True,exist_ok=True)
    for i,key in enumerate(people):
        x = (0,477,1024)[i%3]
        r = (477,1024,1536)[i%3]
        y,h = (0,500) if i<3 else (500,524)
        cut = (f"format=rgba,crop={r-x}:{h}:{x}:{y}:exact=1,lutrgb=a='clip((val-8)*1.055,0,255)',"
               'scale=202:202:flags=lanczos:force_original_aspect_ratio=decrease,format=rgba,'
               'setsar=1,pad=208:208:(ow-iw)/2:oh-ih:color=black@0')
        for tag in ('','_night'):
            cool = ",lutrgb=r='val*.76':g='val*.82':b='min(255,val*.97+10)'" if tag else ''
            ff('-i',src,'-vf',cut+cool,*still(SCOUT/f'wx_caller_{key}{tag}.png'))
    ff('-i',ART/'wx_hundred_tables.png','-vf','scale=1040:520:flags=lanczos,setsar=1,format=rgb24',
       *still(SCOUT/'wx_hundred_tables.png'))
    print('street encounters',len(people))


def walkers():
    # Leave the amber lantern halos intact. Gutters differ from row to row.
    src = ART / 'wx_street_passers.png'
    keys = STYLES + ('watch', 'lantern', 'donkey')
    SCOUT.mkdir(parents=True,exist_ok=True)
    for i,key in enumerate(keys):
        row,col = divmod(i,3)
        ys = (0,392,837,1254)
        xs = ((0,408,826,1254), (0,399,839,1254), (0,393,836,1254))[row]
        x,y = xs[col],ys[row]
        w,h = xs[col+1]-x,ys[row+1]-y
        vf = (f"format=rgba,crop={w}:{h}:{x}:{y}:exact=1,lutrgb=a='clip((val-10)*1.065,0,255)',"
              "scale=112:112:flags=lanczos:force_original_aspect_ratio=decrease,"
              "format=rgba,setsar=1,pad=112:112:(ow-iw)/2:oh-ih:color=black@0")
        ff('-i',src,'-vf',vf,*still(SCOUT/f'wx_walker_{key}.png'))
    print('town passers',len(keys))


def goods():
    src = ART / 'wx_street_goods.png'
    for key,(x,y,w,h) in zip(STYLES,cells(src,3,2)):
        for size,tail in [(70,''),(112,'_large')]:
            frame = size-4
            vf = (f"format=rgba,crop={w}:{h}:{x}:{y}:exact=1,lutrgb=a='clip((val-8)*1.055,0,255)',"
                  f"scale={frame}:{frame}:flags=lanczos:force_original_aspect_ratio=decrease,"
                  f"format=rgba,setsar=1,pad={size}:{size}:(ow-iw)/2:(oh-ih)/2:color=black@0")
            ff('-i',src,'-vf',vf,*still(UI/'items/misc'/f'wx_goods_{key}{tail}.png'))
    print('trade',len(STYLES))


if __name__=='__main__':
    for key, func in (('line',line), ('streets',streets), ('stories',vignettes), ('goods',goods), ('squares',squares), ('callers',callers), ('walkers',walkers)):
        if len(sys.argv)==1 or key in sys.argv[1:]: func()
