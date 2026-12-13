"""Recheck isolated candidate, client and logs. Output contains no game or player files."""
from __future__ import annotations

import argparse
import collections
import html
from itertools import pairwise
import json
from pathlib import Path
import re
import zipfile

from wx_stage import build, digest, verify

QA = build.ROOT / 'dist' / 'wx_qa'
EXPECTED = {
    'Unexpected file or directory found: ' + x
    for x in ('mod_bbmod_zhcn.zip', 'mod_fox_008.zip', 'mod_wuxia.zip', 'mod_wx_trial_probe.zip')
}


def check(value, message):
    if not value:
        raise ValueError(message)


def folder(name: str) -> Path:
    path = QA / name
    check(re.fullmatch(r'[a-zA-Z0-9_-]{1,64}', name) and path.resolve() == path and path.is_dir(), name)
    return path


def meta(path: Path):
    return json.loads(path.read_text('utf-8-sig'))


def coarse_clock(raw, case):
    """Read wall-clock log markers (whole seconds). Never log launch arguments."""
    # Read only a timestamp and fixed start of a message. The original game
    # logs may contain names, local files and platform details.
    rows = re.findall(r'<div class="time">(\d\d:\d\d:\d\d)</div><div class="tag">[^<]*</div>'
                      r'<div class="text">([^<]{0,96})', raw)
    if not rows:
        return {}

    def at(starts):
        for t, line in rows:
            if line.startswith(starts):
                h, m, s = map(int, t.split(':'))
                return h * 3600 + m * 60 + s
        raise ValueError('missing timed marker ' + starts)

    def span(a, b):
        return (at(b) - at(a)) % 86400

    menu = "Screen 'MainMenuScreen' successfully registered"
    values = dict(firstLogToMenuRegistration=span('', menu))
    if case not in ('world', 'items', 'jiuwei'):
        times = {}
        for clock, line in rows:
            m = re.match(r'\[WX-CHECK\] ' + re.escape(case) + r' (\d+) (finished=|launch=|spawn size=|turn=|end=|result displayed)', line)
            if m:
                h, minute, sec = map(int, clock.split(':'))
                times.setdefault((int(m[1]), m[2]), h * 3600 + minute * 60 + sec)
        stages = []
        for i, marker in times:
            if marker != 'finished=' or (i-1, 'launch=') not in times:
                continue
            parts = [(i-1, 'launch='), (i, 'spawn size='), (i, 'turn='), (i, 'end='),
                     (i, 'result displayed'), (i, 'finished=')]
            labels = ['toSpawn', 'toFirstTurn', 'turns', 'toResults', 'toMenu']
            if all(k in times for k in parts):
                elapsed = [(times[b] - times[a]) % 86400 for a, b in pairwise(parts)]
                check(sum(elapsed) == (times[parts[-1]] - times[parts[0]]) % 86400, 'log time order')
                stages.append(dict(battle=i, **dict(zip(labels, elapsed, strict=True))))
        if stages:
            values['phaseSeconds'] = stages
        gaps = [(times[i + 1, 'spawn size='] - time) % 86400 for (i, key), time in times.items()
                if key == 'finished=' and (i + 1, 'spawn size=') in times]
        if gaps:
            values.update(finishToNextSpawn=gaps, longerThan20s=sum(seconds > 20 for seconds in gaps))
    if case == 'world':
        lead = '[WX-CHECK] world 1 '
        values.update(buildRequestToMapCheck=span(lead + 'generate ', lead + 'map='),
                      buildRequestToPauseTest=span(lead + 'generate ', lead + 'time=manual'))
    return values


def stops(checks, timing):
    """Pair sampled slot intervals with that round's leading actor.

    Use the same real-time counter for all categories. No claiming CPU
    timings, realized video FPS or player input latency from this trace.
    """
    fights = iter(timing)
    current = None
    for row in checks:
        if row.startswith('spawn size='):
            current = next(fights)
            current.update(phaseMS=dict(evaluating=0, playing=0, other=0), rounds=[], slowest=0)
            end = 0
        elif row.startswith('actor='):
            values = re.fullmatch(r'actor=(\d+) round=(\d+) atMS=(\d+) evalMS=(\d+) motionMS=(\d+) otherMS=(\d+)', row)
            check(current is not None and values, 'missing action context')
            key, turn, at, thinking, playing, other = map(int, values.groups())
            diff = at - end
            check(diff == thinking + playing + other and turn > 0, 'unattributed action time')
            end = at
            rounds = current['rounds']
            if not rounds or rounds[-1]['index'] != turn:
                check(not rounds or turn > rounds[-1]['index'], 'round regression')
                rounds.append(dict(index=turn, slots=0, elapsedMS=0))
            rounds[-1]['slots'] += 1
            rounds[-1]['elapsedMS'] += diff
            current['phaseMS']['evaluating'] += thinking
            current['phaseMS']['playing'] += playing
            current['phaseMS']['other'] += other
            if diff >= current['slowest']:
                current['slowest'] = diff
                current['longest'] = dict(actor=key, round=turn, atMS=at, evalMS=thinking,
                                          motionMS=playing, otherMS=other)
        elif row.startswith('timing totalMS='):
            check(current and current['rounds'] and sum(r['slots'] for r in current['rounds']) == current['intervals']
                  and sum(current['phaseMS'].values()) == current['durationMS']
                  and abs(current['turnMS']['maximum'] - current['slowest']) <= 1, 'missing or duplicate action')
            current = None
    check(current is None and next(fights, None) is None, 'missing battle timeline')


