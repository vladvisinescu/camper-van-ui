#!/usr/bin/env python3
"""Prepare a fresh, private native fixture. Does not launch or edit shared data."""
import hashlib
import json
from pathlib import Path
import plistlib
import shutil
import subprocess

ROOT=Path(__file__).resolve().parents[2]
TEST=Path('/Users/visinescu/Applications/PZ Testing')
RUN=TEST/'Sessions/CamperVanUIRoom_20261028'
WORLD='CVUIRoom_20261028_Run1'


def clone(src,dst):
    subprocess.run(['/bin/cp','-cR',str(src),str(dst)],check=True)


if __name__=='__main__':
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
    for name in ('Workshop_3508537032_NeatUI_Framework','Workshop_3171167894_damnlib',
                 'Workshop_3161951724_76chevyKseries','Workshop_3161951724_76chevyKseriesExpanded'):
        clone(source/'mods'/name,mods/name)
    for payload in ('common','42'):
        target=mods/'CamperVanUI'/payload
        target.parent.mkdir(exist_ok=True)
        shutil.copytree(ROOT/payload,target)
    helper=mods/'CamperVanUI/common/media/lua/client/ZZ_CVUIRoomNative.lua'
    shutil.copy2(ROOT/'tests/native/room_runtime.lua',helper)
    modtext='VERSION = 1,\n\nmods\n{\n'+''.join('    mod = '+m+',\n' for m in
        ('NeatUI_Framework','damnlib','76chevyKseries','76chevyKseriesExpanded','CamperVanUI'))+'}\n\nmaps\n{\n}\n'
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
    info.update(CFBundleIdentifier='local.pz.camperroom.20261028',CFBundleName='PZ Camper Room',CFBundleDisplayName='PZ Camper Room')
    info['JVMArguments']=['-debug','-nosteam','-cachedir='+str(user)]
    p.write_bytes(plistlib.dumps(info))
    (RUN/'source-preservation.json').write_text(json.dumps(manifest,indent=2)+'\n')
    print(json.dumps({'app':str(app),'world':WORLD,'preservedSourceFiles':len(manifest)}))
