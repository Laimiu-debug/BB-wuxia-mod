"""Assemble a local trial kit from an already checked candidate. No client or install."""
from __future__ import annotations

import argparse
import csv
import hashlib
import io
from pathlib import Path
import subprocess
import sys
import zipfile

from wx_qa_report import QA, check, folder, meta
from wx_stage import digest

ROOT = QA.parent.parent
BOM = b'\xef\xbb\xbf'


def trial_fights(entries, controls):
    output = io.StringIO(newline='')
    table = csv.writer(output)
    table.writerow(['分组', '批次', '双方各人数', '种子', '速度', '招式特效', '武侠主动数', '实测行动段',
                    '回合数', '结果代码', '整战毫秒', '更新中位毫秒', '更新P95毫秒', '最长更新毫秒',
                    '行动中位毫秒', '行动P95毫秒', '最长行动毫秒', '评估状态毫秒', '演出移动状态毫秒',
                    '其他毫秒', '菜单私有字节', '菜单句柄', '战中采样最高私有字节'])
    for group, runs in [('主包', entries), ('对照', controls)]:
        for e in runs:
            for t in e.get('timing', []):
                times = [t[timer][key] for timer in ('updateMS', 'turnMS') for key in ('p50', 'p95', 'maximum')]
                phases = [t['phaseMS'][name] for name in ('evaluating', 'playing', 'other')]
                check(sum(phases) == t['durationMS'], 'missing timeline')
                table.writerow([group, e['name'], e['size'], t['seed'], e['speed'],
                                ('开' if e['effects'] else '关') if group == '主包' else '无武侠包',
                                t['wxActives'], t['intervals'], len(t['rounds']), t['result'], t['durationMS'],
                                *times, *phases, t['after']['private'], t['after']['handles'], t['peakPrivate']])
    return BOM + output.getvalue().encode()


def trial_loading(entries, controls):
    output = io.StringIO(newline='')
    table = csv.writer(output)
    table.writerow(['分组', '批次', '场次', '开始至部署秒', '部署至首人行动秒', '首人行动至胜负秒',
                    '胜负至显示结果秒', '显示结果至清理完成秒', '总秒数', '战前菜单等待轮询次数'])
    for group, runs in [('主包', entries), ('对照', controls)]:
        for e in runs:
            for row in e['logSeconds'].get('phaseSeconds', []):
                seconds = [row[k] for k in ('toSpawn', 'toFirstTurn', 'turns', 'toResults', 'toMenu')]
                polls = e.get('menuWaitPolls')
                table.writerow([group, e['name'], row['battle'], *seconds, sum(seconds),
                                polls[row['battle']-1] if polls else ''])
    return BOM + output.getvalue().encode()


def study_days(entries):
    output = io.StringIO(newline='')
    table = csv.writer(output)
    table.writerow(['批次', '第几日', '清晨银两', '清晨存粮', '当日发饷', '补粮份数', '补粮花费',
                    '进镇次数', '拆招胜算%', '结果', '火候增加', '至大成尚差', '交情增加', '本次交情',
                    '当日上午剩余冷却', '上午银两', '上午余粮', '其他收支', '次日清晨或终点银两', '当日事件', '事件选项序号与银两变化', '事件带来少室交情变化', '遇袭撤退次数', '撤退后生还人数', '撤退前后银两变化'])
    for e in entries:
        if 'term' not in e:
            continue
        for morning in e['mornings']:
            day = morning['morning']
            receipt = e['ledger'][day - 1]
            food = [r for r in e['provisions'] if r['day'] == day]
            wage = sum(r['wage'] for r in e['payrolls'] if r['dailyPay'] == day)
            lesson = next((r for r in e['practices'] if r['practiceDay'] == day), {})
            seen = next((r for r in e['calendarLog'] if r['closeDay'] == day), {})
            trips = [r['resumed'] for r in e.get('studyDetours', []) if r['resumed']['resumeDay'] == day]
            table.writerow([e['name'], day, morning['money'], morning['food'], wage, sum(r['restock'] for r in food),
                            sum(r['spent'] for r in food), sum(r['stop'] == day for r in e['visits']),
                            lesson.get('chance'), {'true': '胜', 'false': '负'}.get(lesson.get('won')),
                            lesson.get('exp'), lesson.get('left'), lesson.get('relation'), lesson.get('standing'),
                            seen.get('cd'), seen.get('silver'), seen.get('food'), receipt['other'], receipt['end'],
                            ' / '.join(receipt['events']),
                            ' / '.join(f"{item['encountered']} 第{item['choice']+1}项 {item['change']:+d}"
                                       for item in e['encounters'] if item['day'] == day and 'change' in item),
                            sum(item.get('standing', 0) for item in e['encounters'] if item['day'] == day),
                            len(trips), ' / '.join(str(r['survivors']) for r in trips),
                            sum(r['after'] - r['before'] for r in trips)])
    return BOM + output.getvalue().encode()


