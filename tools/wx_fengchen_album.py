"""Pack the Fengchen field guide. Run from the workspace, no web service."""
import json
from pathlib import Path
import re

from wx_shanlu_album import MOD, SYS, UI, data, read, read_brush_records
from wx_fengchen_art import STYLES, DISTRICTS, TOWN, storefront

DEST = MOD.parent / 'dist/wx_fengchen'
# Two other trades for each sample settlement. The port belongs in slot 3.
CITY = [('barber','kennel'), ('port_river','taxidermist'), ('weaponsmith','armorsmith'),
        ('training_hall','fletcher'), ('alchemist','arena'), ('barber','armorsmith')]
EXTRAS = ['百炼铸剑坊','甲胄制革局','神臂弓弩坊','讲武演武馆',
          '百工丹坊','火器奇珍局','江湖易容阁','塞外驯犬坊','生死演武擂','擂台休场','江河渡头','海船码头']
# Face, hair, beard, hat, torso. Assemble with the same atlas coordinates as a battle.
MEN = [
    [(1,3,1,0,1),(2,8,3,2,2),(3,4,7,0,6),(15,20,0,12,4)],
    [(13,21,0,0,3),(18,6,4,7,5)],
    [(7,2,2,25,7),(8,3,3,0,8),(9,7,7,26,9),(16,19,0,0,15)],
    [(4,6,1,13,12),(14,3,2,15,17)],
    [(5,3,0,0,10),(6,6,6,7,14),(17,20,0,0,11)],
    [(10,2,4,27,13),(11,7,3,0,16),(12,4,7,28,18)],
]
CREW = ['山寨喽啰、绿林响马','林间弓手','塞外马贼','军镇步卒、征召兵','长兵手、强弩手','关外战帮']
PRESENTS = dict(boats='风干鱼一份、器械 4 份。行囊满时鱼折银 45 两。',screen='全队心情好转，已装配功法各得 8 点火候。',
                drum='器械 8 份、弹药 20 份。',orchid='伤员恢复约两成气血，另有 6 份伤药。',
                caravan='寄卖一匹锦，到另一座城镇的驿站收 136 两。',paper='风评加二，多一次山河图志休整机会，仍需备料。')


def text_fields(block):
    return {key: json.loads(val) for key,val in re.findall(r'(\w+)\s*=\s*("(?:\\.|[^"\\])*")',block)}


