#!/usr/bin/env python3
"""Repair failed photo downloads: resolve each Commons file page through the
API (proper thumburl at width 1024) instead of hand-built thumb URLs.
Usage: repair_photos.py <research.json> <CA|IN>"""
import json, subprocess, sys, os, io
from urllib.parse import unquote
from PIL import Image
import wire_sweep as W

PROJ = '/home/hatch/workspace/AviksProCarExplorer'

def api_thumb(page_url):
    name = unquote(page_url.rsplit('/wiki/', 1)[-1])
    if not name.startswith('File:'):
        name = 'File:' + name
    api = ('https://commons.wikimedia.org/w/api.php?action=query&format=json'
           '&prop=imageinfo&iiprop=url&iiurlwidth=1024&titles='
           + subprocess.run(['python3', '-c',
                             'import urllib.parse,sys;print(urllib.parse.quote(sys.argv[1]))',
                             name], capture_output=True, text=True).stdout.strip())
    out = subprocess.run(['curl', '-sL', '--max-time', '40', api],
                         capture_output=True).stdout
    d = json.loads(out)
    for p in d.get('query', {}).get('pages', {}).values():
        ii = (p.get('imageinfo') or [{}])[0]
        return ii.get('thumburl') or ii.get('url')
    return None

def main():
    src, country = sys.argv[1], sys.argv[2]
    target_name = 'canada.json' if country == 'CA' else 'india.json'
    target = f'{PROJ}/assets/data/{target_name}'
    prefix = 'canada' if country == 'CA' else 'india'
    d = json.load(open(target))
    by_key = {(m['manufacturer'], m['model']): m for m in d['models']}
    research = json.load(open(src))
    fixed, still = [], []
    for m in research:
        e = by_key.get((m['manufacturer'], m['model']))
        if e is None:
            continue
        slug = f"{prefix}-{W.slugify(m['manufacturer'] + ' ' + m['model'])}"
        # exterior
        if not e.get('image') and m.get('imagePage'):
            tu = api_thumb(m['imagePage'])
            if tu and W.fetch(tu, f'{W.IMG_DIR}/{slug}.jpg'):
                e['image'] = f'cars/{slug}.jpg'
                fixed.append(slug)
            else:
                still.append(slug)
        # interior
        if not e.get('imageInterior') and m.get('interiorPage'):
            tu = api_thumb(m['interiorPage'])
            if tu and W.fetch(tu, f'{W.IMG_DIR}/{slug}-interior.jpg'):
                e['imageInterior'] = f'cars/{slug}-interior.jpg'
                e['imageInteriorCredit'] = m.get('interiorCredit')
                e['imageInteriorLicense'] = m.get('interiorLicense')
                e['imageInteriorPage'] = m.get('interiorPage')
                fixed.append(slug + '-interior')
            else:
                still.append(slug + '-interior')
    json.dump(d, open(target, 'w'), indent=1)
    print('FIXED:', fixed)
    print('STILL MISSING:', still)

if __name__ == '__main__':
    main()
