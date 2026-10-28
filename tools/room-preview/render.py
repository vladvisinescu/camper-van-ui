#!/usr/bin/env python3
"""Offline renderer for production Lua draw calls. Not native game evidence.

Raw generated PNG sources are read unmodified. This renders the application's
sprite composition, primitive drawing and clip rectangles through Pillow.
Native ISUI and game state are simulated by tests/support/ui_boundary.lua;
fonts/filtering are approximations and require native review.
"""
import argparse
import json
from pathlib import Path
import subprocess
from PIL import Image, ImageDraw, ImageFont

ROOT=Path(__file__).resolve().parents[2]
MODES=('home','missing','outside','installed','running','equipment','empty','narrow','sleeping',
       'compact-details','compact-scrolled')


def font(style=None):
    # UIFont.Small is the game's semibold UI face; Code is regular mono.
    if style==1:
        for name in ('/System/Library/Fonts/Supplemental/Arial Bold.ttf',
                     '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'):
            if Path(name).exists():return ImageFont.truetype(name,12)
    for name in ('/System/Library/Fonts/Menlo.ttc','/System/Library/Fonts/Supplemental/Courier New.ttf',
                 '/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf'):
        if Path(name).exists():return ImageFont.truetype(name,12)
    return ImageFont.load_default()


def render(mode,destination):
    data=json.loads(subprocess.check_output(['/opt/homebrew/bin/lua','tools/room-preview/export.lua',mode],cwd=ROOT,text=True))
    w,h=data['width'],data['height']
    image=Image.new('RGBA',(w,h),'#101810')
    for c in data['commands']:
        clip=c.get('clip',[0,0,w,h])
        l,t,r,b=max(0,int(clip[0])),max(0,int(clip[1])),min(w,int(clip[2])),min(h,int(clip[3]))
        if r<=l or b<=t:continue
        layer=Image.new('RGBA',(r-l,b-t))
        draw=ImageDraw.Draw(layer)
        x,y=c['ox']+c['x']-l,c['oy']+c['y']-t
        rgba=tuple(round(max(0,min(1,c.get(k,1)))*255) for k in ('r','g','b','a'))
        op=c['op']
        if op=='text':draw.text((x,y),c['text'],font=font(c.get('font')),fill=rgba)
        elif op=='line':draw.line((x,y,c['ox']+c['x2']-l,c['oy']+c['y2']-t),fill=rgba,width=1)
        elif op=='image':
            texture=Image.open(ROOT/'common'/c['path']).convert('RGBA')
            texture=texture.resize((max(1,round(c['w'])),max(1,round(c['h']))),Image.Resampling.BILINEAR)
            layer.alpha_composite(texture,(round(x),round(y)))
        elif op=='quad':
            texture=Image.open(ROOT/'common'/c['path']).convert('RGBA')
            ax,bx=(c['x2']-c['x'])/texture.width,(c['x4']-c['x'])/texture.height
            ay,by=(c['y2']-c['y'])/texture.width,(c['y4']-c['y'])/texture.height
            det=ax*by-bx*ay
            inverse=(by/det,-bx/det,(-by*x+bx*y)/det,
                     -ay/det,ax/det,(ay*x-ax*y)/det)
            layer=texture.transform(layer.size,Image.Transform.AFFINE,inverse,
                                    resample=Image.Resampling.BILINEAR)
        else:
            box=(round(x),round(y),round(x+c['w']-1),round(y+c['h']-1))
            if op=='border':draw.rectangle(box,outline=rgba,width=1)
            else:draw.rectangle(box,fill=rgba)
        image.alpha_composite(layer,(l,t))
    draw=ImageDraw.Draw(image)
    draw.text((12,0),'OFFLINE UI RENDER / production Lua + simulated game boundary',font=font(),fill='#a0b29c')
    destination.mkdir(parents=True,exist_ok=True)
    image.convert('RGB').save(destination/(mode+'.png'))
    (destination/(mode+'.json')).write_text(json.dumps(data,indent=2)+'\n')
    return image


if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('destination',type=Path);p.add_argument('--mode',choices=MODES)
    args=p.parse_args()
    for mode in ((args.mode,) if args.mode else MODES):render(mode,args.destination)
    print('Offline production-UI fixtures rendered:',args.mode or ', '.join(MODES))
