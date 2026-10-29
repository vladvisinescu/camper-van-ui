#!/usr/bin/env python3
"""Prepare a fresh, private native fixture. Does not launch or edit shared data."""
import argparse
import hashlib
import json
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import sys

ROOT=Path(__file__).resolve().parents[2]
TEST=Path('/Users/visinescu/Applications/PZ Testing')


def clone(src,dst):
    subprocess.run(['/bin/cp','-cR',str(src),str(dst)],check=True)


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--session',required=True,help='Unique session label; existing fixtures are never overwritten')
    parser.add_argument('--neatui',required=True,choices=('absent','present'),
                        help='Omit NeatUI entirely from this private fixture, or enable it for coexistence')
    parser.add_argument('--pz-mcp',action='store_true',
                        help='Add the explicitly configured read-only PZ bridge to this fresh private fixture; does not launch')
    args=parser.parse_args()
    connection=None
    if args.pz_mcp:
        skill=Path('/Users/visinescu/.agents/skills/pz-dev-mcp').resolve()
        bridge=skill.parents[1]
        sys.path.insert(0,str(bridge/'src'))
        from pz_dev_mcp.mod_fixture import load_connection, require_no_game, prepare_fixture
        connection=load_connection()
        require_no_game()

    if not re.fullmatch(r'[A-Za-z0-9_-]+',args.session):
        parser.error('--session must contain only letters, digits, hyphens or underscores')
    label=args.session+'_'+args.neatui
    RUN=TEST/'Sessions'/('CamperVanUI_'+label)
    WORLD=connection['world'] if connection else 'CVUI_'+label
    helper_source=(ROOT/'tests/native/room_runtime.lua').read_text()
    old_world='"CVUIRoom_20261028_Run1"'
    assert helper_source.count(old_world)==1, 'Inspect the helper world guard before preparing a fixture'
    helper_source=helper_source.replace(old_world,json.dumps(WORLD))
    assert not RUN.exists(), 'Existing session must be inspected, not overwritten'
    RUN.mkdir()
    app=RUN/'PZ Camper Room.app'
    clone(TEST/'Game/PZ Testing.app',app)
    user=RUN/'UserData';user.mkdir()
    source=TEST/'UserData'
    manifest={}
    for name in ('options.ini','latestSave.ini','mods/default.txt'):
        p=source/name
        if p.exists():manifest[str(p)]=hashlib.sha256(p.read_bytes()).hexdigest()
    save=source/'Saves/Sandbox/2026-10-17_SaveManager_RPG_Test_2026101721-02-35'
    saves=user/'Saves/Sandbox';saves.mkdir(parents=True)
    clone(save,saves/WORLD)
    for p in save.rglob('*'):
        if p.is_file():manifest[str(p)]=hashlib.sha256(p.read_bytes()).hexdigest()
    mods=user/'mods';mods.mkdir()
    workshop=['Workshop_3171167894_damnlib',
                 'Workshop_3161951724_76chevyKseries','Workshop_3161951724_76chevyKseriesExpanded']
    if args.neatui=='present':workshop.append('Workshop_3508537032_NeatUI_Framework')
    for name in workshop:
        clone(source/'mods'/name,mods/name)
    for payload in ('common','42'):
        target=mods/'CamperVanUI'/payload
        target.parent.mkdir(exist_ok=True)
        shutil.copytree(ROOT/payload,target)
    helper=mods/'CamperVanUI/common/media/lua/client/ZZ_CVUIRoomNative.lua'
    helper.write_text(helper_source)
    enabled=['damnlib','76chevyKseries','76chevyKseriesExpanded','CamperVanUI']
    if args.neatui=='present':enabled.insert(0,'NeatUI_Framework')
    if connection:enabled.append('PZDevBridge')
    modtext='VERSION = 1,\n\nmods\n{\n'+''.join('    mod = '+m+',\n' for m in enabled)+'}\n\nmaps\n{\n}\n'
    (mods/'default.txt').write_text(modtext)
    (saves/WORLD/'mods.txt').write_text(modtext)
    options=(source/'options.ini').read_text()
    settings={'width':'1280','height':'800','fullScreen':'false','borderless':'false','frameRate':'30','tutorialDone':'true'}
    lines=[]
    for line in options.splitlines():
        key=line.partition('=')[0]
        lines.append(key+'='+settings.pop(key) if key in settings else line)
    lines.extend(k+'='+v for k,v in settings.items())
    (user/'options.ini').write_text('\n'.join(lines)+'\n')
    (user/'latestSave.ini').write_text(WORLD+'\nSandbox\n')
    (user/'Lua').mkdir()
    p=app/'Contents/Info.plist';info=plistlib.loads(p.read_bytes())
    info.update(CFBundleIdentifier='local.pz.camperroom.'+label.replace('_','-'),CFBundleName='PZ Camper Room',CFBundleDisplayName='PZ Camper Room')
    info['JVMArguments']=['-debug','-nosteam','-cachedir='+str(user)]
    p.write_bytes(plistlib.dumps(info))
    (RUN/'source-preservation.json').write_text(json.dumps(manifest,indent=2)+'\n')
    if connection:prepare_fixture(connection,app,user)
    print(json.dumps({'app':str(app),'world':WORLD,'neatui':args.neatui,'preservedSourceFiles':len(manifest),'pzMcpReadOnly':bool(connection)}))
