import json, os, re, sys
from PIL import Image

ROOT = '/home/hatch/workspace/AviksProCarExplorer'
STAGE_F = f'{ROOT}/car-images-staging/family'
STAGE_I = f'{ROOT}/car-images-staging/interiors'
ASSETS = f'{ROOT}/assets/images/cars'
os.makedirs(ASSETS, exist_ok=True)

def slug(s):
    s = s.lower().replace('&', 'and')
    s = re.sub(r'[^a-z0-9]+', '-', s).strip('-')
    return s

def norm_photo(src, dst):
    im = Image.open(src).convert('RGB')
    if im.width > 1024:
        im = im.resize((1024, round(im.height * 1024 / im.width)), Image.LANCZOS)
    im.save(dst, 'JPEG', quality=80)
    return os.path.getsize(dst)

# ---------- load catalogues ----------
def load_cat(name):
    p = f'{ROOT}/assets/data/{name}.json'
    with open(p) as f: d = json.load(f)
    return p, d

ca_path, ca = load_cat('canada')
in_path, ind = load_cat('india')

# ---------- merge new research ----------
def merge(cat, fname):
    with open(f'{ROOT}/family-research/{fname}') as f:
        new = json.load(f)
    have = {(m['manufacturer'].lower(), m['model'].lower()) for m in cat['models']}
    added = 0
    for m in new:
        k = (m['manufacturer'].lower(), m['model'].lower())
        if k in have: continue
        m.setdefault('image', ''); m.setdefault('imageCredit', '')
        m.setdefault('imageLicense', ''); m.setdefault('imagePage', '')
        cat['models'].append(m); added += 1
    return added

n = 0
for f in ['canada-suburban.json','canada-escalade.json','canada-infiniti.json',
          'canada-topup-a.json','canada-topup-b.json','canada-topup-c.json']:
    n += merge(ca, f)
print('canada merged +', n)
n = 0
for f in ['india-topup-a.json','india-topup-b.json']:
    n += merge(ind, f)
print('india merged +', n)

# ---------- photo maps from picks ----------
ext_map, int_map = {}, {}   # (country, mfr_lower, model_lower) -> pick dict
SLUGMAP = {'sienna':('canada','Toyota','Sienna'), 'odyssey':('canada','Honda','Odyssey'),
 'carnival':('canada','Kia','Carnival'), 'grand-highlander':('canada','Toyota','Grand Highlander'),
 'pilot':('canada','Honda','Pilot'), 'telluride':('canada','Kia','Telluride'),
 'palisade':('canada','Hyundai','Palisade'), 'tahoe':('canada','Chevrolet','Tahoe'),
 'mustang':('canada','Ford','Mustang'), 'corvette':('canada','Chevrolet','Corvette'),
 'innova-crysta':('india','Toyota','Innova Crysta')}
def add_picks(folder, files, target):
    for fn in files:
        p = os.path.join(folder, fn)
        if not os.path.exists(p): continue
        with open(p) as f: picks = json.load(f)
        for pk in picks:
            if 'model' in pk:
                key = (pk['country'].lower(), pk['manufacturer'].lower(), pk['model'].lower())
            else:
                c, mf, md = SLUGMAP[pk['slug']]
                pk = dict(pk, country=c, manufacturer=mf, model=md)
                key = (c, mf.lower(), md.lower())
            target[key] = pk

add_picks(STAGE_F, [f'picks-ext{i}.json' for i in range(1,8)], ext_map)
add_picks(STAGE_I, [f'picks-int{i}.json' for i in range(1,11)], int_map)

