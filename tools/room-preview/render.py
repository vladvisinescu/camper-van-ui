#!/usr/bin/env python3
"""Render the real Lua room draw commands using Pillow, outside the game.

This is an offline visual fixture, not a native game screenshot. Text uses a
system font; the room geometry/color/selection comes from Panel:prerender.
"""
import argparse
import json
from pathlib import Path
import subprocess
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]


def font(size):
    for path in ('/System/Library/Fonts/Supplemental/Arial.ttf',
                 '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'):
        if Path(path).exists():
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def color(rgb):
    return tuple(round(max(0, min(1, v)) * 255) for v in rgb)


def render(mode, destination):
    data = json.loads(subprocess.check_output(
        ['/opt/homebrew/bin/lua', 'tools/room-preview/export.lua', mode], cwd=ROOT, text=True))
    image = Image.new('RGB', (1280, 800), '#141b19')
    draw = ImageDraw.Draw(image)
    draw.text((52, 34), 'CAMPER VAN UI', font=font(15), fill='#b5c4b4')
    titles = {
        'installed': 'A small place of your own', 'sleeping': 'The camper, with someone in it',
        'empty': 'Build the room one piece at a time', 'reversed': 'Same parts. Another arrangement.',
        'fridge-study': 'Fridge module / visual study',
    }
    draw.text((52, 62), titles[mode], font=font(30), fill='#e9e3d1')
    draw.text((52, 110), 'OFFLINE UI PREVIEW  /  not an in-game screenshot', font=font(13), fill='#8e9e90')
    ox, oy = 52, 161
    draw.rectangle((ox-1,oy-1,ox+617,oy+531), outline='#485447')
    for cmd in data['commands']:
        if cmd[0] == 'text':
            _, x, y, text, alpha, r, g, b = cmd
            draw.text((ox+x,oy+y), text, font=font(13), fill=color((r,g,b)))
        else:
            kind,x,y,w,h,alpha,r,g,b=cmd
            bounds=(ox+x,oy+y,ox+x+w,oy+y+h)
            if kind == 'rect':
                draw.rectangle(bounds, fill=color((r,g,b)))
            else:
                draw.rectangle(bounds, outline=color((r,g,b)), width=2)
    x, y = 724, 174
    draw.text((x,y), 'A room made of modules', font=font(23), fill='#e9e3d1')
    lines = [
        'BED / independently anchored character pose',
        'COOKING / existing microwave and controls',
        'UTILITIES / generator and two batteries',
        'ROOF / solar panel and fixed rain collection',
        'UNDERBODY / existing water tank',
    ]
    for i, line in enumerate(lines):
        draw.text((x,y+57+i*33), line, font=font(14), fill='#aebeae')
    draw.line((x,y+252,1215,y+252), fill='#405044')
    notes = ['Select a module to open its existing controls.',
             'Selection alone never installs or uses equipment.',
             'Layout, artwork and hit areas move together.']
    if mode == 'sleeping':
        notes += ['Figure: schematic sleeping-pose fixture.',
                  'Actual worn clothes / native sleep flow not verified.']
    elif mode == 'fridge-study':
        notes += ['Fridge is an OFFLINE design module only.',
                  'The live mod has no fridge facility or cooling logic.']
    elif mode == 'empty':
        notes += ['All equipment is absent in this fixture.',
                  'Dashed slots do not imply installed appliances.']
    elif mode == 'reversed':
        notes += ['The same Lua module definitions are reused.',
                  'Only slot coordinates changed.']
    for i, line in enumerate(notes):
        draw.text((x,y+279+i*28), line, font=font(14), fill='#aebeae')
    draw.text((52, 748), 'COD-183 / COD-192    •    Layout and art direction awaiting review', font=font(14), fill='#8e9e90')
    destination.mkdir(parents=True, exist_ok=True)
    image.save(destination / f'{mode}.png')
    (destination / f'{mode}.json').write_text(json.dumps(data, indent=2)+'\n')


if __name__ == '__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('destination', type=Path)
    args=parser.parse_args()
    for mode in ('installed', 'sleeping', 'empty', 'reversed', 'fridge-study'):
        render(mode, args.destination)
    print(f'Five offline visual fixtures rendered in {args.destination}')
