"""Build local Aurora packages from the saved Lua sources and validate their contents."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
from itertools import combinations
from concurrent.futures import ThreadPoolExecutor
from tempfile import TemporaryDirectory
import json, re, subprocess, sys
import mkpak

ROOT = Path(__file__).resolve().parents[1]
MOUNT = '../../../SilverPalace/Content/ScriptBytecode/PC/'
MODS = {
  'SwapReady': ('swap_ready', 'Swap Ready', 'Greys out the portraits of the other characters while you cannot swap to them. Ctrl+Home: on / off.'),
  'UltReady': ('ult_ready', 'Ult Ready', 'Shows the ultimate charge and cooldown above each portrait, and a diamond when the ultimate is ready. Ctrl+End: on / off.'),
  'ChargeReady': ('charge_ready', 'Charge Ready', 'Extra indicator for E: the charge bar of each character around its portrait, with bullets and other extras, and the time left until the hold ability is ready. Ctrl+Insert: on / off. Ctrl+Delete: character menu.'),
}

def run(args, **kw):
    return subprocess.run(args, cwd=ROOT, check=True, **kw)

def unpack(pak,directory):
    run([sys.executable,'tools/unpak.py',pak,directory], stdout=subprocess.DEVNULL)
    return directory/'SilverPalace/Content/ScriptBytecode/PC'

def build(name, scratch):
    folder, title, description = MODS[name]
    sources = ROOT/'src'/name
    base = ROOT/'dist'/folder
    inner = base/title
    inner.mkdir(parents=True,exist_ok=True)
    version = re.search(r'VERSION = "([0-9.]+)"', (sources/f'{name}_Main.lua').read_text()).group(1)
    # Only the local extension is .lua. Aurora expects the text scripts named .luac in the pak.
    entries = {f.stem+'.luac':f.read_bytes() for f in sources.glob('*.lua')}
    inputs = list((ROOT/'inputs').glob(f'{name}_Orig*.luac'))
    assert len(inputs)==1, f'inputs/{name}_Orig*.luac is missing, see inputs/README.md'
    entries[inputs[0].name]=inputs[0].read_bytes()
    if name in ('ChargeReady', 'UltReady'):
        entries[f'{name}_Portrait.luac']=(ROOT/'src/Shared/Portrait.lua').read_bytes()
    assert all(n.endswith('.luac') for n in entries)
    assert all(b'ImportFileAsTexture2D' not in data and b'.png' not in data.lower()
               for n,data in entries.items() if n != inputs[0].name)
    pak=inner/f'{name}_99_P.pak'
    pak.write_bytes(mkpak.build(sorted(entries.items()),MOUNT))
    icon=base/'icon.png'
    # Aurora's existing listing icon stays outside of the game package.
    icon_data=(ROOT/'assets'/f'{folder}.png').read_bytes()
    if not icon.exists() or icon.read_bytes()!=icon_data:
        icon.write_bytes(icon_data)
    manifest=inner/'mod.json'
    manifest.write_bytes((json.dumps(dict(Name=title,Version=version,Author='discord:cresi',Description=description),indent=4)+'\n').encode())
    extracted = unpack(pak, scratch/name)
    assert {p.name:p.read_bytes() for p in extracted.iterdir()}==entries
    archive=ROOT/'dist'/f'{name}-{version}.zip'
    with ZipFile(archive,'w',compression=ZIP_DEFLATED) as z:
        for p in (icon,manifest,pak):
            z.write(p,p.relative_to(base))
    # Aurora imports a ZIP into a new folder with the name of the ZIP. It looks for icon.png
    # right there and for mod.json there or one folder below, so no extra folder around them.
    with ZipFile(archive) as z:
        assert sorted(z.namelist()) == sorted(['icon.png',f'{title}/mod.json',f'{title}/{pak.name}'])
        assert z.testzip() is None and z.read(f'{title}/{pak.name}') == pak.read_bytes()
    print(name,version,len(entries),'verified files',flush=True)
    return extracted

def test(paths):
    # Every combination is an independent process on read-only files.
    combos=[c for size in range(1,len(paths)+1) for c in combinations(paths,size)]
    def one(combo):
        return subprocess.run([sys.executable,'tests/test_mods.py',*(paths[k] for k in combo)],cwd=ROOT,
                              capture_output=True,text=True)
    with ThreadPoolExecutor(max_workers=4) as pool:
        for combo,result in zip(combos,pool.map(one,combos)):
            if result.returncode:
                print(result.stdout, result.stderr)
                raise SystemExit(result.returncode)
            print(' + '.join(combo),sum(line.startswith('ok ') for line in result.stdout.splitlines()),'checks passed')

if __name__=='__main__':
    with TemporaryDirectory(dir=ROOT) as scratch:
        scratch=Path(scratch)
        if '--verify' in sys.argv:
            installed=Path(sys.argv[sys.argv.index('--verify')+1]).resolve()
            paths={}
            for name,(folder,title,_) in MODS.items():
                live=installed/folder
                expected=ROOT/'dist'/folder
                for f in expected.rglob('*'):
                    if f.is_file():
                        assert (live/f.relative_to(expected)).read_bytes()==f.read_bytes(), f
                paths[name]=unpack(live/title/f'{name}_99_P.pak',scratch/name)
        else:
            paths={k:build(k,scratch) for k in MODS}
        names=[p.name for path in paths.values() for p in path.iterdir()]
        assert all(n.endswith('.luac') for n in names), 'Unexpected asset in game package'
        assert len(set(names))==len(names), 'Pak entries collide'
        test(paths)