def readme(ev):
    return f"""山海武侠　普通流程试玩
版本标记 {ev['version']}　主包指纹前八位 {ev['sha256'][:8]}

只想听歌时，解压外层后双击 wx_listen.html。浏览器离线打开即可。第三段把同样的交手声放在无配乐和有配乐的环境里。听辨结果只在本地导出。

安装前
这份是本地测试候选。请用有 Modern Hooks 的独立游戏环境，退出游戏后再换包。主包声明游戏版本要求为 1.5.2-3 或更高，与 Legends、Reforged 冲突。没有附带游戏、DLC、汉化、Hooks、测试程序或存档。
先备份现用主包和个人存档。请开新档体验，避免用本次候选覆盖长期战役。既有档案里已经丢失的字段无法靠本次修正还原。测试版档案也不保证能回退给旧版读取。

安装与回退
1. 只解开外层压缩包。把原有武侠包移到游戏目录之外，确保 data 下只有一份主包。
2. 将 data/mod_wuxia.zip 原样放到游戏 data 目录。
3. 如要听新配乐，将 optional/mod_wx_journey_music.zip 也原样放到同一 data 目录。两首歌进入地图和绿林遭遇的候选曲库。进入场景时未必随机播放到它们。
4. 要恢复原曲库，退出游戏后将配乐附包移出 data。要恢复旧版，先移出两包，再换回原来的主包与对应存档。请勿在运行中热换。

试玩
想独立体验时，先开「初走江湖 · 威远散镖队」，打完两场再翻 docs/wx_first_steps.md。
qa/wx_directions.png 对照两种尸傀入场、换边、受伤与复起的朝向。图片按游戏图集和客户端翻转记录排版。旁边的同名 JSON 文件给出纸符中心、图集里受伤前后的比对数量和原始记录的指纹。
docs/wx_foundation_audit.md 记录了修改、复查和已知的限制。qa 里只含核对用图片与整理后的数据。官军混编演武使用两个电脑控制的队伍。计时来自脚本更新和行动条，无法代表真实帧率、鼠标延迟或长期战役流畅度。
qa/wx_loading.csv 按日志整秒记录进场、行动、结算与清理。qa/wx_study.csv 按日列少室起源试走结果。上午读数在当天进镇之前，首日从出生点出发，终日只观察至上午。其他收支按起止余额、粮价与日饷核算，另列各次事件选项、当场银两增减及对少室交情的影响。
配乐管弦声部与部分打击乐采用 Versilian VSCO 2 CE 的 CC0 单音采样。
https://versilian-studios.com/vsco-community/
主包 SHA-256　{ev['sha256']}
""".replace('\n', '\r\n')


