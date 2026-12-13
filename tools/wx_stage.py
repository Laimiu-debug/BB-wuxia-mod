"""Create an isolated, byte-verified test build. Never installs or launches anything."""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import shutil
from pathlib import Path
import zipfile

import build_mod as build


def digest(path: Path) -> str:
    with path.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest()


def verify(package: Path, release: bool) -> tuple[int, str]:
    """Independently verify all file names, transformations and binary payloads."""
    files = {p.relative_to(build.MOD_DIR).as_posix(): p for p in build.MOD_DIR.rglob('*') if p.is_file()}
    preload = 'scripts/!mods_preload/mod_wuxia.nut'
    version = re.search(r'\bVersion\s*=\s*"([^"]+)"', files[preload].read_text('utf-8'))[1]
    with zipfile.ZipFile(package) as z:
        names = z.namelist()
        if len(set(n.lower() for n in names)) != len(names) or len(files) != len(names):
            raise ValueError('Archive has duplicate, missing or extra entries')
        for rel, src in files.items():
            name = 'scripts/' + rel if rel.startswith('mod_wuxia/') else rel
            data = src.read_bytes()
            if rel in (preload, 'mod_wuxia/load.nut'):
                data = data.replace(b'\r\n', b'\n').replace(b'::include("mod_wuxia/', b'::include("scripts/mod_wuxia/')
            if rel == preload:
                for key in (b'Debug', b'RunSelfTest'):
                    data = re.sub(rb'\b' + key + rb'\s*=\s*(?:true|false)\b',
                                  key + (b' = false' if release else b' = true'), data, count=1)
            if z.read(name) != data:
                raise ValueError(f'Source mismatch in {name}')
    return len(files), version


def copy_client(game: Path, dst: Path) -> dict[str, str]:
    """Copy only game binaries, data and the two local test dependencies, never saves."""
    dirs = ('win32', 'cursors', 'data/gfx/fonts')
    files = [game / 'data' / name for name in ('mod_fox_008.zip', 'mod_bbmod_zhcn.zip')]
    files += sorted((game / 'data').glob('data_*.dat'))
    for root in dirs:
        files += sorted(p for p in (game / root).rglob('*') if p.is_file()
                        and p.suffix.lower() in ('.exe', '.dll', '.cur', '.ani', '.png', '.fnt', '.ttf', '.otf', '.xml'))
    if game / 'win32/BattleBrothers.exe' not in files or game / 'data/data_001.dat' not in files:
        raise ValueError('Game executable and data are required')
    copied = {}
    for src in files:
        rel = src.relative_to(game)
        target = dst / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        if not src.resolve().is_relative_to(game) or target.exists():
            raise ValueError(f'Invalid path {rel}')
        shutil.copyfile(src, target)
        copied[rel.as_posix()] = digest(target)
        if copied[rel.as_posix()] != digest(src):
            raise ValueError(f'Copy mismatch {rel}')
    return copied


