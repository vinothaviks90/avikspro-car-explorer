#!/usr/bin/env python3
"""Generic wiring for brand-sweep research JSON files into the app catalogue.
Usage: wire_sweep.py <research.json> <CA|IN>
- Downloads Commons thumb URLs in image/interiorImage to assets/images/cars/,
  resized to <=1024px JPEG q80; rewrites fields to the app schema.
- Normalizes key names (colours->colors, interior*->imageInterior*,
  India fuelEconomyKmL->mileageKmL, priceType ex-showroom->ex_showroom),
  body types, and tags addedDate 2026-11-14.
- Skips models already in the catalogue and models with no variants."""
import json, subprocess, sys, os, io, re
from PIL import Image

PROJ = '/home/hatch/workspace/AviksProCarExplorer'
IMG_DIR = f'{PROJ}/assets/images/cars'
os.makedirs(IMG_DIR, exist_ok=True)

BODY_MAP = {
    'compact suv': 'SUV', 'midsize suv': 'SUV', 'subcompact suv': 'SUV',
    'full-size suv': 'SUV', 'luxury suv': 'SUV', 'crossover': 'SUV',
    'pickup': 'Truck', 'pickup truck': 'Truck', 'compact pickup': 'Truck',
    'hatchback': 'Hatchback', 'sedan': 'Sedan', 'compact sedan': 'Sedan',
    'midsize sedan': 'Sedan', 'coupe': 'Coupe', 'convertible': 'Convertible',
    'wagon': 'Wagon', 'minivan': 'Minivan', 'muv': 'MUV', 'mpv': 'MUV',
    'suv': 'SUV', 'truck': 'Truck', 'roadster': 'Convertible',
}

def slugify(s):
    return re.sub(r'-+', '-', re.sub(r'[^a-z0-9]+', '-', s.lower())).strip('-')

def fetch(url, dest):
    raw = subprocess.run(['curl', '-sL', '--max-time', '60', url],
                         capture_output=True).stdout
    if len(raw) < 5000:
        return False
    try:
        im = Image.open(io.BytesIO(raw)).convert('RGB')
    except Exception:
        return False
    if max(im.size) > 1024:
        im.thumbnail((1024, 1024))
    im.save(dest, 'JPEG', quality=80)
    return True

def main():
    src, country = sys.argv[1], sys.argv[2]
    target_name = 'canada.json' if country == 'CA' else 'india.json'
    target = f'{PROJ}/assets/data/{target_name}'
    prefix = 'canada' if country == 'CA' else 'india'
    d = json.load(open(target))
    existing = {(m['manufacturer'], m['model']) for m in d['models']}
    research = json.load(open(src))
    added, skipped, credits = [], [], {}
    for m in research:
        key = (m['manufacturer'], m['model'])
        if key in existing:
            skipped.append(f'{key} (already in catalogue)')
            continue
        if not m.get('variants'):
            skipped.append(f'{key} (no verified variants)')
            continue
        e = dict(m)
        # colours -> colors
        if 'colours' in e:
            e['colors'] = e.pop('colours')
        e.setdefault('colors', [])
        e.setdefault('colorsSourceName', '')
        e.setdefault('colorsSourceUrl', '')
        # body type normalize
        bt = str(e.get('bodyType', 'SUV'))
        e['bodyType'] = BODY_MAP.get(bt.lower(), bt)
        # India economy key names
        if country == 'IN':
            ks = e.get('keySpecs', {})
            if 'fuelEconomyKmL' in ks:
                ks['mileageKmL'] = ks.pop('fuelEconomyKmL')
            for v in e['variants']:
                if 'fuelEconomyKmL' in v:
                    v['mileageKmL'] = v.pop('fuelEconomyKmL')
                if v.get('priceType') == 'ex-showroom':
                    v['priceType'] = 'ex_showroom'
        e['addedDate'] = '2026-11-14'
        slug = f"{prefix}-{slugify(m['manufacturer'] + ' ' + m['model'])}"
        # exterior photo
        img_url = e.get('image')
        e['image'] = None
        if img_url and isinstance(img_url, str) and img_url.startswith('http'):
            dest = f'{IMG_DIR}/{slug}.jpg'
            if fetch(img_url, dest):
                e['image'] = f'cars/{slug}.jpg'
                credits[slug] = {'credit': e.get('imageCredit'),
                                 'license': e.get('imageLicense'),
                                 'page': e.get('imagePage')}
            else:
                print('PHOTO FAIL', slug)
        # interior photo: research files use interiorImage/interiorCredit/...
        int_url = e.pop('interiorImage', None)
        int_credit = e.pop('interiorCredit', None)
        int_lic = e.pop('interiorLicense', None)
        int_page = e.pop('interiorPage', None)
        if int_url and isinstance(int_url, str) and int_url.startswith('http'):
            dest = f'{IMG_DIR}/{slug}-interior.jpg'
            if fetch(int_url, dest):
                e['imageInterior'] = f'cars/{slug}-interior.jpg'
                e['imageInteriorCredit'] = int_credit
                e['imageInteriorLicense'] = int_lic
                e['imageInteriorPage'] = int_page
                credits[slug + '-interior'] = {'credit': int_credit,
                                               'license': int_lic, 'page': int_page}
            else:
                print('INTERIOR PHOTO FAIL', slug)
        # drop any leftover research-only keys the app does not read
        for k in list(e.keys()):
            if k in ('interiorCredit', 'interiorLicense', 'interiorPage'):
                e.pop(k, None)
        d['models'].append(e)
        existing.add(key)
        added.append(f"{m['manufacturer']} {m['model']} ({len(e['variants'])} variants)")
    json.dump(d, open(target, 'w'), indent=1)
    cpath = f'{PROJ}/brand-sweep/credits-{os.path.basename(src)}.json'
    json.dump(credits, open(cpath, 'w'), indent=1)
    print(f'ADDED {len(added)}:')
    for a in added:
        print(' +', a)
    print(f'SKIPPED {len(skipped)}:')
    for s in skipped:
        print(' -', s)
    print(f'{target_name} now:', len(d['models']), 'models,',
          sum(len(m['variants']) for m in d['models']), 'variants')

if __name__ == '__main__':
    main()
