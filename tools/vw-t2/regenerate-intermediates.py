"""Recreate disposable Blender checkpoints from repository-local retained inputs.
Uses a separate background Blender; never accesses a game or live Blender.
Usage: python3 tools/vw-t2/regenerate-intermediates.py [FRESH_CHECK_DIRECTORY]
"""
from pathlib import Path
import hashlib,json,subprocess
root=Path(__file__).resolve().parents[2]
import sys
check=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else root/'.local/t2-regeneration-check'
check.mkdir(parents=True,exist_ok=True)
assert not (check/'assets').exists(), 'Choose a fresh output directory'
out=check/'assets'
source=root/'.local/t2-deck-prep-20261030/T2_Plating_Cages_Antenna_REVIEW.blend'
lock=json.loads((root/'tools/vw-t2/exterior-20261030.lock.json').read_text())
assert hashlib.sha256(source.read_bytes()).hexdigest()==lock['review_sha256']
for stage,blend in [('prepare',source),('bake',out/'T2_Prepared_Bake.blend'),('rig',out/'T2_Atlased.blend')]:
    args=['/Applications/Blender.app/Contents/MacOS/Blender','--background','--factory-startup','--disable-autoexec','--threads','4',str(blend),'--python-exit-code','1','--python',str(root/'tools/vw-t2/prepare-review-assets.py'),'--',stage,str(out),lock['review_sha256']]
    print('Regenerating',stage,flush=True)
    with (check/(stage+'.log')).open('w') as log:
        subprocess.run(args,stdout=log,stderr=subprocess.STDOUT,check=True)
    print('Completed',stage,flush=True)
print('REGENERATION_PASSED',flush=True)
