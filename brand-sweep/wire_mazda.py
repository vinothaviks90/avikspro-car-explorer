#!/usr/bin/env python3
"""Wire the 4 researched Mazda Canada models into assets/data/canada.json.
Data: mazda-research/mazda-canada-gap.md (Mazda Canada press releases + spec PDFs,
opened and read 2026-11-14). Photos: Wikimedia Commons, free licences only."""
import json, subprocess, sys
from PIL import Image
import io, os

PROJ = '/home/hatch/workspace/AviksProCarExplorer'
IMG_DIR = f'{PROJ}/assets/images/cars'
os.makedirs(IMG_DIR, exist_ok=True)

PHOTOS = {
    # slug: (thumb_url, credit, license, page, interior?)
    'canada-cx-70': ('https://thumb.wikimedia.org/wikipedia/commons/thumb/2/2c/Mazda_CX-70_3.3_Turbo_S_Premium.jpg/1280px-Mazda_CX-70_3.3_Turbo_S_Premium.jpg', 'TTTNIS', 'CC0', 'https://commons.wikimedia.org/wiki/File:Mazda_CX-70_3.3_Turbo_S_Premium.jpg'),
    'canada-cx-70-interior': ('https://thumb.wikimedia.org/wikipedia/commons/thumb/7/7b/MazdaCX-70Interior.jpg/1280px-MazdaCX-70Interior.jpg', 'Pixelatedfacealex', 'CC BY 4.0', 'https://commons.wikimedia.org/wiki/File:MazdaCX-70Interior.jpg'),
    'canada-cx-30': ('https://thumb.wikimedia.org/wikipedia/commons/thumb/d/dc/Mazda_CX-30_IMG_3760.jpg/1280px-Mazda_CX-30_IMG_3760.jpg', 'Alexander Migl', 'CC BY-SA 4.0', 'https://commons.wikimedia.org/wiki/File:Mazda_CX-30_IMG_3760.jpg'),
    'canada-cx-30-interior': ('https://thumb.wikimedia.org/wikipedia/commons/thumb/0/0b/2019_Mazda_CX-30_Interior.jpg/1280px-2019_Mazda_CX-30_Interior.jpg', 'Vauxford', 'CC BY-SA 4.0', 'https://commons.wikimedia.org/wiki/File:2019_Mazda_CX-30_Interior.jpg'),
    'canada-cx-50': ('https://thumb.wikimedia.org/wikipedia/commons/thumb/4/4b/2023_Mazda_CX-50_GT_in_Zircon_Sand_Metallic%2C_Front_Left%2C_06-18-2022.jpg/1280px-2023_Mazda_CX-50_GT_in_Zircon_Sand_Metallic%2C_Front_Left%2C_06-18-2022.jpg', 'Elise240SX', 'CC BY-SA 4.0', 'https://commons.wikimedia.org/wiki/File:2023_Mazda_CX-50_GT_in_Zircon_Sand_Metallic,_Front_Left,_06-18-2022.jpg'),
    'canada-mx-5': ('https://thumb.wikimedia.org/wikipedia/commons/thumb/b/b7/Mazda_MX-5_%28ND%29_1X7A7471.jpg/1280px-Mazda_MX-5_%28ND%29_1X7A7471.jpg', 'Alexander-93', 'CC BY-SA 4.0', 'https://commons.wikimedia.org/wiki/File:Mazda_MX-5_(ND)_1X7A7471.jpg'),
    'canada-mx-5-interior': ('https://thumb.wikimedia.org/wikipedia/commons/thumb/8/83/2017_Mazda_MX-5_RF_Interior.jpg/1280px-2017_Mazda_MX-5_RF_Interior.jpg', 'Vauxford', 'CC BY-SA 4.0', 'https://commons.wikimedia.org/wiki/File:2017_Mazda_MX-5_RF_Interior.jpg'),
}

def fetch(slug):
    url = PHOTOS[slug][0]
    raw = subprocess.run(['curl', '-sL', '--max-time', '60', url],
                         capture_output=True).stdout
    im = Image.open(io.BytesIO(raw)).convert('RGB')
    if max(im.size) > 1024:
        im.thumbnail((1024, 1024))
    out = f'{IMG_DIR}/{slug}.jpg'
    im.save(out, 'JPEG', quality=80)
    print(slug, im.size, os.path.getsize(out))

for slug in PHOTOS:
    fetch(slug)

def V(name, price, engine, fuel, trans, econ):
    return {'name': name, 'price': price, 'priceType': 'msrp', 'engine': engine,
            'fuel': fuel, 'transmission': trans, 'fuelEconomyL100km': econ}

def base(manufacturer, model, year, status, body, seats, fuels, trans, dt, overview,
         specs, features, variants, note, src_name, src_url, freight):
    return {
        'manufacturer': manufacturer, 'model': model, 'year': year, 'status': status,
        'bodyType': body, 'seating': seats, 'fuelTypes': fuels, 'transmissions': trans,
        'driveTrain': dt, 'overview': overview, 'keySpecs': specs, 'features': features,
        'variants': variants, 'priceNote': note, 'priceVerifiedDate': '2026-11-14',
        'sourceName': src_name, 'sourceUrl': src_url, 'freightPdi': freight,
        'colors': [], 'colorsSourceName': '', 'colorsSourceUrl': '',
        'addedDate': '2026-11-14',
    }