def collect():
    img,sound,sprites,rows,places,books,pacts = {},{},{},[],[],[],{}
    for idx,stem in enumerate(['busts','travelers','waycoats','weapons','line_colors']):
        path,size,records = read_brush_records(str(MOD / f'brushes/wx_{stem}_0.brush'))
        img['s'+str(idx)] = data(MOD/path)
        for rec in records:
            u,_,v,_,x,r,bot,y = rec['uv_quad']
            sprites[rec['id']] = [idx,round(size[0]*u),round(size[1]*v),x,y,r-x,y-bot]
    for name in ['wx_xuan_paper_bg','wx_btn_04_default','wx_btn_04_hover','wx_dialog_ebony_800x720']:
        img[name]=data(UI/'wx_skin'/(name+'.png'))
    for tag in ('','_night'):
        img['ridge'+tag]=data(UI/'engage'/f'wx_engage_grass_hills{tag}.png')
    img['camp']=data(UI/'wx_wayside/wx_scene_camp.png')
    img['seal']=data(UI/'wx_icons/wx_seal_cinnabar.png')
    for f in (UI/'wx_fengchen').glob('wx_*.png'):
        img[f.stem[3:]]=data(f)
    for group in ['friend','wish']:
        for f in (UI/'events').glob('wx_'+group+'_*.png'):
            img[f.stem[3:]]=data(f)
    for name in ['pact_wing','pact_jade','open_pack']+['tales_'+k for k in PRESENTS]:
        sound[name]=data(MOD/'sounds/wx_ritual'/f'wx_{name}.wav')

    sound['wind']=data(DEST/'wx_天风过九州.mp3').replace('image/png','audio/mpeg',1)
    lore = read(SYS/'wx_line_lore.nut')
    for pos,(key,block) in enumerate(re.findall(r'(\w+) = \{ (Name = [^\n]*?Habit[^\n]+)',lore)):
        people = [n for k in ('Men','Women') for n in json.loads(re.search(k+r' = (\[.*?\])',block)[1])]
        assert all(man[0] in people for man in MEN[pos])
        rows.append(dict(text_fields(block),key=key,crew=CREW[pos],people=MEN[pos]))
    assert len(rows)==6 and sorted(m[0] for unit in MEN for m in unit)==list(range(1,19))

    friends=read(SYS/'wx_old_friends.nut')
    for key in ('wing','jade'):
        pacts[key]=text_fields(re.search(key+r' = \{ (Name = .*)',friends)[1])
    wishes=[text_fields(s) for s in read(SYS/'wx_shared_wishes.nut').splitlines() if '{ ID = "' in s]
    assert len(wishes)==3
    meetings=read(MOD/'mod_wuxia/config/wx_meetings.nut')
    for match in re.finditer(r'\{\s*(Key = ".*?")\s*\}',meetings,re.S):
        piece=match[1]
        entry=text_fields(piece)
        entry['Pay']=int(re.search(r'Pay = (\d+)',piece)[1])
        entry['Cost']=json.loads(re.search(r'Cost = (\[.*?\])',piece)[1])
        entry['Prize']=PRESENTS[entry['Key']]
        books.append(entry)
    assert len(books)==6

    stock=read(SYS/'wx_goods.nut')
    names=read(SYS/'wx_street_life.nut')
    regions=text_fields(stock.split('Regions = {',1)[1].split('}',1)[0])
    other=[x for key in ('craft','guild','gate') for x in DISTRICTS[key]]
    trades=dict(zip(other,EXTRAS))
    for section,stems in DISTRICTS.items():
        for k in stems:
            base=storefront(k,section)
            for tag in ['','_b','_night','_night_b']:
                f=TOWN/(base+tag+'.png')
                img[base+tag]=data(f)
    for key,(side1,side2) in zip(STYLES,CITY):
        payload = re.search(r'\b'+key+r' = \{ (Name = .*?) \}',stock,re.S)[1]
        goods = text_fields(payload)
        for field in ['Cost','Margin']:
            goods[field]=int(re.search(field+r' = (\d+)',payload)[1])
        goods['To']=json.loads(re.search(r'To = (\[.*?\])',payload)[1])
        img['goods_'+key]=data(UI/'items/misc'/f'wx_goods_{key}_large.png')
        placards=json.loads(re.search(r'\b'+key+r' = (\[.*?\])',names)[1])
        labels=dict(zip(DISTRICTS[key],placards))
        labels.update(trades)
        slots=[]
        for k in ['temple',side2,'marketplace',side1,'tavern','crowd']:
            district = key if k not in trades else next(d for d in DISTRICTS if k in DISTRICTS[d])
            slots.append([storefront(k,district),labels[k]])
        floors = ['square_'+key]
        for tag in ('','_night'):
            img[floors[0]+tag]=data(TOWN/f'wx_square_{key}{tag}.jpg').replace('image/png','image/jpeg',1)
        places.append(dict(key=key,name=regions[key],slots=slots,floors=floors,goods=goods,
                           voice=re.search(r'\b'+key+r' = "([^"]+)"',names)[1]))
    for key in ('harbor','snow'):
        for tag in ('','_night'):
            img['square_'+key+tag]=data(TOWN/f'wx_square_{key}{tag}.jpg').replace('image/png','image/jpeg',1)
    # The optional rehearsal may start from any of the six contacts.
    circuit={d['Want']:d['Street'] for d in books}
    for origin in STYLES:
        dest=origin
        for step in range(len(books)):
            assert circuit[dest] in next(c['goods']['To'] for c in places if c['key']==dest)
            dest=circuit[dest]
            assert (dest==origin)==(step+1==len(books))
    return dict(img=img,sound=sound,sprites=sprites,rows=rows,places=places,books=books,pacts=pacts,wishes=wishes)


if __name__ == '__main__':
    DEST.mkdir(parents=True,exist_ok=True)
    html = read(Path(__file__).with_suffix('.html'))
    payload = json.dumps(collect(),ensure_ascii=False,separators=(',',':')).replace('</','<\\/')
    output = DEST/'wx_风尘故交画册.html'
    output.write_text(html.replace('/*wx_assets*/null',payload),encoding='utf8')
    print(output.name,output.stat().st_size)
