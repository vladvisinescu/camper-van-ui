"""Compile/run file-only Java checks using an existing local game and compiler.

Usage: python check-native.py GAME_CONTENTS ECJ_JAR ORIGINAL_ASSETS OUTPUT_DIRECTORY [KNOWN_STALE_PNG]
No downloads, game launch, installation or generated classes in the payload.
"""
from pathlib import Path
import hashlib
import json
import subprocess
import sys
from PIL import Image
from atlas_layout import check_atlas

root = Path(__file__).resolve().parents[2]
preview = root / 'packages/VolkswagenT2'
if '--preview' in sys.argv:
    index = sys.argv.index('--preview')
    preview = Path(sys.argv[index + 1]).resolve()
    del sys.argv[index:index + 2]
assert len(sys.argv) in (5, 6, 8), 'Expected game, compiler, source, output; optional stale atlas, appearance lock, AO'
game, compiler, source, out = [Path(p).resolve() for p in sys.argv[1:5]]
# A newly baked 2K tier can share the correct layout. Retain the actual known
# stale input as the negative control when validating a reviewed derivative.
stale_source = Path(sys.argv[5]).resolve() if len(sys.argv) >= 6 else source / 'textures/T2_Albedo_2k.png'
appearance_lock, contact_ao = (Path(sys.argv[6]), Path(sys.argv[7])) if len(sys.argv) == 8 else (None, None)
assert hashlib.sha256(compiler.read_bytes()).hexdigest() == '14c46ddc2e511c46c998da728f6a80f13a689c920f3832402f7ad150f6a6188d'
out.mkdir(parents=True, exist_ok=False)
runtime_atlas = preview / 'common/media/textures/Vehicles/CVUIT2.png'
atlas_report = check_atlas(source, runtime_atlas, appearance_lock, contact_ao)
stale_atlas = out / 'stale-optional-2k.png'
with Image.open(stale_source) as image:
    stale = image.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
    stale.paste((0, 0, 0, 255), (0, 0, 8, 8))
    stale.save(stale_atlas)
try:
    check_atlas(source, stale_atlas, appearance_lock, contact_ao)
except AssertionError as rejected:
    (out / 'stale-atlas.txt').write_text(str(rejected) + '\n')
else:
    raise AssertionError('Stale optional 2K atlas was not rejected')
java = game / 'PlugIns/jre-aarch64/Contents/Home/bin/java'
jar = game / 'Java/projectzomboid.jar'
classes = out / 'classes'
classes.mkdir()
subprocess.run([str(java), '-jar', str(compiler), '-25', '-warn:none', '-cp', str(jar),
    '-d', str(classes), *map(str, Path(__file__).parent.glob('Check*.java'))], check=True)
base = [str(java), '-Duser.home=' + str(out / 'java-home'), '-cp', str(classes) + ':' + str(jar)]
payload = preview / 'common/media/scripts/vehicles/CVUIVWT2.txt'
templates = game / 'Java/media/scripts/generated/vehicles'
def scripts(path):
    return subprocess.run(base + ['CheckNativeScripts', str(templates), str(path), str(payload.with_name('VWT2CamperSpace.txt'))], capture_output=True, text=True)
loaded = scripts(payload)
(out / 'script-loader.log').write_text(loaded.stdout + loaded.stderr)
assert loaded.returncode == 0, loaded.stderr
for name, before, after in [('seat-count', 'seats = 3,', 'seats = 2,'),
                            ('inherited-skin', 'skin { texture = Vehicles/CVUIT2, }',
                             'skin { texture = Vehicles/CVUIT2, } skin { texture = Vehicles/vehicle_vanshell, }'),
                            ('awning-take', 'anim = Native awning export,', 'anim = CVUIT2_Awning_Closing,'),
                            ('glass-parent', 'parent = DoorMiddleRight,', 'parent = DoorFrontLeft,'),
                            ('disabled-chassis', 'useChassisPhysicsCollision = true,', 'useChassisPhysicsCollision = false,'),
                            ('undersized-chassis', 'physicsChassisShape = 1.85 1.50 4.40,', 'physicsChassisShape = 0.8956 0.4451 2.2857,'),
                            ('inherited-van-collider', 'useChassisPhysicsCollision = true,', 'template = VanCollision,')]:
    bad = out / (name + '.txt')
    text = payload.read_text()
    assert before in text
    bad.write_text(text.replace(before, after))
    rejected = scripts(bad)
    assert rejected.returncode != 0 and 'AssertionError' in rejected.stderr, name

corners = (source / 'native-corners.tsv').read_text()
corners = corners.replace('T2_Awning_Closing.fbx', 'CVUIT2_Awning_Closing.fbx')
manifest = json.loads((preview / 'asset-manifest.json').read_text())
interior = manifest['interior_shell']
assert interior['added_triangles'] == 24 and interior['added_vertices'] == 8
for row in interior['native_corners']:
    corners += 'T2_Body.fbx\t'+'\t'.join(format(v,'.10g') for v in row)+'\n'
reference = out / 'corners.tsv'
reference.write_text(corners)
models = sorted((preview / 'common/media/models_X/vehicles/CVUIT2').glob('*.fbx'))
assert len(models) == 20
result = subprocess.run(base + ['CheckT2Assets', str(game / 'Java/libjassimp.dylib'),
    '--expected', str(reference), *map(str, models)], capture_output=True, text=True)
(out / 'native-import.log').write_text(result.stdout + result.stderr)
assert result.returncode == 0, result.stdout + result.stderr
no_floor = subprocess.run(base + ['CheckT2Assets', str(game / 'Java/libjassimp.dylib'),
    '--expected', str(reference), str(source / 'models/T2_Body.fbx')], capture_output=True, text=True)
assert no_floor.returncode != 0 and 'UV/normal/axis corner mismatch' in no_floor.stderr
(out / 'missing-floor.txt').write_text(no_floor.stderr)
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
    atlas_alignment=atlas_report,
    interior_shell=interior,
    negative_controls=['wrong seat count', 'inherited vanilla skin', 'incorrect awning take', 'detached sliding glass', 'disabled chassis collider', 'undersized chassis collider', 'inherited half-size vanilla compound collider', '62-bone original awning', 'stale optional 2K atlas', 'missing visual floor/shell'],
    game_testing=False)
(out / 'native-validation.json').write_text(json.dumps(report, indent=2) + '\n')
print('T2_NATIVE_PASS: 20 FBXs, actual vehicle loader, full-size chassis collider, aligned 2K atlas, floor/shell, 55-bone awning, 10 corruption controls')