def photo(e, slug, interior_slug=None):
    _, credit, lic, page = PHOTOS[slug]
    e['image'] = f'cars/{slug}.jpg'; e['imageCredit'] = credit
    e['imageLicense'] = lic; e['imagePage'] = page
    if interior_slug:
        _, c2, l2, p2 = PHOTOS[interior_slug]
        e['imageInterior'] = f'cars/{interior_slug}.jpg'
        e['imageInteriorCredit'] = c2; e['imageInteriorLicense'] = l2
        e['imageInteriorPage'] = p2
    return e

models = []

mhev = '3.3L e-Skyactiv G MHEV'; mhev_hi = '3.3L e-Skyactiv G MHEV (high output)'
phev = '2.5L e-Skyactiv PHEV'
e = base('Mazda', 'CX-70', 2026, 'current', 'SUV', 5, ['Hybrid', 'Plug-in Hybrid'],
         ['Automatic'], 'AWD',
         "Mazda's two-row midsize SUV on the CX-90 platform, with a 3.3L turbocharged inline-six mild hybrid or a 2.5L plug-in hybrid (up to 51 km electric range), standard i-Activ all-wheel drive and a 2,268 kg towing capacity.",
         {'engine': '3.3L e-Skyactiv G turbocharged inline-6 with M Hybrid Boost / 2.5L e-Skyactiv PHEV',
          'power': '280 hp (340 hp high output; PHEV 323 hp)', 'torque': '332 lb-ft (369 lb-ft high output/PHEV)',
          'safetyRating': None, 'fuelEconomyL100km': 9.3, 'cargoL': 1131, 'groundClearanceMm': 204},
         ['i-Activ AWD', '12.3-inch centre display with wireless Apple CarPlay / Android Auto',
          'i-Activsense safety suite', 'Kinematic Posture Control', 'Hands-free power liftgate'],
         [V('GS-L', 49750, mhev, 'Hybrid', 'Automatic', 9.3),
          V('GT', 54350, mhev, 'Hybrid', 'Automatic', 9.3),
          V('GT-P', 58300, mhev_hi, 'Hybrid', 'Automatic', 9.5),
          V('Signature', 62300, mhev_hi, 'Hybrid', 'Automatic', 9.5),
          V('GS SC (PHEV)', 52750, phev, 'Plug-in Hybrid', 'Automatic', 9.0),
          V('GS-L SC (PHEV)', 56750, phev, 'Plug-in Hybrid', 'Automatic', 9.0),
          V('GT (PHEV)', 61350, phev, 'Plug-in Hybrid', 'Automatic', 9.2),
          V('Signature (PHEV)', 68300, phev, 'Plug-in Hybrid', 'Automatic', 9.2)],
         'Base MSRP before freight/PDI and taxes, as listed on source',
         'Mazda Canada', 'https://en.media.mazda.ca/2025-12-09-2026-Mazda-CX-70-Pricing-and-Packaging', 2195)
models.append(photo(e, 'canada-cx-70', 'canada-cx-70-interior'))

na25 = 'Skyactiv-G 2.5L'; t25 = 'Skyactiv-G 2.5L Turbo'
e = base('Mazda', 'CX-30', 2026, 'current', 'SUV', 5, ['Gasoline'], ['Automatic'], 'AWD',
         "Mazda's subcompact crossover with standard i-Activ all-wheel drive, a 2.5L engine and an available 250 hp turbo version.",
         {'engine': 'Skyactiv-G 2.5L 4-cylinder / 2.5L Turbo', 'power': '186 hp (250 hp Turbo)',
          'torque': '186 lb-ft (320 lb-ft Turbo)', 'safetyRating': None,
          'fuelEconomyL100km': 8.7, 'cargoL': 572, 'groundClearanceMm': 203},
         ['Standard i-Activ AWD', 'i-Activsense safety suite', '10.25-inch display (GS and up)',
          'G-Vectoring Control Plus', 'Bose 12-speaker audio (GT Kuro Turbo)'],
         [V('GX', 29300, na25, 'Gasoline', 'Automatic', 8.7),
          V('GS', 32200, na25, 'Gasoline', 'Automatic', 8.7),
          V('GS Kuro', 34400, na25, 'Gasoline', 'Automatic', 8.7),
          V('GT', 38200, na25, 'Gasoline', 'Automatic', 8.7),
          V('GT Turbo', 40600, t25, 'Gasoline', 'Automatic', 9.3),
          V('GT Kuro (Turbo)', 41350, t25, 'Gasoline', 'Automatic', 9.3)],
         'Base MSRP before freight/PDI and taxes, as listed on source',
         'Mazda Canada', 'https://en.media.mazda.ca/2025-12-02-2026-Mazda-CX-30-Pricing-and-Packaging', 2095)
