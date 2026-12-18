#!/usr/bin/env python3
"""Replace 3 wrong/weak India photos found in the contact-sheet check:
- Land Rover Discovery: photo was a 1990s Discovery, need current L462 (2017+).
- Mahindra Bolero: photo was a Bolero Camper pickup, need the Bolero SUV.
- Mercedes-Benz GLE: aerial parking shot, replace if a clear GLE photo exists.
Lists Commons candidates; downloads only files whose names match the ask."""
import json, subprocess, sys, os
import wire_sweep as W

PROJ = '/home/hatch/workspace/AviksProCarExplorer'

def search(term, n=12):
    api = ('https://commons.wikimedia.org/w/api.php?action=query&format=json'
           '&generator=search&gsrnamespace=6&gsrlimit=' + str(n) +
           '&prop=imageinfo&iiprop=url%7Cextmetadata&iiurlwidth=1024&gsrsearch='
           + subprocess.run(['python3', '-c',
                             'import urllib.parse,sys;print(urllib.parse.quote(sys.argv[1]))',
                             term], capture_output=True, text=True).stdout.strip())
    out = subprocess.run(['curl', '-sL', '--max-time', '40', api],
                         capture_output=True).stdout
    d = json.loads(out)
    res = []
    for p in (d.get('query', {}).get('pages', {}) or {}).values():
        ii = (p.get('imageinfo') or [{}])[0]
        lic = ((ii.get('extmetadata') or {}).get('LicenseShortName') or {}).get('value', '')
        art = ((ii.get('extmetadata') or {}).get('Artist') or {}).get('value', '')
        res.append({'title': p.get('title'), 'thumb': ii.get('thumburl'),
                    'license': lic, 'artist': art[:60], 'page': ii.get('descriptionurl')})
    return res

if __name__ == '__main__':
    for term in sys.argv[1:]:
        print('##', term)
        for r in search(term):
            print(' ', r['title'], '|', r['license'], '|', r['thumb'])