def assemble(stage: str, target: Path):
    origin = folder(stage)
    evidence = origin / 'wx_evidence.json'
    ev = meta(evidence)
    records = ev['checks'] + ev['controls']
    check(records and all(r['name'].startswith('wx_') for r in records), 'no verified runs')
    subprocess.run([sys.executable, '-B', str(Path(__file__).with_name('wx_qa_report.py')), stage,
                    *[e['name'] for e in records]], check=True)
    check(ev == meta(evidence), 'report changed during verification')
    main = origin / 'mod_wuxia.zip'
    optional = QA / 'wx_music' / 'mod_wx_journey_music.zip'
    check(digest(main) == ev['sha256'], 'main ZIP changed')
    check({e['music']['sha256'] for e in ev['checks'] if 'music' in e} == {digest(optional)},
          'missing optional pack test')
    check(any('soundcheck' in e for e in ev['checks']) and
          any('music' in e and 'visit' in e for e in ev['checks']), 'missing game audio checks')
    songs = QA / 'wx_listen' / 'wx_listen.html'
    check(b'data:audio/mpeg;base64,' in songs.read_bytes(), 'not an offline audition')
    check(target.parent == ROOT / 'dist' and target.resolve() == target and not target.exists(),
          'use a new file name under dist')
    audit = (ROOT / 'docs/wx_foundation_audit.md').read_bytes()
    check(ev['sha256'].encode() in audit, 'update the audit for this specific build first')
    art = origin / 'wx_directions.png'
    proof = meta(origin / 'wx_directions.json')
    check(proof['archive'] == ev['sha256'] and proof['screenshot'] == digest(art) and
          any(e['log'] == proof['log'] and e.get('revivals') and e.get('directionSamples') for e in ev['checks']),
          'rebuild the facing preview from this release and a verified revival')
    faces = [e for e in ev['checks'] if e.get('directionSamples') and e.get('revivals')]
    pairs = proof['injuryPairs']
    check(proof['directionLogs'] == [e['log'] for e in faces] and
          proof['observed'] == sum(e['directions'] for e in faces) and
          pairs['total'] == pairs['identical'] + pairs['different'] > 0, 'incomplete facing coverage')
    previews = (QA / 'wx_layout/wx_opening_cases.csv').read_bytes()
    check(len(previews.decode('utf-8-sig').splitlines()) == 36, 'need 35 opening cases')
    # This list, never a directory glob, defines every file a tester will receive.
    contents = {
        'wx_先读我.txt': BOM + readme(ev).encode(),
        'data/mod_wuxia.zip': main.read_bytes(),
        'optional/mod_wx_journey_music.zip': optional.read_bytes(),
        'wx_listen.html': songs.read_bytes(),
        'docs/wx_first_steps.md': (ROOT / 'docs/wx_first_steps.md').read_bytes(),
        'docs/wx_foundation_audit.md': audit,
        'qa/wx_evidence.json': evidence.read_bytes(),
        'qa/wx_directions.png': art.read_bytes(),
        'qa/wx_directions.json': (origin / 'wx_directions.json').read_bytes(),
        'qa/wx_study.csv': study_days(ev['checks']),
        'qa/wx_loading.csv': trial_loading(ev['checks'], ev['controls']),
        'qa/wx_fights.csv': trial_fights(ev['checks'], ev['controls']),
        'qa/wx_opening_cases.csv': previews,
    }
    sums = {name: hashlib.sha256(data).hexdigest() for name, data in contents.items()}
    contents['wx_sha256.txt'] = ''.join(f'{value}  {key}\r\n' for key, value in sums.items()).encode()
    with zipfile.ZipFile(target, 'x') as out:
        for name, data in contents.items():
            out.writestr(zipfile.ZipInfo(name), data, compress_type=zipfile.ZIP_STORED if name.endswith('.zip')
                         else zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(target) as final:
        check(final.namelist() == list(contents), 'file list mismatch')
        for name, data in contents.items():
            check(final.read(name) == data, name + ' did not round-trip')
    print(target, target.stat().st_size, digest(target))


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('stage')
    args = ap.parse_args()
    report = meta(folder(args.stage) / 'wx_evidence.json')
    assemble(args.stage, ROOT / 'dist' / ('wx_playtest_' + report['sha256'][:8] + '.zip'))