manual_ext = [
 dict(country='canada', manufacturer='Chevrolet', model='Suburban', file='family/suburban.jpg', title='Chevrolet Suburban, Front Right, 06-05-2021.jpg', credit='SsmIntrigue', license='CC BY-SA 4.0', page='https://commons.wikimedia.org/wiki/File:Chevrolet_Suburban,_Front_Right,_06-05-2021.jpg', note=''),
 dict(country='canada', manufacturer='Cadillac', model='Escalade', file='family/escalade.jpg', title='2021 Cadillac Escalade Premium Luxury, front 3.7.22.jpg', credit='Kevauto', license='CC BY-SA 4.0', page='https://commons.wikimedia.org/wiki/File:2021_Cadillac_Escalade_Premium_Luxury,_front_3.7.22.jpg', note=''),
 dict(country='canada', manufacturer='Infiniti', model='QX80', file='family/qx80.jpg', title='Infiniti QX80 Autograph.jpg', credit='TTTNIS', license='CC0', page='https://commons.wikimedia.org/wiki/File:Infiniti_QX80_Autograph.jpg', note=''),
 dict(country='canada', manufacturer='Infiniti', model='QX60', file='family/qx60.jpg', title='2022 Infiniti QX60 Luxe, front 6.11.22.jpg', credit='Kevauto', license='CC BY-SA 4.0', page='https://commons.wikimedia.org/wiki/File:2022_Infiniti_QX60_Luxe,_front_6.11.22.jpg', note=''),
]
manual_int = [
 dict(country='canada', manufacturer='Chevrolet', model='Suburban', file='interiors/canada-suburban.jpg', title='MIAS 2024 - 2024 Chevrolet Suburban 5.3 Z71 V8 (interior).jpg', credit='Ethan Llamas', license='CC BY-SA 4.0', page='https://commons.wikimedia.org/wiki/File:MIAS_2024_-_2024_Chevrolet_Suburban_5.3_Z71_V8_(interior).jpg', note=''),
 dict(country='canada', manufacturer='Cadillac', model='Escalade', file='interiors/canada-escalade.jpg', title='Cadillac Escalade Premium Luxury Platinum GMTT1UL FL Jet Black (1).jpg', credit='Damian B Oh', license='CC BY-SA 4.0', page='https://commons.wikimedia.org/wiki/File:Cadillac_Escalade_Premium_Luxury_Platinum_GMTT1UL_FL_Jet_Black_(1).jpg', note=''),
 dict(country='canada', manufacturer='Infiniti', model='QX80', file='interiors/canada-qx80.jpg', title='2025 Infiniti QX80 (United States) interior.jpg', credit='Charles', license='CC BY 2.0', page='https://commons.wikimedia.org/wiki/File:2025_Infiniti_QX80_(United_States)_interior.jpg', note=''),
 dict(country='canada', manufacturer='Infiniti', model='QX60', file='interiors/canada-qx60.jpg', title='Infiniti QX60 (L51), 2021, instrument panel.jpg', credit='Kazyakuruma', license='CC BY-SA 4.0', page='https://commons.wikimedia.org/wiki/File:Infiniti_QX60_(L51),_2021,_instrument_panel.jpg', note=''),
]
for pk in manual_ext: ext_map[(pk['country'], pk['manufacturer'].lower(), pk['model'].lower())] = pk
for pk in manual_int: int_map[(pk['country'], pk['manufacturer'].lower(), pk['model'].lower())] = pk

# ---------- wire ----------
credits = []
def wire(cat, country):
    ext_n = int_n = 0
    for m in cat['models']:
        key = (country, m['manufacturer'].lower(), m['model'].lower())
        s = slug(m['model'])
        pk = ext_map.get(key)
        if pk and not m.get('image'):
            src = os.path.join(ROOT, 'car-images-staging', pk['file'])
            if os.path.exists(src):
                asset = f'cars/{country}-{s}.jpg'
                norm_photo(src, os.path.join(ASSETS, f'{country}-{s}.jpg'))
                m['image'] = asset; m['imageCredit'] = pk['credit']
                m['imageLicense'] = pk['license']; m['imagePage'] = pk['page']
                credits.append((country, m, 'Exterior', pk)); ext_n += 1
            else:
                print('MISSING staged exterior:', pk['file'])
        pk = int_map.get(key)
        if pk:
            src = os.path.join(ROOT, 'car-images-staging', pk['file'])
            if os.path.exists(src):
                asset = f'cars/{country}-{s}-interior.jpg'
                norm_photo(src, os.path.join(ASSETS, f'{country}-{s}-interior.jpg'))
                m['imageInterior'] = asset; m['imageInteriorCredit'] = pk['credit']
                m['imageInteriorLicense'] = pk['license']; m['imageInteriorPage'] = pk['page']
                credits.append((country, m, 'Interior', pk)); int_n += 1
            else:
                print('MISSING staged interior:', pk['file'])
    return ext_n, int_n

e1, i1 = wire(ca, 'canada')
e2, i2 = wire(ind, 'india')
print(f'canada: +{e1} exteriors, +{i1} interiors | india: +{e2} exteriors, +{i2} interiors')

with open(ca_path, 'w') as f: json.dump(ca, f, indent=1, ensure_ascii=False)
with open(in_path, 'w') as f: json.dump(ind, f, indent=1, ensure_ascii=False)

for cat, name in [(ca,'canada'),(ind,'india')]:
    ms = cat['models']
    print(name, len(ms), 'models,', sum(len(m['variants']) for m in ms), 'variants,',
          sum(1 for m in ms if m.get('image')), 'with exterior,',
          sum(1 for m in ms if m.get('imageInterior')), 'with interior')

with open(f'{ROOT}/wiring-credits.json','w') as f:
    json.dump([{'country':c,'manufacturer':m['manufacturer'],'model':m['model'],'kind':k,
                'credit':pk['credit'],'license':pk['license'],'title':pk['title'],'page':pk['page']} for c,m,k,pk in credits], f, indent=1)
print('credits recorded:', len(credits))