def replay_items(folder: Path, archive: str) -> str:
    """Read only typed test data from a previously verified sibling QA stage."""
    if folder.resolve() != folder or not re.fullmatch(r'[a-zA-Z0-9_-]{1,64}', folder.name):
        raise ValueError('Invalid input stage')
    prior = json.loads((folder / 'wx_verified.json').read_text('utf-8'))
    if prior['archive'] != archive or prior['trial'] != 'items':
        raise ValueError('Replay requires an identical main archive and an item fixture')
    src, = folder.glob('wx_menu_*/log.html')
    result = src.with_name('wx_result.json')
    if src.resolve() != src or result.resolve() != result:
        raise ValueError('Unexpected archive path')
    summary = json.loads(result.read_text('utf-8-sig'))
    if (summary['stage'] != folder.name or summary['archive'] != archive or not summary['profileRestored']
            or summary['log'] != digest(src) or summary['probe'] != prior['probe'] or 'readback' in prior):
        raise ValueError('Only an original verified trace can supply an item replay')
    text = src.read_text('utf-8', errors='replace')
    if '[WX-PROBE] PASS items' not in text or '[WX-PROBE] FAIL' in text:
        raise ValueError('Cannot replay a failed fixture')
    records = []
    for item, data, expected in re.findall(r'\[WX-STREAM\] ([a-z0-9_/]+)\|([a-z0-9=.,-]+)\|([0-9a-f:.-]+)<', text):
        if not re.fullmatch(r'(?:[a-z_]+/){1,2}wx_[a-z0-9_]+', item):
            raise ValueError('Invalid fixture item')
        stream = []
        for token in data.rstrip(',').split(','):
            k, value = token.split('=')
            if k == 'str':
                v = bytes.fromhex(value).decode('utf-8')
            elif k in ('u8', 'i8', 'u16', 'i16', 'i32', 'u32', 'f32'):
                v = float(value) if k == 'f32' else int(value)
            else:
                raise ValueError(k)
            stream.append([k, v])
        records.append([item, stream, expected])
    if len(records) != 36 or len({item for item, _, _ in records}) != 18:
        raise ValueError(f'Incomplete typed stream {len(records)}')
    return json.dumps(records, ensure_ascii=False, allow_nan=False, separators=(',', ':'))


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('name', help='New subdirectory name in dist/wx_qa')
    ap.add_argument('--release', action='store_true', help='Turn debug and self-test off in this archive only')
    ap.add_argument('--client', type=Path, help='Optionally stage a local client copy. Never redistribute this folder.')
    ap.add_argument('--runner', action='store_true', help='Reuse only the private QA client between scenario checks')
    ap.add_argument('--trial', choices=['jiuwei','xingtian','baize','zhuyin','xiangliuwang','gonggong','army','items','lifecycle','paired','fallen','facing','ranged','control','apprentice','credit','world'],
                    help='Add a separate native scenario probe, only to a private client')
    ap.add_argument('--journey', action='store_true', help='Verify the optional music in a separate --client copy')
    ap.add_argument('--receipts', action='store_true', help='Near-full supplies and camp event receipts in a disposable world')
    ap.add_argument('--term', type=int, choices=[6, 15, 30],
                    help='Run a fresh Shaoshi campaign through several visits and payrolls')
    ap.add_argument('--calendar', action='store_true', help='Observe a stationary party overnight through the next payroll')
    ap.add_argument('--delivery', action='store_true', help='Exercise an actual generated courier contract in a disposable map')
    ap.add_argument('--relay', action='store_true', help='In a real defense, try leaving an opening for an adjacent companion')
    ap.add_argument('--hold', action='store_true', help='Let a starting party defend its position against a generated encounter')
    ap.add_argument('--exchange', action='store_true', help='Take one available attack before requesting withdrawal')
    ap.add_argument('--patrol', action='store_true', help='Follow known roads and approach a visible party of at most six')
    ap.add_argument('--expedition', action='store_true', help='Follow a reachable hostile site to a normal encounter and test withdrawal')
    ap.add_argument('--escape', action='store_true', help='Test normal retreat during an actual town or camp interception')
    ap.add_argument('--lesson', choices=['weak', 'strong'], help='After shopping, actually choose one sparring student in a known tavern')
    ap.add_argument('--sale', action='store_true', help='Sell the frontier party original rations after buying food')
    ap.add_argument('--visit', action='store_true', help='Walk to a known town in the new disposable world')
    ap.add_argument('--candidate', help='Verify and test an existing plain release without duplicating the main ZIP')
    ap.add_argument('--replay', help='Unique sibling QA item stage from the same archive')
    ap.add_argument('--hover', action='store_true', help='Repeat four live tooltip paths 30 times before committing')
    ap.add_argument('--portraits', action='store_true', help='Trace native tactical image requests in the isolated log')
    ap.add_argument('--origin', choices=['jianghu_start','blood_remnant','shaolin_monks',
                                            'wudu_healer','frontier_veterans','lone_sword'])
    ap.add_argument('--seed', type=int, default=42136)
    ap.add_argument('--size', type=int, choices=[5, 12, 20], default=20)
    ap.add_argument('--runs', type=int, choices=range(1,11), default=1)
    ap.add_argument('--speed', type=float, choices=[1., 2.5, 4.], default=2.5)
    ap.add_argument('--no-effects', action='store_true')
    args = ap.parse_args()
    baseline_clock = args.trial == 'control' and args.calendar
    if baseline_clock and (not args.runner or args.origin or args.visit or args.delivery or args.portraits or args.runs != 1):
        ap.error('The unmodified campaign needs --runner --trial control --calendar, without a wuxia origin')
    if args.receipts and (args.trial != 'world' or args.origin != 'jianghu_start' or args.visit or args.sale
                          or args.term or args.escape or args.calendar or args.journey or args.expedition or args.delivery):
        ap.error('--receipts needs a separate --trial world --origin jianghu_start')
    if args.term and (args.trial != 'world' or args.origin != 'shaolin_monks' or args.sale or args.visit
                      or args.calendar or args.journey or args.expedition or args.delivery):
        ap.error('--term requires a standalone world run with --origin shaolin_monks')
    if args.calendar and not baseline_clock and (args.origin != 'jianghu_start' or args.trial != 'world' or args.visit or args.delivery or args.journey):
        ap.error('--calendar requires a separate --trial world --origin jianghu_start')
    if args.delivery and (args.origin != 'jianghu_start' or args.trial != 'world' or args.visit or args.journey):
        ap.error('--delivery requires --trial world --origin jianghu_start, separate from visit and journey')
    if args.lesson and (not args.visit or args.trial != 'world' or args.journey or args.sale):
        ap.error('--lesson requires a separate world --visit')
    if args.sale and (not args.visit or args.origin != 'frontier_veterans' or args.escape):
        ap.error('--sale needs --visit --origin frontier_veterans without --escape')
    if args.hover and args.trial != 'apprentice':
        ap.error('--hover needs --trial apprentice')
    if args.trial == 'paired' and args.runs > 8:
        ap.error('--trial paired supports the first 1 through 8 cases')
    if args.relay and not args.hold:
        ap.error('--relay requires --hold')
    if args.hold:
        if baseline_clock or not (args.expedition or args.calendar) or args.exchange:
            ap.error('--hold needs --expedition or --calendar and cannot be combined with --exchange')
        args.escape = True
    if args.patrol and not (args.expedition and args.hold):
        ap.error('--patrol needs --expedition --hold')
    if args.exchange and not args.expedition:
        ap.error('--exchange needs --expedition')
    if args.expedition:
        if args.trial != 'world' or args.visit or args.calendar or args.delivery or args.journey or args.origin != 'jianghu_start':
            ap.error('--expedition needs a separate --trial world --origin jianghu_start')
        args.escape = True
    if args.escape and (baseline_clock or not (args.visit or args.calendar or args.expedition or args.term)):
        ap.error('--escape needs --visit, --calendar, --expedition or --term')
    if args.journey and (not args.client or args.trial != 'world'):
        ap.error('The music check uses a separate world client')
    if args.trial == 'world':
        if not (args.runner or args.client) or not args.origin or args.runs != 1 or not args.release:
            ap.error('Use --release --origin NAME for a single fresh world')
    elif args.origin or args.visit:
        ap.error('--origin and --visit require --trial world')
    if args.replay and (args.trial != 'items' or not re.fullmatch(r'[a-zA-Z0-9_-]{1,64}', args.replay)):
        ap.error('Use --replay only with --trial items and a stage name')
    if not 1 <= args.seed <= 2147483636:
        ap.error('The seed must fit a positive signed integer')
    if args.candidate is not None and (not args.runner or not args.release or args.trial == 'control'
                                      or not re.fullmatch(r'[a-zA-Z0-9_-]{1,64}', args.candidate)):
        ap.error('--candidate needs a plain release name, --runner, --trial and --release')
    if args.runner and (args.client or not args.trial):
        ap.error('The reusable runner is for standalone tests only')
    if args.trial and not (args.client or args.runner):
        ap.error('A scenario check needs its own staged client')
    if not re.fullmatch(r'[a-zA-Z0-9_-]{1,64}', args.name):
        ap.error('Use a unique alphanumeric name with underscores or hyphens')
    dst = build.ROOT / 'dist' / 'wx_qa' / args.name
    if dst.resolve() != dst or dst.exists():
        ap.error('Use a new name in the local dist/wx_qa folder')
    nuts, js, errors = build.validate_all()
    if errors:
        raise ValueError('\n'.join(errors))
    data = dst / 'client/data' if args.client else dst
    data.mkdir(parents=True, exist_ok=False)
    build.DIST_DIR = data
    build.OUT_ZIP = data / 'mod_wuxia.zip'
    if args.candidate:
        # Reuse an immutable base. The launcher copies it into the private
        # client and checks the actual bytes before starting.
        base = dst.parent / args.candidate
        pack = base / 'mod_wuxia.zip'
        manifest = base / 'wx_verified.json'
        if manifest.resolve() != manifest or pack.resolve() != pack:
            raise ValueError('Unexpected link in release stage')
        reference = json.loads(manifest.read_text('utf-8-sig'))
        if 'trial' in reference or reference['debug'] or reference['selftest'] or digest(pack) != reference['archive']:
            raise ValueError('Missing or modified base release')
        count, version = verify(pack, True)
        if (count, version) != (reference['verified_files'], reference['version']):
            raise ValueError('Different source or version')
        report = dict(version=version, archive=reference['archive'], verified_files=count, scripts=nuts, js=js,
                      debug=False, selftest=False, launched=False, candidate=args.candidate)
    elif args.trial == 'control':
        if not args.runner:
            ap.error('The comparison fixture needs --runner')
        # Keep the same filename on the isolated runner but load no wuxia code.
        with zipfile.ZipFile(build.OUT_ZIP, 'w') as empty:
            empty.writestr('wx_qa_control.txt', 'No wuxia scripts or assets in this control test.')
        report = dict(version='control', archive=digest(build.OUT_ZIP), verified_files=1, scripts=0, js=0,
                      debug=False, selftest=False, launched=False)
    else:
        build.build_zip(release=args.release)
        count, version = verify(build.OUT_ZIP, args.release)
        report = dict(version=version, archive=digest(build.OUT_ZIP), verified_files=count, scripts=nuts, js=js,
                      debug=not args.release, selftest=not args.release, launched=False)
    print(json.dumps(report, ensure_ascii=False), flush=True)
    if args.client:
        report['local_client'] = copy_client(args.client.resolve(strict=True), dst / 'client')
        print('Local copy verified:', len(report['local_client']), 'files')
    if args.journey:
        music = dst.parent / 'wx_music' / 'mod_wx_journey_music.zip'
        if music.resolve() != music or not music.is_file():
            raise ValueError('Build the optional music with wx_music_pack.py first')
        staged = data / music.name
        shutil.copyfile(music, staged)
        report['journey'] = digest(staged)
        if report['journey'] != digest(music):
            raise ValueError('Music archive mismatch')
    if args.trial:
        path = data / 'mod_wx_trial_probe.zip'
        foundation = args.trial in ("army", "items", "lifecycle", "paired", "fallen", "facing", "ranged", "control", "apprentice", "credit")
        source = 'wx_foundation_probe.nut' if foundation else 'wx_trial_probe.nut'
        if baseline_clock:
            foundation = False
        if args.trial == 'world' or baseline_clock:
            source = 'wx_qa_world.nut'
        text = Path(__file__).with_name(source).read_text('utf-8').replace('WX_PROBE', args.trial)
        if baseline_clock:
            args.origin = 'early_access'
            text = text.replace('wxWorldProbe.require(["mod_wuxia"]);', '').replace('wxWorldProbe.queue(">mod_wuxia",', 'wxWorldProbe.queue(')
            text = text.replace('[WX-PROBE] PASS world', '[WX-PROBE] PASS control')
        if args.trial == 'world' or baseline_clock:
            text = text.replace('WX_ORIGIN', args.origin).replace('WX_SEED', str(args.seed))
            report['case'] = dict(origin=args.origin, seed=args.seed, runs=1, visit=args.visit)
            # -nosound also crashes the comparison client as it reaches EarlyMorning.
            # Keep the engine active, with just the game master channel silent.
            text = text.replace('// WX_MENU_AUDIO', Path(__file__).with_name('wx_qa_mute.nut').read_text('utf-8'))
            report['case']['gameMute'] = True
            if args.journey and not args.visit:
                report['case']['soundcheck'] = True
                text = text.replace('// WX_TOWN_VISIT', Path(__file__).with_name('wx_qa_music.nut').read_text('utf-8'))
            if args.receipts:
                report['case']['receipts'] = True
                text = text.replace('// WX_TOWN_VISIT', Path(__file__).with_name('wx_qa_receipts.nut').read_text('utf-8'))
            if args.term:
                report['case']['term'] = args.term
                text = text.replace('// WX_TOWN_VISIT', 'plan.days <- ' + str(args.term) + ';\n' +
                                    Path(__file__).with_name('wx_qa_term.nut').read_text('utf-8'))
            if args.calendar:
                report['case']['calendar'] = True
                text = text.replace('// WX_TOWN_VISIT', Path(__file__).with_name('wx_qa_calendar.nut').read_text('utf-8'))
            if args.delivery:
                report['case']['delivery'] = True
                text = text.replace('// WX_TOWN_VISIT', Path(__file__).with_name('wx_qa_delivery.nut').read_text('utf-8'))
            if args.escape:
                report['case']['escape'] = True
                text = text.replace('// WX_ROAD_COMBAT', Path(__file__).with_name('wx_qa_escape.nut').read_text('utf-8'))
            if args.relay:
                report['case']['relay'] = True
                text = text.replace('// WX_ACT_BEFORE_ESCAPE', 'road.relay <- true;\n// WX_ACT_BEFORE_ESCAPE')
            if args.hold:
                report['case']['hold'] = True
                text = text.replace('// WX_ACT_BEFORE_ESCAPE', Path(__file__).with_name('wx_qa_hold.nut').read_text('utf-8'))
            if args.exchange:
                report['case']['exchange'] = True
                text = text.replace('// WX_ACT_BEFORE_ESCAPE', Path(__file__).with_name('wx_qa_exchange.nut').read_text('utf-8'))
            if args.expedition:
                report['case']['expedition'] = True
                route = 'wx_qa_expedition.nut'
                if args.patrol:
                    report['case']['patrol'] = True
                    route = 'wx_qa_patrol.nut'
                text = text.replace('// WX_TOWN_VISIT', Path(__file__).with_name(route).read_text('utf-8'))
            if args.visit:
                visit = Path(__file__).with_name('wx_qa_visit.nut').read_text('utf-8')
                if args.lesson:
                    report['case']['lesson'] = args.lesson
                    visit = visit.replace('// WX_LESSON', 'plan.lesson <- "' + args.lesson + '";\n' +
                                          Path(__file__).with_name('wx_qa_lesson.nut').read_text('utf-8'))
                if args.sale:
                    report['case']['sale'] = True
                    visit = 'plan.sellFood <- true;\n' + visit
                text = text.replace('// WX_TOWN_VISIT', visit)
        if args.hover:
            report['hover'] = True
            text = text.replace('// WX_PORTRAITS', 'run.Hover <- true;\n\t// WX_PORTRAITS')
        if args.portraits:
            if (not foundation or args.trial == 'items') and not args.expedition:
                ap.error('--portraits needs a tactical fixture or an expedition')
            trace = Path(__file__).with_name('wx_qa_portraits.nut').read_text('utf-8')
            if args.expedition:
                trace = trace.replace('mod.hook(', 'wxWorldProbe.hook(')
            text = text.replace('// WX_PORTRAITS', trace)
            report['portraits'] = True
        if args.trial == 'control':
            text = text.replace('mod.require(["mod_wuxia"]);', '').replace('mod.queue(">mod_wuxia",', 'mod.queue(')
        if foundation:
            facts = dict(seed=args.seed, size=args.size, runs=args.runs, rate=args.speed, effects=not args.no_effects)
            report['case'] = facts
            for key, value in facts.items():
                text = text.replace("WX_" + key.upper(), json.dumps(value))
        with zipfile.ZipFile(path, 'w', compression=zipfile.ZIP_DEFLATED) as probe:
            probe.writestr('scripts/!mods_preload/wx_trial_probe.nut', text)
            if args.trial == "items":
                fixture = Path(__file__).with_name('wx_qa_items.nut').read_text('utf-8')
                if args.replay:
                    blob = replay_items(dst.parent / args.replay, report['archive'])
                    fixture = fixture.replace('local replay=[]; // WX_REPLAY', 'local replay=' + blob + ';')
                    report['readback'] = args.replay
                probe.writestr('scripts/wx_qa_items.nut', fixture)
                for script in ('wx_qa_brew.nut', 'wx_qa_party.nut'):
                    probe.write(Path(__file__).with_name(script), 'scripts/' + script)
            elif foundation:
                probe.write(Path(__file__).with_name('wx_qa_army.nut'), 'scripts/scenarios/tactical/wx_qa_army.nut')
                if args.trial in ('apprentice', 'credit', 'paired', 'fallen', 'facing', 'ranged'):
                    setup = 'wx_qa_' + args.trial + '.nut'
                    probe.write(Path(__file__).with_name(setup), 'scripts/' + setup)
        report.update(trial=args.trial, probe=digest(path))
    if args.runner:
        runner = dst.parent / 'wx_runner'
        seed = dst.parent / 'wx_baseline_0822'
        if runner != runner.resolve() or seed != seed.resolve():
            raise ValueError('Expected private QA directories')
        manifest = runner / 'wx_local.json'
        if not runner.exists():
            runner.mkdir()
            copies = copy_client(seed / 'client', runner / 'client')
            manifest.write_text(json.dumps(copies, indent=2), encoding='utf8')
        copies = json.loads(manifest.read_text('utf8'))
        for rel, expected in copies.items():
            p = runner / 'client' / rel
            if not p.resolve().is_relative_to(runner) or digest(p) != expected:
                raise ValueError(f'Local client changed {rel}')
        report.update(runner=True, local_client=copies)
    (dst / 'wx_verified.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
    print('Staged', dst if args.candidate else build.OUT_ZIP)


if __name__ == '__main__':
    main()
