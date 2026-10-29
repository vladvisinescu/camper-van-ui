"""Compile/run file-only Java checks using an existing local game and compiler.

Usage: python check-native.py GAME_CONTENTS ECJ_JAR ORIGINAL_ASSETS OUTPUT_DIRECTORY
No downloads, game launch, installation or generated classes in the payload.
"""
from pathlib import Path
import hashlib
import json
import subprocess
import sys

root = Path(__file__).resolve().parents[2]
game, compiler, source, out = [Path(p).resolve() for p in sys.argv[1:]]
assert hashlib.sha256(compiler.read_bytes()).hexdigest() == '14c46ddc2e511c46c998da728f6a80f13a689c920f3832402f7ad150f6a6188d'
out.mkdir(parents=True, exist_ok=False)
java = game / 'PlugIns/jre-aarch64/Contents/Home/bin/java'
jar = game / 'Java/projectzomboid.jar'
classes = out / 'classes'
classes.mkdir()
subprocess.run([str(java), '-jar', str(compiler), '-25', '-warn:none', '-cp', str(jar),
    '-d', str(classes), *map(str, Path(__file__).parent.glob('Check*.java'))], check=True)
base = [str(java), '-Duser.home=' + str(out / 'java-home'), '-cp', str(classes) + ':' + str(jar)]
payload = root / 'previews/VWT2/common/media/scripts/vehicles/CVUIVWT2.txt'
templates = game / 'Java/media/scripts/generated/vehicles'
def scripts(path):
    return subprocess.run(base + ['CheckNativeScripts', str(templates), str(path)], capture_output=True, text=True)
loaded = scripts(payload)
(out / 'script-loader.log').write_text(loaded.stdout + loaded.stderr)
assert loaded.returncode == 0, loaded.stderr
for name, before, after in [('seat-count', 'seats = 3,', 'seats = 2,'),
                            ('inherited-skin', 'skin { texture = Vehicles/CVUIT2, }',
                             'skin { texture = Vehicles/CVUIT2, } skin { texture = Vehicles/vehicle_vanshell, }'),
                            ('awning-take', 'anim = Native awning export,', 'anim = CVUIT2_Awning_Closing,'),
                            ('glass-parent', 'parent = DoorMiddleRight,', 'parent = DoorFrontLeft,')]:
    bad = out / (name + '.txt')
    text = payload.read_text()
    assert before in text
    bad.write_text(text.replace(before, after))
    rejected = scripts(bad)
    assert rejected.returncode != 0 and 'AssertionError' in rejected.stderr, name

corners = (source / 'native-corners.tsv').read_text()
corners = corners.replace('T2_Awning_Closing.fbx', 'CVUIT2_Awning_Closing.fbx')
reference = out / 'corners.tsv'
reference.write_text(corners)
models = sorted((root / 'previews/VWT2/common/media/models_X/vehicles/CVUIT2').glob('*.fbx'))
assert len(models) == 20
result = subprocess.run(base + ['CheckT2Assets', str(game / 'Java/libjassimp.dylib'),
    '--expected', str(reference), *map(str, models)], capture_output=True, text=True)
(out / 'native-import.log').write_text(result.stdout + result.stderr)
assert result.returncode == 0, result.stdout + result.stderr
rows = [json.loads(line) for line in result.stdout.splitlines() if line.startswith('{')]
assert len(rows) == 20
assert max(r['bones'] for r in rows) <= 60
# The original awning imports but must fail the stricter stock-shader bone guard.
over_budget = subprocess.run(base + ['CheckT2Assets', str(game / 'Java/libjassimp.dylib'),
    '--expected', str(source / 'native-corners.tsv'), str(source / 'models/T2_Awning_Closing.fbx')], capture_output=True, text=True)
assert over_budget.returncode != 0 and 'Bone matrix limit' in over_budget.stderr
report = dict(scope='File-only installed B42 importer and VehicleScript.Load; not a running game',
    game_jar_sha256=hashlib.sha256(jar.read_bytes()).hexdigest(),
    script_loader=json.loads(loaded.stdout.strip().splitlines()[-1]), models=rows,
    maximum_bones=max(r['bones'] for r in rows), maximum_vertices=max(r['vertices'] for r in rows),
    negative_controls=['wrong seat count', 'inherited vanilla skin', 'incorrect awning take', 'detached sliding glass', '62-bone original awning'],
    game_testing=False)
(out / 'native-validation.json').write_text(json.dumps(report, indent=2) + '\n')
print('T2_NATIVE_PASS: 20 FBXs, actual vehicle loader, 55-bone awning, 5 corruption controls')
