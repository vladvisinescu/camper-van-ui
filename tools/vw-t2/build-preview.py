"""Stage the opt-in native T2 payload from the checksum-pinned art handoff.

Usage: python build-preview.py ASSET_DIRECTORY DERIVED_AWNING_DIRECTORY GAME_MEDIA
Requires Pillow/numpy. No game installation, process control or network access.
"""
import gzip
import hashlib
import json
import re
from pathlib import Path
import shutil
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from interior_shell import add_interior

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'packages/VolkswagenT2'
MEDIA = OUT / 'common/media'
SIZE = 2048

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def build(source, awning, game_media, source_lock=None, appearance_lock=None, contact_ao=None, output=None):
    OUT = output.resolve() if output else ROOT / 'packages/VolkswagenT2'
    MEDIA = OUT / 'common/media'
    exports = json.loads((source / 'exports.json').read_text())
    reference = json.loads((source / 'integration-reference.json').read_text())
    atlas = json.loads((source / 'atlas.json').read_text())
    reduction = json.loads((awning / 'awning-reduction.json').read_text())
    original_ready = 'fbe82cb1ddab613145620e7cde81904e92a913d35205f3d17c66ce57b4b34c5f'
    lock = json.loads(source_lock.read_text()) if source_lock else None
    if lock:
        assert lock['base_ready_sha256'] == original_ready
        assert lock['scope'] == 'Reviewed T2 exterior derivative; offline staging only'
    expected_ready = lock['ready_sha256'] if lock else original_ready
    assert digest(source / 'T2_Game_Source_READY.blend') == expected_ready
    assert reduction['source_sha256'] == expected_ready, 'Awning must use the same READY source and atlas'
    assert reduction['maximum_deformation_change_m'] < 1e-6 and reduction['native_bones'] <= 60
    assert digest(awning / 'CVUIT2_Awning_Closing.fbx') == reduction['fbx_sha256']
    models = MEDIA / 'models_X/vehicles/CVUIT2'
    textures = MEDIA / 'textures/Vehicles'
    scripts = MEDIA / 'scripts/vehicles'
    for folder in (models, textures, scripts):
        folder.mkdir(parents=True, exist_ok=True)
    chosen = [a for a in exports['assets'] if a['source_part'] != 'T2_Awning'
              and a['name'] in (a['source_part'], a['source_part'] + '_Closing')
              and a['source_part'] in {p['name'] for p in reference['parts']}]
    assert len(chosen) == 19
    rows = []
    interior = None
    for asset in chosen:
        path = source / asset['path']
        assert digest(path) == asset['sha256'], asset['name']
        target = models / path.name
        if asset['source_part'] == 'T2_Body':
            body, interior = add_interior(path.read_bytes())
            target.write_bytes(body)
        else:
            shutil.copy2(path, target)
        rows.append(dict(part=asset['source_part'], file=path.name,
                         mesh=asset['name'], animated=bool(asset['animation']),
                         sha256=digest(target), source_sha256=digest(path)))
    name = 'CVUIT2_Awning_Closing'
    shutil.copy2(awning / (name + '.fbx'), models / (name + '.fbx'))
    rows.append(dict(part='T2_Awning', file=name + '.fbx', mesh=name,
                     animated=True, sha256=reduction['fbx_sha256']))
    # The handoff's optional 2K maps contain a different atlas layout. Its
    # READY/FBX UVs match the 4K maps; derive every runtime map from that tier.
    albedo = source / 'textures/T2_Albedo_4k.png'
    semantic_path = source / 'textures/T2_SemanticID_4k.png'
    atlas_sources = {
        albedo.name: '29096b29f37a2240e1560126d4da9eb47be669e1e647cc23d728bb81e01696be',
        semantic_path.name: 'd397110d185a3b8d6e955d79c04c19975523201aa8767976f0c96e8e1d637562',
    }
    if lock:
        atlas_sources = lock['atlas_sha256']
    for path in (albedo, semantic_path):
        assert digest(path) == atlas_sources[path.name], path.name
        assert Image.open(path).size == (4096, 4096)
    base = Image.open(albedo).convert('RGBA').resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    appearance_report = None
    assert bool(appearance_lock) == bool(contact_ao), 'Appearance lock and contact AO must be supplied together'
    if appearance_lock:
        from appearance import load_inputs, enhance
        style, semantic, ao, palette, guards = load_inputs(source, appearance_lock, contact_ao)
        base, appearance_report = enhance(base, semantic, ao, palette, style['settings'], guards)
        appearance_report.update(lock_sha256=digest(appearance_lock), ao_sha256=digest(contact_ao))
    base.save(textures / 'CVUIT2.png')

    # Native B42 vehicle.frag quarter-step zone colors. SemanticID is never
    # shipped as a native mask. Rasterize ownership first, then optical labels.
    ownership = json.load(gzip.open(source / 'uv-ownership.json.gz'))
    colors = {
        'T2_DoorFrontLeft': (255, 0, 255), 'T2_DoorFrontRight': (0, 255, 255),
        'T2_SlidingRight': (255, 255, 0), 'T2_RearHatch': (0, 255, 128),
    }
    color_table = [(0, 0, 0), *colors.values(), (16, 16, 16)]
    mask = Image.new('L', (SIZE, SIZE), 0)
    draw = ImageDraw.Draw(mask)
    for part, owner, region, triangle in ownership['triangles']:
        if part in colors or part.startswith('T2_Glass'):
            color = (16, 16, 16) if part.startswith('T2_Glass') else colors[part]
            draw.polygon([(u * (SIZE-1), (1-v) * (SIZE-1)) for u, v in triangle], fill=color_table.index(color))
    # Padding follows surface ownership. This avoids black seam texels without
    # blurring native exact-color selectors; nearest sampling is mandatory.
    mask = mask.filter(ImageFilter.MaxFilter(3))
    pixels = np.array(color_table, dtype=np.uint8)[np.array(mask)]
    # Semantic colors are exact selectors, so never interpolate their values.
    semantic = np.array(Image.open(semantic_path).convert('RGB').resize((SIZE, SIZE), Image.Resampling.NEAREST))
    lamps = {
        'HeadlightLeft': ((191, 0, 0), (255, 247, 220, 255)),
        'HeadlightRight': ((64, 0, 0), (255, 247, 220, 255)),
        'RearLampLeft': ((128, 191, 0), (255, 30, 16, 255)),
        'RearLampRight': ((128, 64, 0), (255, 30, 16, 255)),
    }
    light = np.zeros((SIZE, SIZE, 4), dtype=np.uint8)
    counts = {}
    for role, (zone, emission) in lamps.items():
        selector = np.all(np.abs(semantic.astype(np.int16) - np.array(atlas['palette'][role])) <= 1, axis=2)
        assert selector.any(), role
        pixels[selector] = zone
        light[selector] = emission
        counts[role] = int(selector.sum())
    Image.fromarray(pixels).save(textures / 'CVUIT2_Mask.png')
    Image.fromarray(light).save(textures / 'CVUIT2_Lights.png')
    # Unlit indicators/work lamp remain decorative, never tied to headlights.
    Image.new('RGBA', (16, 16), (0, 0, 0, 0)).save(textures / 'CVUIT2_Clear.png')
    # Atlas-local modest weathering; native damage/rust amounts control opacity.
    y, x = np.indices((SIZE, SIZE))
    rng = np.random.default_rng(2142)
    noise = rng.random((SIZE, SIZE))
    weatherable = np.zeros((SIZE, SIZE), dtype=bool)
    for role in ('Paint', 'Armor', 'Metal'):
        weatherable |= np.all(np.abs(semantic.astype(np.int16) - np.array(atlas['palette'][role])) <= 1, axis=2)
    rust = np.empty((SIZE, SIZE, 4), dtype=np.uint8)
    rust[..., :3] = (88, 46, 25)
    rust[..., 3] = np.where((noise > .93) & weatherable, 110, 0).astype(np.uint8)
    Image.fromarray(rust).resize((1024, 1024), Image.Resampling.NEAREST).save(textures / 'CVUIT2_Rust.png')
    for level in (1, 2):
        damage = np.zeros((SIZE, SIZE, 4), dtype=np.uint8)
        damage[..., :3] = (75, 76, 73)
        damage[..., 3] = np.where((noise > (.985 if level == 1 else .95)) & ((x + 3*y) % 9 < 2) & weatherable, 150, 0)
        Image.fromarray(damage).resize((1024, 1024), Image.Resampling.NEAREST).save(textures / ('CVUIT2_Damage%d.png' % level))

    vanilla = game_media / 'scripts/generated/vehicles/vehicle_van.txt'
    van_text = vanilla.read_text()
    van_body = van_text[van_text.index('{') + 1:van_text.rindex('}')]
    assert 'vehicle Van' in van_body
    van_body, skins_removed = re.subn(r'\s+skin\s*\{[^{}]*\}', '', van_body)
    assert skins_removed == 1, 'Re-audit the vanilla baseline before inheriting skins'
    # B42's VanCollision disables the chassis and adds compound boxes authored
    # for the vanilla model's 1.82 scale. At the T2's 1.0 scale those boxes are
    # roughly half-size. Keep the native mechanics, use the T2 chassis instead.
    van_body, collision_templates_removed = re.subn(r'\s*template\s*=\s*VanCollision\s*,', '', van_body)
    assert collision_templates_removed == 1, 'Re-audit the vanilla collision baseline'
    # The generated B42 Van is a vehicle, not a named vehicle template. Give
    # its reference body a private template ID instead of guessing an alias.
    van_body = van_body.replace('vehicle Van', 'template vehicle CVUIT2VanBase', 1)
    blocks = ['module Base\n{', van_body]
    for row in rows:
        model = 'CVUI' + row['part']
        blocks.append('    model %s\n    {\n        mesh = vehicles/CVUIT2/%s|%s,\n'
                      '        texture = Vehicles/CVUIT2,\n        shader = vehicle,\n'
                      '        static = %s,\n        invertX = false,\n        scale = 0.1,\n    }'
                      % (model, Path(row['file']).stem, row['mesh'], str(not row['animated']).lower()))
    blocks.append((Path(__file__).with_name('vehicle.txt.in')).read_text())
    for wheel in reference['wheels']:
        key = wheel['name'].removeprefix('T2_Wheel')
        cx, cy, cz = wheel['center_source_m']
        blocks.append('        wheel %s { front = %s, offset = %.8f 0.0 %.8f, radius = %.8f, width = %.8f, }'
                      % (key, str(key.startswith('Front')).lower(), cx, -cy, wheel['radius_m'], wheel['width_m']))
        blocks.append('        part Tire%s { model InflatedTirePlusWheel { file = CVUI%s, } }' % (key, wheel['name']))

    moving_parts = [('DoorFrontLeft', 'T2_DoorFrontLeft'), ('DoorFrontRight', 'T2_DoorFrontRight'),
                    ('DoorMiddleRight', 'T2_SlidingRight'), ('DoorRear', 'T2_RearHatch'),
                    ('CVUIT2Awning', 'T2_Awning')]
    by_part = {r['part']: r for r in rows}
    for part, source_part in moving_parts:
        # Blender's single-action export names this take after its export scene.
        clip = 'Native awning export' if part == 'CVUIT2Awning' else Path(by_part[source_part]['file']).stem
        blocks.append('        part %s\n        {\n            model Default { file = CVUI%s, }' % (part, source_part))
        if part == 'CVUIT2Awning':
            blocks.append('            category = nodisplay,\n            area = SeatRearRight,\n'
                          '            setAllModelsVisible = true,\n            door { }\n'
                          '            lua { create = CVUIT2Parts.createAwning, init = CVUIT2Parts.init, checkOperate = CVUIT2Parts.checkOperate, }')
        for state, reverse, animate in [('Open', True, True), ('Close', False, True),
                                        ('Opened', False, False), ('Closed', True, False)]:
            blocks.append('            anim %s { anim = %s, reverse = %s, animate = %s, rate = 1.0, }'
                          % (state, clip, str(reverse).lower(), str(animate).lower()))
        blocks.append('        }')
    glass = [('Windshield', 'Windshield', None), ('WindshieldRear', 'RearHatch', 'DoorRear'),
             ('WindowFrontLeft', 'FrontLeft', 'DoorFrontLeft'), ('WindowFrontRight', 'FrontRight', 'DoorFrontRight'),
             ('WindowRearLeft', 'RearLeft', None), ('WindowRearRight', 'RearRight', None),
             ('CVUIT2WindowMiddleLeft', 'MiddleLeft', None), ('CVUIT2WindowMiddleRight', 'MiddleRight', 'DoorMiddleRight')]
    for part, surface, parent in glass:
        standalone_window = part.startswith('CVUIT2Window') or part in ('WindowRearLeft', 'WindowRearRight')
        blocks.append('        part %s\n        {\n            model Default { file = CVUIT2_Glass%s, }\n'
                      '            window { openable = false, }' % (part, surface))
        if not standalone_window:
            blocks.append('            lua { init = CVUIT2Parts.init, }')
        if parent:
            blocks.append('            parent = %s,' % parent)
        if standalone_window:
            blocks.append('            area = %s,\n            category = door,\n            itemType = Base.RearWindow2,\n'
                          '            specificItem = false,\n            lua { create = Vehicles.Create.Window, init = CVUIT2Parts.init, }'
                          % ('SeatRearRight' if part == 'CVUIT2WindowMiddleRight' else
                             'TireRearRight' if part == 'WindowRearRight' else 'TireRearLeft'))
            for action in ('install', 'uninstall'):
                complete = 'Vehicles.InstallComplete.Window' if action == 'install' else 'Vehicles.UninstallComplete.Default'
                blocks.append('            table %s { items { 1 { tags = base:screwdriver, count = 1, keep = true, equip = primary, } }'
                              ' time = 300, skills = Mechanics:3, recipes = Basic Mechanics, test = Vehicles.%sTest.Default, complete = %s, }'
                              % (action, action.capitalize(), complete))
        blocks.append('        }')
    for part in ('T2_ExteriorEquipment', 'T2_RoofEquipment'):
        blocks.append('        part CVUI%s { category = nodisplay, setAllModelsVisible = true, model Default { file = CVUI%s, } }' % (part, part))
    blocks.append('    }\n}\n')
    # Runtime vehicle textures use the engine's top-origin PNG convention.
    # The supplied FBX restores Blender UVs; convert only derived PNG copies.
    for texture in textures.glob('CVUIT2*.png'):
        with Image.open(texture) as image:
            image.transpose(Image.Transpose.FLIP_TOP_BOTTOM).save(texture)
    # Opaque black prevents the vehicle shader's alpha-based paint tint from
    # brightening the blackout shell. This gutter is outside all authored UVs.
    assert min(uv[0] for *_, triangle in ownership['triangles'] for uv in triangle) > 8/SIZE
    with Image.open(textures / 'CVUIT2.png') as image:
        image.paste((0, 0, 0, 255), (0, 0, 8, 8))
        image.save(textures / 'CVUIT2.png')
    (scripts / 'CVUIVWT2.txt').write_text('\n'.join(blocks))
    marker = ROOT / 'packages/VolkswagenT2/common/media/scripts/vehicles/VWT2CamperSpace.txt'
    destination = scripts / marker.name
    if destination != marker:
        shutil.copy2(marker, destination)
    language = MEDIA / 'lua/shared/Translate/EN'
    language.mkdir(parents=True, exist_ok=True)
    (language / 'IG_UI.json').write_text(json.dumps({
        'IGUI_VehicleNameCVUIVWT2': 'Volkswagen T2 Survival',
        'IGUI_VehiclePartCVUIT2Awning': 'Awning',
        'IGUI_VehiclePartCVUIT2WindowMiddleLeft': 'Middle left window',
        'IGUI_VehiclePartCVUIT2WindowMiddleRight': 'Sliding door window',
    }, indent=2) + '\n')
    shutil.copy2(source / 'ATTRIBUTION.md', OUT / 'ATTRIBUTION.md')
    provenance = OUT / 'provenance'
    provenance.mkdir(exist_ok=True)
    for path in (source / 'provenance').glob('*.json'):
        shutil.copy2(path, provenance / path.name)
    report = dict(scope='Opt-in offline integration payload; no runtime acceptance',
        script='Base.CVUIVWT2', preview_mod='CamperVanUI_T2Preview',
        source_ready_sha256=digest(source / 'T2_Game_Source_READY.blend'),
        source_lock_sha256=digest(source_lock) if source_lock else None,
        appearance=appearance_report,
        source_atlases=atlas_sources,
        runtime_atlas_derivation='4K layout -> 2K; albedo Lanczos, semantic nearest; native vertical origin',
        vanilla_van_sha256=digest(vanilla),
        model_count=len(rows), rendered_triangles=reference['total_triangles']+interior['added_triangles'],
        interior_shell=interior,
        textures={p.name: digest(p) for p in sorted(textures.glob('CVUIT2*.png'))},
        texture_rgba8_bytes_before_mipmaps=sum(Image.open(p).width * Image.open(p).height * 4
            for p in textures.glob('CVUIT2*.png')),
        models=rows, awning=reduction, texture_size=SIZE, lamp_pixels=counts,
        random_spawn_registration=False, game_launched=False, deployed=False)
    (OUT / 'asset-manifest.json').write_text(json.dumps(report, indent=2) + '\n')
    print('T2_PREVIEW_BUILT', len(rows), 'models; 2k native masks; no game/deployment')

if __name__ == '__main__':
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path)
    parser.add_argument('awning', type=Path)
    parser.add_argument('game_media', type=Path)
    parser.add_argument('--source-lock', type=Path,
                        help='Explicit checksum lock for a reviewed derivative; original pins remain the default')
    parser.add_argument('--appearance-lock', type=Path)
    parser.add_argument('--contact-ao', type=Path)
    parser.add_argument('--output', type=Path, help='Separate review candidate; defaults to the opt-in preview')
    args = parser.parse_args()
    build(args.source.resolve(), args.awning.resolve(), args.game_media.resolve(), args.source_lock,
          args.appearance_lock, args.contact_ao, args.output)