models.append(photo(e, 'canada-cx-30', 'canada-cx-30-interior'))

hyb = '2.5L Hybrid'
e = base('Mazda', 'CX-50', 2025, 'discontinued', 'SUV', 5, ['Gasoline', 'Hybrid'],
         ['Automatic'], 'AWD',
         "Mazda's rugged compact crossover. Shipments to Canada were paused in May 2025 and Mazda Canada lists the 2025 CX-50 as sold out / limited inventory, so remaining dealer stock only; prices are the last Canadian (2025) figures.",
         {'engine': 'Skyactiv-G 2.5L 4-cylinder / 2.5L Turbo / 2.5L Hybrid', 'power': '187 hp (256 hp Turbo; 219 hp Hybrid)',
          'torque': '185 lb-ft (320 lb-ft Turbo)', 'safetyRating': None,
          'fuelEconomyL100km': 8.9, 'cargoL': 889, 'groundClearanceMm': 210},
         ['Standard i-Activ AWD with Mi-Drive', '10.25-inch display with wireless Apple CarPlay / Android Auto',
          'Power-sliding panoramic moonroof', 'Alexa Built-in', 'Towing up to 1,588 kg (Turbo)'],
         [V('GS-L', 39950, na25, 'Gasoline', 'Automatic', 8.9),
          V('GT', 45350, na25, 'Gasoline', 'Automatic', 8.9),
          V('Hybrid GS-L', 42950, hyb, 'Hybrid', 'Automatic', 6.2),
          V('Hybrid Kuro', 44850, hyb, 'Hybrid', 'Automatic', 6.2),
          V('Hybrid GT', 48350, hyb, 'Hybrid', 'Automatic', 6.2),
          V('GT Turbo', 47850, t25, 'Gasoline', 'Automatic', 9.4),
          V('Meridian Edition', 50350, t25, 'Gasoline', 'Automatic', 9.4),
          V('Meridian Edition Apex Package', 51750, t25, 'Gasoline', 'Automatic', 9.4)],
         'Base MSRP before freight/PDI and taxes, as listed on source (2025 model year — last sold in Canada)',
         'Mazda Canada', 'https://en.media.mazda.ca/2024-07-09-2025-Mazda-CX-50-Pricing-and-Packaging', 2095)
models.append(photo(e, 'canada-cx-50'))

mx = 'Skyactiv-G 2.0L'
e = base('Mazda', 'MX-5', 2026, 'current', 'Convertible', 2, ['Gasoline'],
         ['Manual', 'Automatic'], 'RWD',
         "Mazda's lightweight two-seat roadster, as a soft-top convertible or the RF retractable fastback. A 6-speed manual is standard; an automatic is a no-cost option on GS-P and GT.",
         {'engine': 'Skyactiv-G 2.0L 4-cylinder', 'power': '181 hp', 'torque': '151 lb-ft',
          'safetyRating': None, 'fuelEconomyL100km': 8.1, 'cargoL': 127, 'groundClearanceMm': 147},
         ['8.8-inch infotainment display', 'Standard 6-speed manual',
          'Bilstein dampers + limited-slip differential (GS-P manual)',
          'Bose 9-speaker audio with headrest speakers (GS-P and up)', 'i-Activsense safety suite'],
         [V('GS — Soft Top', 35700, mx, 'Gasoline', 'Manual', 8.1),
          V('GS-P — Soft Top', 39700, mx, 'Gasoline', 'Manual', 8.1),
          V('GS-P — RF', 42700, mx, 'Gasoline', 'Manual', 8.1),
          V('GS-P Sport Package — Soft Top', 44100, mx, 'Gasoline', 'Manual', 8.1),
          V('GS-P Sport Package — RF', 47100, mx, 'Gasoline', 'Manual', 8.1),
          V('GT — Soft Top', 42800, mx, 'Gasoline', 'Manual', 8.1),
          V('GT — RF', 45800, mx, 'Gasoline', 'Manual', 8.1),
          V('RF GT Grand Sport Package', 49400, mx, 'Gasoline', 'Manual', 8.1)],
         'Base MSRP before freight/PDI and taxes, as listed on source. Automatic transmission is a no-cost option on GS-P and GT (combined 8.0 L/100 km).',
         'Mazda Canada', 'https://en.media.mazda.ca/2026-01-27-2026-Mazda-MX-5-Pricing-and-Packaging', 2095)
models.append(photo(e, 'canada-mx-5', 'canada-mx-5-interior'))

path = f'{PROJ}/assets/data/canada.json'
d = json.load(open(path))
existing = {(m['manufacturer'], m['model']) for m in d['models']}
for m in models:
    assert (m['manufacturer'], m['model']) not in existing, m['model']
    d['models'].append(m)
json.dump(d, open(path, 'w'), indent=1)
print('Canada now:', len(d['models']), 'models,',
      sum(len(m['variants']) for m in d['models']), 'variants')
