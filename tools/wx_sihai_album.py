"""Pack the local Four Seas listening folio. No web requests and no game runtime."""
import base64
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MOD = ROOT / 'mod_wuxia'
DEST = ROOT / 'dist' / 'wx_sihai'
UI = MOD / 'gfx' / 'ui'


def embed(file):
    mime = {'.wav': 'audio/wav', '.mp3': 'audio/mpeg', '.png': 'image/png'}[file.suffix]
    return 'data:' + mime + ';base64,' + base64.b64encode(file.read_bytes()).decode()


def preview(name):
    return embed(DEST / ('wx_' + name + '.png'))


def folio():
    systems = MOD / 'mod_wuxia' / 'systems'
    road = (systems / 'wx_wayfarers.nut').read_text('utf-8-sig')
    cast = []
    for row in road.split('road.Rows = [')[1].split('];')[0].split('},'):
        fields = dict(re.findall(r'(\w+) = "([^"]+)"', row))
        key = fields['Key']
        chapter = road.split('road.Tales <- {')[1].split('\n\t' + key + ' = {')[1].split('\n\t}')[0]
        tale = dict(re.findall(r'(\w+) = "([^"]+)"', chapter))
        cast.append(dict(name=fields['Name'], role=fields['Role'], title=fields['Title'],
                         group=fields['Group'], say=fields['Say'], story=tale['Title'], ask=tale['Ask'],
                         cost=int(re.search(r'Price = (\d+)', row)[1]),
                         man=embed(UI/'events'/('wx_guest_'+key+'.png')),
                         art=embed(UI/'events'/('wx_oath_'+key+'.png'))))
    scout = (MOD / 'ui/mods/mod_wuxia/screens_wuxia.js').read_text('utf-8-sig')
    landscapes = []
    for key, name in re.findall(r"(\w+): '([^']+)'", scout):
        file = UI / 'engage' / ('wx_engage_'+key+'.png')
        if file.exists():
            landscapes.append([name, embed(file), embed(file.with_name(file.stem+'_night.png'))])
    assert len(landscapes) == 18 and len(cast) == 6
    scenes = [
        ('顺路捎信', '送信能顺道结识同伴。缺一位护卫，就替老艄公去找茶铺许婆婆。', 0),
        ('收下荐帖', '把平安信带到青石镇。舍了这趟脚钱，换许婆婆一封荐帖。', 0),
        ('凭帖相邀', '荐帖能请行舟先来。换货要等少室行者到店，给他安家的 590 两也可以慢慢攒。', 0),
        ('行功图', '同一门内功，这一场跟着同伴走「雁行」，下一场也能独守一翼。', 2),
        ('雪林夜战', '两杆旗之间能看清脚下的地势。敌人露出多少，哨报就讲多少。', 1),
        ('荒丘日战', '从雪林到荒丘，战前景色跟着脚下的路和时辰走。', 2),
        ('同袍传艺', '救过你的同伴，可以把一门练到二重的入门功夫传给你。师父不损火候。', 0),
        ('四海来客', '换个开局，再去找威远镖客陆三江。各地的行期不同，每四日换一席。', 0),
        ('一席旧事', '和他打过一场，再听听黑水渡那次断绳。你会让他授徒，还是替全队牵线换货？', 0)
    ]
    names = ['云海同舟','风起渡头','千骑过关','长风得意','灯火照归人','空一盏','雨渡关山','七曲试听','行功与故交']
    tunes = [[name, embed(DEST / ('wx_'+name+('.wav' if i == 8 else '.mp3')))] for i,name in enumerate(names)]
    return dict(scenes=[[a,b,c,preview(a)] for a,b,c in scenes], cast=cast, land=landscapes,
                battle=preview('战后四景'), tunes=tunes, scouts=[embed(p) for p in sorted((UI/'orientation').glob('wx_*_orientation.png'))],
                paper=embed(UI/'wx_skin/wx_xuan_paper_bg.png'), ink=embed(UI/'wx_icons/wx_seal_cinnabar.png'),
                seals=[embed(UI/'perks'/('wx_breath_'+k+'.png')) for k in ('pair','lone','guard','rush','turn','tide','heart','cloth','seal')])


def main():
    data = json.dumps(folio(), ensure_ascii=False, separators=(',', ':')).replace('</', '<\\/')
    html = Path(__file__).with_suffix('.html').read_text('utf-8').replace('/*WX_ALBUM*/null', data)
    target = DEST/'wx_四海画册.html'
    target.write_text(html,encoding='utf-8')
    print(target, target.stat().st_size)


if __name__ == '__main__':
    main()