def inspect(name, reference, client):
    src = folder(name)
    manifest = meta(src / 'wx_verified.json')
    case = manifest['trial']
    baseline = case == 'control'
    sha = manifest['archive'] if baseline else reference['archive']
    optional = manifest.get('journey')
    check((manifest.get('runner') or optional) and not manifest['debug'] and not manifest['selftest'], 'not a release probe')
    data = src / 'client' / 'data' if optional else src
    base = folder(manifest['candidate']) if 'candidate' in manifest else data
    check(digest(base / 'mod_wuxia.zip') == manifest['archive'] == sha, 'wrong build')
    if baseline:
        check(manifest['version'] == 'control' and 'candidate' not in manifest and
              not manifest['case'].get('calendar') and not optional, 'expected tactical control')
        with zipfile.ZipFile(base / 'mod_wuxia.zip') as pack:
            check(pack.namelist() == ['wx_qa_control.txt'], 'control must have no gameplay content')
    check(manifest['local_client'] == client, 'different test client or dependencies')
    check(digest(data / 'mod_wx_trial_probe.zip') == manifest['probe'], 'changed probe')
    logs = list(src.glob('wx_menu_*/log.html'))
    check(len(logs) == 1 and logs[0].resolve().is_relative_to(src), 'missing or ambiguous log')
    result = meta(logs[0].with_name('wx_result.json'))
    check(result['archive'] == sha and result['probe'] == manifest['probe'] and result['stage'] == name
          and result['log'] == digest(logs[0]) and result['profileRestored'], 'log or profile check')
    raw = logs[0].read_text('utf-8', errors='replace')
    rows = [(cls, html.unescape(re.sub(r'<[^>]*>', '', line))) for cls, line in re.findall(
        r'<div class="row ([^"]+)"><div class="entry-container">.*?<div class="text">(.*?)</div>', raw, re.S)]
    check(rows and not re.search(r'row (error|critical)', raw), 'engine error')
    check('MainMenuScreen' in raw and ('[mod_wuxia] Loaded' not in raw if baseline else
          '[mod_wuxia] Loaded v' + reference['version'] + ' ' in raw), 'startup')
    passed = [text for _, text in rows if text.startswith('[WX-PROBE] PASS ')]
    check(len(passed) == 1 and '[WX-PROBE] FAIL' not in raw and
          passed[0].split()[2] == ('boss_jiuwei' if case == 'jiuwei' else case), 'probe did not return exactly once')
    warnings = [text for cls, text in rows if cls == 'warning']
    expected = set(EXPECTED)
    if optional:
        filename = 'mod_wx_journey_music.zip'
        check(result['journey'] == optional == digest(data / filename) == digest(QA / 'wx_music' / filename),
              'optional music mismatch')
        expected.add('Unexpected file or directory found: ' + filename)
    unexpected = [w for w in warnings if w not in expected and not w.startswith('The game uses modified files')]
    check(not unexpected, f'{len(unexpected)} unexpected warnings, inspect the private log')
    entry = dict(name=name, trial=case, archive=sha, probe=manifest['probe'], log=result['log'],
                 profileRestored=True, engineModNotices=len(warnings), logSeconds=coarse_clock(raw, case))
    if manifest.get('portraits'):
        entry['portraitRequests'] = sum(v.startswith(('[WX-PORTRAIT] path ', '[WX-PORTRAIT] player ')) for _, v in rows)
        check(entry['portraitRequests'] > 0, 'no original image calls observed')
        frames = [v for _, v in rows if v.startswith('[WX-PORTRAIT] refresh ')]
        queries = [v for _, v in rows if v.startswith('[WX-PORTRAIT] query ')]
        if frames or queries:
            entry.update(portraitRefresh=dict(same=sum(v.endswith('same=true') for v in frames),
                                              changed=sum(v.endswith('same=false') for v in frames),
                                              queries=len(queries),
                                              gone=sum(v.endswith('ok=false') for v in queries)))
    if 'processLog' in result:
        path = logs[0].with_name('wx_process.json')
        check(digest(path) == result['processLog'], 'process log changed')
        measurements = meta(path)
        check(measurements and all(0 < r['workingSet'] <= r['peakWorkingSet'] and r['privateBytes'] > 0
                                   for r in measurements), 'invalid process data')
        check(all(b['elapsedMS'] > a['elapsedMS'] and b['cpuMS'] >= a['cpuMS']
                  for a, b in pairwise(measurements)), 'non-monotonic samples')
        entry['process'] = dict(sha256=result['processLog'], samples=len(measurements),
                                elapsedMS=measurements[-1]['elapsedMS'], cpuMS=measurements[-1]['cpuMS'],
                                peakWorkingSet=max(r['peakWorkingSet'] for r in measurements),
                                maxSampledPrivate=max(r['privateBytes'] for r in measurements))
        if 'virtualBytes' in measurements[0]:
            check(all(0 < row['virtualBytes'] <= row['peakVirtualBytes'] and
                      0 < row['availableCommit'] <= row['commitLimit'] and row['availablePhysical'] > 0
                      for row in measurements), 'bad headroom sample')
            entry['process'].update(peakVirtual=max(r['peakVirtualBytes'] for r in measurements),
                                    minCommitHeadroom=min(r['availableCommit'] for r in measurements),
                                    minPhysicalHeadroom=min(r['availablePhysical'] for r in measurements))
    if optional:
        matched = re.search(r'\[wx_journey_music\] maps=(\d+) combat=(\d+) linked=(\d+) prefix=', raw)
        check(matched and min(int(v) for v in matched.groups()) > 0, 'missing playlist registration')
        entry['music'] = dict(sha256=optional, maps=int(matched[1]), combat=int(matched[2]), linked=int(matched[3]))
    cfg = manifest.get('case', {}) if case == 'jiuwei' else manifest['case']
    checks = [v.split(' ', 3)[3] for _, v in rows if v.startswith('[WX-CHECK] ' + case + ' ')]
    retries = [int(match[1]) for v in checks if (match := re.fullmatch(r'launch=\d+ waited=(\d+)', v))]
    if retries:
        check(len(retries) == cfg['runs'], 'missing menu readiness check')
        entry['menuWaitPolls'] = retries
    mode = cfg.get('gameMute', False)
    check(('audio=game_master_zero' in checks) == mode, 'audio launch mode differs')
    entry['audio'] = 'muted-game-master' if mode else 'nosound'
    check(result.get('audio', 'nosound') == entry['audio'], 'audio mode was not verified by the launcher')
    if case == 'jiuwei':
        # A scripted state transition only. It ends as soon as the character
        # revives and is deliberately not counted as a fight or a win.
        revival = re.fullmatch(r'\[WX-PROBE\] PASS boss_jiuwei injury break swap duet revival (\d+)', passed[0])
        check(revival and int(revival[1]) > 0 and raw.count('[WX-PROBE] passive swap confirmed') == 1,
              'missing swap and sacrifice sequence')
        entry.update(scriptedTransition=True, revivedHP=int(revival[1]))
    elif case == 'items':
        for tag in ('variants=2808 scripts=18 seeds=100..255 drift=0 looks=2028', 'brew recipes=65 ', 'kits=32 ', 'schemas=1..4 ', 'affinity=10 ',
                    'infuse=cap ', 'bind=explicit ', 'recruits=88 ', 'repair old pools=', 'origins=6 ',
                    'coats=6 ', 'practice shared ', 'party=5 ', 'formation=active reserve solo unarmed restore sealed ok'):
            check(any(s.startswith(tag) for s in checks), 'missing check ' + tag)
        entry.update(itemRolls=2808, gearLooks=2028)
        if 'readback' in manifest:
            check('independent process restored 36 snapshots' in checks, 'missing readback')
            entry['readback'] = manifest['readback']
    elif case == 'world':
        check(passed[0].endswith(f"{cfg['origin']} seed={cfg['seed']} clean return"), 'world identity')
        entry.update(origin=cfg['origin'], seed=cfg['seed'])
        check(any(s.startswith('supplies=8 ') for s in checks), 'missing live asset tooltips')
        entry['labelPlacementNotes'] = raw.count('Failed to find decent spot for region label.')
        check('time=manual play=ok pause=ok' in checks, 'startup auto-pause still locked')
        entry['canUnpause'] = True
        tags = ['map', 'paths', 'start', 'panels', 'rules', 'line']
        battle = cfg.get('escape') and not cfg.get('term') and any(v.startswith('escape=') for v in checks)
        if battle:
            tags += ['escape', 'parties']
            if any(v.startswith('undead=') for v in checks):
                tags.append('undead')
            if 'road result=retreated' in checks:
                tags.append('withdrawal')
        elif cfg.get('visit'):
            tags += ['arrived', 'market', 'recruit', 'visit']
            if cfg.get('lesson'):
                tags.append('lesson')
            if cfg.get('sale'):
                tags.append('sale')
        if cfg.get('soundcheck'):
            tags.append('soundcheck')
            check(optional and 'soundcheck=2 cues=34 master=0 restoredList=1' in checks and
                  [line.split('/')[-1].removeprefix('selected=') for line in checks if line.startswith('selected=')] ==
                  ['wx_wanren.ogg', 'wx_dujiang.ogg'], 'missing game audio calls')
        if battle and cfg.get('hold'):
            tags.append('hold')
            if any(s.startswith('opportunities=') for s in checks):
                tags.append('opportunities')
            if 'road result=won' in checks:
                tags.append('victory')
        if cfg.get('expedition'):
            check(battle, 'expedition did not encounter any party')
            tags.append('contact')
            if cfg.get('patrol'):
                tags.append('patrol')
            if cfg.get('exchange'):
                tags.append('exchange')
                check('withdrawal' in tags, 'attacker lost on retreat')
        if cfg.get('delivery'):
            tags.append('delivery')
        if cfg.get('calendar') and not battle:
            tags.append('calendar')
        if any(v.startswith('ambition=') for v in checks):
            tags.append('ambition')
        if cfg.get('receipts'):
            tags.append('receipts')
        if cfg.get('term'):
            tags += ['termRoute', 'term']
        if not battle and not cfg.get('term') and cfg['origin'] in ('shaolin_monks', 'blood_remnant'):
            tags.append('moral')
        for tag in tags:
            line, = [v for v in checks if v.startswith(tag + (' ' if tag == 'paths' else '='))]
            fields = dict(re.findall(r'(\w+)=([\w.-]+)', line))
            check(fields, 'missing map metrics')
            entry[tag] = {k: int(v) if v.isdecimal() else v for k, v in fields.items()}
        check(entry['paths']['town'] == 'true' and entry['panels']['inactive'] == 0
              and entry['map']['maxID'] < 64 and entry['start']['start'] == cfg['origin'], 'map issues')
        check(entry['rules']['rules'] == cfg['origin'] and entry['line']['line'] == entry['start']['roster']
              and (cfg['origin'] != 'jianghu_start' or entry['line']['handoff'] == 'true'), 'wrong formation')
        if 'ambition' in entry:
            row = entry['ambition']
            check(row['choices'] >= 3 and row['ambition'].startswith('ambition.') and row['ambition'] != 'ambition.none',
                  'ambition check')
        if 'receipts' in entry:
            rc = entry['receipts']
            check(rc['receipts'] == 'ok' and rc['prices'] == 7 and rc['poor'] == 2 and rc['cost'] == 240
                  and rc['tools'] == 1 and rc['ammo'] == 3 and rc['standing'] == 11
                  and 0 < rc['people'] <= entry['start']['roster'] and rc['books'] >= rc['people']
                  and rc['exp'] > 0, 'unexpected vendor or mastery receipt')
        if 'term' in entry:
            def steps(name):
                return [{k: int(v) if v.lstrip('-').isdecimal() else v for k, v in re.findall(r'(\w+)=([\w.-]+)', line)}
                        for line in checks if line.startswith(name + '=')]
            term, days = entry['term'], cfg['term']
            mornings, wages, town_stops = steps('morning'), steps('dailyPay'), steps('stop')
            study, shopping, evenings = steps('practiceDay'), steps('restock'), steps('closeDay')
            check(entry['termRoute']['days'] == days == term['end'] and term['term'] == 'ok'
                  and entry['termRoute']['termRoute'] > 0 and term['roster'] > 0, 'term end')
            check([m['morning'] for m in mornings] == list(range(1, days + 1))
                  and [m['dailyPay'] for m in wages] == list(range(2, days + 1))
                  and [m['closeDay'] for m in evenings] == list(range(2, days + 1)), 'calendar skipped')
            # A stop can contain several food purchases. Pair receipts with the
            # town balance before validating the aggregate change across days.
            day = 0
            restocks = iter(shopping)
            for line in checks:
                if line.startswith('stop='):
                    day = int(line.split()[0].split('=')[1])
                    cash = int(re.search(r'\bmoney=(\d+)', line)[1])
                elif line.startswith('restock='):
                    check(day > 0, 'purchase without a market')
                    receipt = next(restocks)
                    cash -= receipt['spent']
                    check(receipt['cash'] == cash and receipt['restock'] > 0, 'invalid market receipt')
                    receipt['day'] = day
            check(sum(m['wage'] for m in wages) == term['wages'] > 0 and term['packs'] == len(shopping)
                  and term['expenses'] == sum(m['spent'] for m in shopping)
                  and term['bought'] == sum(m['restock'] for m in shopping)
                  and term['start'] == entry['start']['money'] and term['foodStart'] == entry['start']['food']
                  and term['balance'] == term['start'] - term['expenses'] - term['wages'] + int(term['additional'])
                  and term['foodEnd'] == evenings[-1]['food'] and term['balance'] == evenings[-1]['silver'],
                  'term expenses')
            check(len(town_stops) == term['visits'] >= term['lessons'] == len(study) > 0
                  and all(m['cd'] == 5 and m['exp'] > 0 and m['relation'] > 0 and 0 <= m['chance'] <= 100
                          and m['won'] in ('true', 'false') for m in study)
                  and all(b['practiceDay'] >= a['practiceDay'] + 5 for a, b in pairwise(study))
                  and term['exp'] == sum(m['exp'] for m in study)
                  and term['earned'] == sum(m['relation'] for m in study), 'term tuition or cooldown')
            # A study trip can resume after multiple ordinary interceptions.
            # Preserve all callbacks, even if the party loses a member on the way.
            detours = []
            if cfg.get('escape'):
                columns = [steps(k) for k in ('interceptedDay', 'parties', 'withdrawal', 'escape', 'resumeDay', 'undead')]
                n = len(columns[0])
                check(all(len(c) == n for c in columns) and checks.count('confirm retreat') == n
                      and checks.count('road result=retreated') == n, 'incomplete study detour')
                for i, (stop, power, practice, finish, resumed, enemies) in enumerate(zip(*columns, strict=True), 1):
                    check(1 <= stop['interceptedDay'] == resumed['resumeDay'] <= days
                          and stop['index'] == resumed['index'] == i and resumed['path'] >= 0
                          and finish['callbacks'] == 1 and finish['stale'] == 0
                          and finish['escape'] == 'retreated' and finish['units'] >= 2 and finish['turns'] > 0
                          and power['parties'] > 0 and float(power['hostile']) > 0 and 24 <= power['preview'] <= 76,
                          'incomplete retreat or return')
                    check(practice['withdrawal'] + practice['acted'] == finish['survivors'] == resumed['survivors'] > 0
                          and practice['held'] >= practice['withdrawal']
                          and (practice['acted'] > 0 or practice['earned'] == 0), 'unearned study progress')
                    detours.append(dict(stop=stop, strength=power, practice=practice, finish=finish,
                                         resumed=resumed, undead=enemies))
                entry['studyDetours'] = detours
            events, ledger = steps('encountered'), []
            rows_traced = any('change' in v for v in events)
            if rows_traced:
                check(len(events) == term['pages'] and all(
                    0 <= v['choice'] < v['choices'] and 1 <= v['day'] <= days
                    and v['after'] - v['before'] == v['change'] for v in events),
                    'event receipt did not match balances')
            for day, opening in enumerate(mornings, 1):
                balance = mornings[day]['money'] if day < days else term['balance']
                fees = sum(v['wage'] for v in wages if v['dailyPay'] == day)
                supplies = sum(v['spent'] for v in shopping if v['day'] == day)
                other = balance - opening['money'] + fees + supplies
                ids = sorted({v['encountered'] for v in events if v['day'] == day})
                return_cost = sum(d['resumed']['after'] - d['resumed']['before'] for d in detours
                                  if d['resumed']['resumeDay'] == day)
                check(other == return_cost or ids, 'unexplained daily money difference')
                if rows_traced:
                    check(other == return_cost + sum(v['change'] for v in events if v['day'] == day),
                          f'unexplained balance on day {day}')
                ledger.append(dict(day=day, start=opening['money'], end=balance, wages=fees, expenses=supplies,
                                   other=other, events=ids))
            check(sum(e['other'] for e in ledger) == int(term['additional']), 'daily balances')
            entry.update(practices=study, payrolls=wages, provisions=shopping, visits=town_stops,
                         mornings=mornings, calendarLog=evenings, encounters=events, ledger=ledger)
        if 'calendar' in entry:
            row, opening = entry['calendar'], entry['start']
            check(row['calendar'] == 'ok' and row['day'] == 2 and row['pay'] == opening['wage'] > 0 and
                  row['balance'] == opening['money'] - row['pay'] and 0 <= row['food'] < opening['food'] and
                  row['lights'] > 0 and row['houses'] == row['applied'] > 0 and
                  0 < row['daytime'] <= row['houses'] and any('daylit=false' in s for s in checks) and
                  any('sky=7 ' in s for s in checks) and
                  any(s.startswith('clock=2 ') and 'daylit=true' in s for s in checks), 'calendar mismatch')
        if 'delivery' in entry:
            row = entry['delivery']
            check(row['delivery'] == 'ok' and row['first'] > 0 and row['leg'] > 0 and row['due'] > 0 and
                  row['balance'] == row['cash'] + row['advance'] + row['due'] - row['wages'] and
                  row['rep'] > row['fame'] and row['finished'] == 1, 'delivery mismatch')
        if 'moral' in entry:
            row = entry['moral']
            check(row['played'] == row['refresh'] == row['again'] != row['moral'], 'reputation reset')
        if battle:
            row = entry['escape']
            power = entry['parties']
            if 'patrol' in entry:
                route = entry['patrol']
                targets = [int(s.split()[0].split('=')[1]) for s in checks if s.startswith('follow=')]
                check(route['patrol'] > 0 and route['seen'] >= route['chosen'] == len(targets)
                      and entry['contact']['contact'] in ('road', 'approach')
                      and all(1 <= t <= 6 for t in targets), 'invalid road encounter')
                entry['sightings'] = [int(s.split()[0].split('=')[1]) for s in checks if s.startswith('sighted=')]
                entry['followed'] = targets
                check(len(entry['sightings']) == route['seen'], 'visibility mismatch')
            check(power['parties'] > 0 and float(power['hostile']) > 0 and 24 <= power['preview'] <= 76,
                  'campaign strength not established')
            if 'withdrawal' in entry:
                study = entry['withdrawal']
                if 'exchange' in entry:
                    check(study['acted'] > 0 and study['earned'] > 0 and entry['exchange']['cost'] > 0,
                          'missing fighting retreat credit')
                check(study['withdrawal'] + study['acted'] == row['survivors'] and
                      study['held'] >= study['withdrawal'] and (study['acted'] > 0 or study['earned'] == 0),
                      'retreat experience')
            if 'undead' in entry:
                obs = entry['undead']
                check(0 <= obs['copper'] + obs['iron'] <= obs['undead'] <= row['turns'], 'undead direction probes')
            if 'hold' in entry:
                observed = entry['hold']
                if 'opportunities' in entry:
                    chances = entry['opportunities']
                    check(chances['solo'] + chances['others'] + chances['unused'] == chances['opportunities']
                          and chances['relay'] == str(bool(cfg.get('relay'))).lower()
                          and chances['others'] >= observed['handoffs'], 'unaccounted opening')
                check(observed['hold'] == row['escape'] and observed['rounds'] > 0 and
                      observed['attacks'] + observed['reloads'] == sum(s.startswith('defend=') for s in checks) and
                      observed['opening'] <= observed['attacks'] and observed['participants'] <= entry['start']['roster']
                      and observed['handoffs'] <= observed['attacks'], 'defense mismatch')
                if 'victory' in entry:
                    study = entry['victory']
                    check(study['victory'] == 0 and study['acted'] == row['survivors'] > 0 and
                          study['earned'] > 0 and 'confirm retreat' not in checks, 'victory credit')
            if 'hold' not in entry or row['escape'] == 'retreated':
                check('confirm retreat' in checks, 'no retreat confirmation')
            check(row['escape'] in (('won', 'lost', 'retreated') if 'hold' in entry else ('lost', 'retreated'))
                  and row['callbacks'] == 1 and row['stale'] == 0 and row['units'] >= 2 and row['turns'] >= 1
                  and 'road result=' + row['escape'] in checks, 'encounter return')
        elif cfg.get('visit'):
            row = entry['visit']
            if 'lesson' in entry:
                ls = entry['lesson']
                check(ls['lesson'] == 'ok' and ls['seated'] > 0 and ls['pick'] == cfg['lesson'] and
                      0 < ls['eligible'] <= row['party'] and ls['checked'] >= ls['eligible'] and
                      ls['rejected'] == 2 and ls['cd'] == 5 and ls['cost'] == 0 and ls['relation'] > 0 and
                      0 <= ls['chance'] <= 100 and ls['won'] in ('true', 'false') and ls['exp'] > 0, 'lesson')
            sold = entry.get('sale', {'sale': 0, 'units': 0})
            if cfg.get('sale'):
                check(0 < sold['sale'] < sold['neutral'] and sold['balance'] == row['balance'] + row['hireCost']
                      and 0 < sold['units'] <= row['oldFood'], 'unverified sale')
            check(row['visit'] == 'ok' and row['balance'] == row['before'] - row['foodCost'] + sold['sale'] - row['hireCost']
                  and row['foodCost'] == entry['market']['paid'] > 0 and row['hireCost'] == entry['recruit']['hired'] > 0
                  and row['party'] == entry['start']['roster'] + 1 and row['nowFood'] > row['oldFood'] - sold['units']
                  and entry['recruit']['duplicate'] == 'rejected', 'town transaction')

    else:
        summary = re.fullmatch(r'\[WX-PROBE\] PASS \w+ results=(\d+) turns=(\d+) rounds=(\d+) clean return', passed[0])
        check(summary, 'missing clean return')
        runs, turns, rounds = map(int, summary.groups())
        check(runs == cfg['runs'] == checks.count('result displayed, pending=0'), 'result count')
        check([s for s in checks if s.startswith('finished=')] == [f'finished={i+1}' for i in range(runs)], 'state cleanup')
        entry.update(runs=runs, turns=turns, rounds=rounds, speed=cfg['rate'], effects=cfg['effects'])
        if case in ('army', 'control'):
            samples = re.findall(r'\[WX-CHECK\] ' + case + r' (\d+) timing totalMS=(\d+) updates=(\d+) gapCount=(\d+) '
                                 r'tickMS=(\d+)/(\d+)/(\d+) gapMS=(\d+)/(\d+)/(\d+)', raw)
            check(len(samples) == runs, 'timing trace count')
            timing = []
            for i, sample in enumerate(samples, 1):
                index, duration, frames, count, t50, t95, tmax, g50, g95, gmax = map(int, sample)
                check(index == i and min(duration, count, frames) > 0 and gmax < 30000, 'timing needs review')
                timing.append(dict(seed=cfg['seed'] + i - 1, durationMS=duration, updates=frames, intervals=count,
                                   updateMS=dict(p50=t50, p95=t95, maximum=tmax),
                                   turnMS=dict(p50=g50, p95=g95, maximum=gmax)))
            if any(s.startswith('actor=') for s in checks):
                stops(checks, timing)
            entry.update(size=cfg['size'], seed=cfg['seed'], timing=timing)
            if 'processLog' in result and 'scenarioMarkers' in measurements[0]:
                # Take the first measurement >= 0.5 s after observing the menu
                # marker. Do not attribute a later loading spike to idle state.
                prev = -1
                for i in range(runs):
                    marker = 2 * (i + 1)
                    live = [r for r in measurements if r['scenarioMarkers'] == marker-1]
                    menu = [r for r in measurements if r['scenarioMarkers'] == marker]
                    check(live and menu and live[0]['elapsedMS'] > prev, 'missing process timeline')
                    steady = next((r for r in menu if r['elapsedMS'] - menu[0]['elapsedMS'] >= 490), None)
                    check(steady and steady['handles'] > 0, 'menu sample missing')
                    prev = steady['elapsedMS']
                    timing[i]['after'] = dict(elapsedMS=prev, handles=steady['handles'],
                                              private=steady['privateBytes'], workingSet=steady['workingSet'])
                    timing[i]['peakPrivate'] = max(r['privateBytes'] for r in live)
            spawns = [s for s in checks if s.startswith('spawn size=')]
            results = [s for s in checks if s.startswith('end=')]
            check(len(spawns) == runs == len(results), 'incomplete setup or combat result')
            for i, event in enumerate(timing):
                lineup = re.fullmatch(r'spawn size=(\d+)x(\d+) seed=(\d+) agents=(\d+) armed=(\d+) wx=(\d+) controlled=(\d+)', spawns[i])
                check(lineup, 'missing force details')
                n, other, seed, agents, armed, active, players = map(int, lineup.groups())
                check(n == other == cfg['size'] and seed == cfg['seed'] + i and players == 0
                      and agents == armed == 2 * n and (active == 0 if baseline else active > 0),
                      'invalid deployment')
                finish = re.fullmatch(r'end=(\d+) result=(-?\d+)', results[i])
                check(finish and int(finish[1]) == i + 1, 'wrong finish marker')
                event.update(agents=agents, armed=armed, wxActives=active, result=int(finish[2]))
            active_slots = sum(t['intervals'] for t in timing)
            check(turns == sum(s.startswith('turn=') for s in checks) >= active_slots,
                  'wrong turn callback count')
            entry.update(timedSlots=active_slots, extraCallbacks=turns-active_slots)
        if case == 'lifecycle':
            check(sum(s.startswith('lethal wait ') for s in checks) == 2
                  and sum(s.startswith('lethal end ') for s in checks) == 2, 'missing terminal death')
        if case == 'ranged':
            cycles = [re.fullmatch(r'cycle=(\d+) atRound=(\d+) reloadMS=(\d+) ammo=(\d+)', s)
                      for s in checks if s.startswith('cycle=')]
            summary = [re.fullmatch(r'ranged=6 damaged=(\d+) longestMS=(\d+)', s)
                       for s in checks if s.startswith('ranged=')]
            check(len(cycles) == 6 * runs and all(cycles) and len(summary) == runs and all(summary), 'missing reload')
            for i, row in enumerate(summary):
                group = cycles[i * 6:(i + 1) * 6]
                check(int(row[1]) <= 6 and 0 < max(int(v[3]) for v in group) == int(row[2]) < 30000,
                      'stalled projectile')
                for j, step in enumerate(group):
                    check(int(step[1]) == int(step[2]) == j + 1 and int(step[4]) == int(group[0][4]) - j,
                          'ranged turn or ammo mismatch')
            entry.update(shots=len(cycles), damagingHits=sum(int(r[1]) for r in summary),
                         longestReloadMS=max(int(r[2]) for r in summary))
        if case == 'facing':
            seen = [s for s in checks if s.startswith('facing=')]
            expected = []
            for phase in ('spawn', 'change', 'injured', 'return', 'restored', 'spin', 'settled'):
                friend = phase in ('change', 'injured')
                flag = str(friend).lower()
                for i, frame in enumerate(('wx_char_enemy_corpse', 'wx_enemy_iron_jiangshi')):
                    frame += '_injured' if phase in ('injured', 'return') else ''
                    flip = str(friend if i == 0 else not friend).lower()
                    expected.append(f'facing={phase} id={frame} allied={flag} flip={flip} right={flag}')
            if any(s.startswith('facing=revived ') for s in seen):
                expected += [s.replace('facing=spawn', 'facing=' + step) for step in ('revived', 'afterRise')
                             for s in expected[:2]]
                entry.update(revivals=2 * runs)
            check(seen == expected * runs, 'initial, faction or recovered direction is incorrect')
            entry.update(directions=len(seen), directionSamples=[
                dict(re.findall(r'(\w+)=(\w+)', line)) for line in seen[:len(expected)]])
        if case == 'fallen':
            bodies = [s for s in checks if s.startswith('casualty=')]
            check(len(bodies) == 4 * runs and checks.count('fallen=4 standing=1') == runs, 'incomplete casualty roster')
            for i, s in enumerate(bodies):
                check(' garment=' + str(1 + i % 6) + ' face=' + str(49 + i % 9) + ' ' in s, 'wrong fallen pose')
            entry.update(casualties=len(bodies))
        if case == 'paired':
            tests = [s for s in checks if s.startswith('blood=')]
            check(1 <= runs <= 8 and len(tests) == runs, 'missing paired death')
            for i, row in enumerate(tests):
                part = 'body' if i < 4 else 'tail'
                action = 'wait' if not i % 2 else 'end'
                more = 'true' if i % 4 < 2 else 'false'
                check(row.startswith(f'blood={part} action={action} more={more} both=true ticks=1 queue='),
                      'wrong actor or timing')
            survivors = [s for s in checks if s.startswith('survivor=')]
            check(len(survivors) == sum(i % 4 < 2 for i in range(runs)) and
                  all(s.endswith(' activated=1 stale=0 ended=1') for s in survivors), 'incorrect next actor')
            entry.update(bleed=tests, nextActors=len(survivors))
        if case == 'credit':
            check(checks.count('credit summary variants=6 leader=1 errors=0') == runs, 'quest credit')
        if case == 'apprentice':
            if manifest.get('hover'):
                for test in ['ordinary', 'piercing', 'tool0', 'tool1']:
                    token = f'preview={test} repeats=30 rng=stable cost=stable charges=stable mark=stable'
                    check(checks.count(token) == runs, 'tooltip side effects')
                entry['repeatedPreviews'] = runs * 4 * 30
            # A legitimate miss may take an extra action. Verify the practice,
            # on-hit passive and the one opening receipt independently.
            starts = re.findall(r'first form attempts=(\d+) practice=(\d+) bonus=(\d+)', raw)
            check(len(starts) == runs and all(1 <= int(a) <= 4 and a == b and int(c) == min(18, 8 + 4 * int(a))
                  for a, b, c in starts) and sum(s.startswith('cap checks hand=4 tool=2 ap=11/13')
                  for s in checks) == runs, 'first battle')
            check(checks.count('team=2 roles=2 witnesses=3 repeated=ok') == runs, 'handoff history')
            ledger = re.findall(r'qi cost=(\d+) opening=(\d+) claims=(\d+) passive=(\d+) trait=(\d+) reaction=(\d+) cause=(\w+) fatigue=(\d+)', raw)
            entry['attempts'] = [int(a) for a, _, _ in starts]
            entry['qi'] = [dict(cost=int(cost), opening=int(opening), claims=int(claims), passive=int(passive),
                                trait=int(trait), reaction=int(reaction), cause=cause, fatigue=int(fatigue))
                           for cost, opening, claims, passive, trait, reaction, cause, fatigue in ledger]
            check(len(ledger) == runs and all(row['claims'] == 1 and row['opening'] == 8 and
                  {'none': 0, 'evil_siphon_qi': 5, 'harmony_calm_qi': 3}.get(row['cause']) == row['reaction'] and
                  row['fatigue'] == row['cost'] - 8 - row['passive'] - row['trait'] - row['reaction']
                  for row in entry['qi']), 'opening refund')
            if runs >= 2:
                check(entry['qi'][1]['reaction'] == 5 and
                      sum(s.endswith('reactions=2 restored=10') for s in checks) == 1, 'missing two-reaction limit')
            if runs >= 3:
                check(entry['qi'][2]['passive'] == 1, 'missing xingqi passive')
    return entry


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('candidate', help='Pure --release stage')
    ap.add_argument('stages', nargs='+', help='Release stages to cross-check')
    args = ap.parse_args()
    out = folder(args.candidate)
    ref = meta(out / 'wx_verified.json')
    pack = out / 'mod_wuxia.zip'
    check(not ref['debug'] and not ref['selftest'] and 'trial' not in ref
          and ref['archive'] == digest(pack), 'not a plain release archive')
    check(verify(pack, True) == (ref['verified_files'], ref['version']), 'checkout has changed')
    check(len(args.stages) == len(set(args.stages)), 'duplicate stages')
    client = meta(folder('wx_runner') / 'wx_local.json')
    entries = []
    for name in args.stages:
        try:
            entries.append(inspect(name, ref, client))
        except Exception as error:
            raise ValueError(f'{name} failed: {error}') from error
    comparisons = [e for e in entries if e['trial'] == 'control']
    entries = [e for e in entries if e['trial'] != 'control']
    check(entries, 'missing candidate checks')
    for e in entries:
        if 'readback' in e:
            check(any(src['name'] == e['readback'] and src['trial'] == 'items' and 'readback' not in src
                      for src in entries), 'missing source for replay')
    totals = dict(stages=dict(collections.Counter(e['trial'] for e in entries)),
                  battles=sum(e.get('runs', 0) for e in entries), turns=sum(e.get('turns', 0) for e in entries),
                  rounds=sum(e.get('rounds', 0) for e in entries), unexpectedWarnings=0,
                  freshStarts=len({(e['origin'], e['seed']) for e in entries if 'origin' in e}),
                  calendars=sum('calendar' in e for e in entries),
                  terms=sum('term' in e for e in entries),
                  practices=sum(len(e.get('practices', [])) + int('lesson' in e) for e in entries),
                  deliveries=sum('delivery' in e for e in entries),
                  townTrips=sum('visit' in e for e in entries),
                  roadBattles=sum(int('escape' in e) + len(e.get('studyDetours', [])) for e in entries))
    evidence = dict(sha256=ref['archive'], version=ref['version'], verifiedFiles=ref['verified_files'],
                    audiblePlaybackTested=False, audioModes=dict(collections.Counter(e['audio'] for e in entries)),
                    summary=totals, checks=entries, controls=comparisons)
    (out / 'wx_evidence.json').write_text(json.dumps(evidence, indent=2) + '\n', encoding='utf-8')
    print(ref['archive'], totals)


if __name__ == '__main__':
    main()
