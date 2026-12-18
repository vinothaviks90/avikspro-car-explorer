#!/usr/bin/env python3
"""Round 3: more manual picks + Wikipedia lead-image fallback for the models
Commons search could not surface (Harrier, Scorpio-N, Punch, Nexon EV)."""
import json, os, subprocess, sys, urllib.parse
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fetch_car_images import STAGE, UA, licence_ok, strip_html

META_PATH = os.path.join(STAGE, "candidates.json")
meta = json.load(open(META_PATH))


def download(key, cand):
    dest = os.path.join(STAGE, f"{key}.jpg")
    r = subprocess.run(["curl", "-sL", "-A", UA, "-o", dest, cand["thumburl"]],
                       timeout=120)
    ok = r.returncode == 0 and os.path.getsize(dest) > 20000
    print(f"{key}: {'OK ' if ok else 'DL-FAIL'} {cand['title']} [{cand['license']}]")
    return ok


def apply_pick(key, idx):
    cand = meta[key]["candidates"][idx]
    meta[key]["picked"] = cand
    download(key, cand)


apply_pick("india-i20", 2)       # i20 BC3 Facelift 2023
apply_pick("canada-corolla", 4)  # 2024 Corolla LE
apply_pick("india-brezza", 4)    # 'Maruti Suzuki Brezza - front' (check visually)
apply_pick("india-harrier", 0)   # Bangalore auto show shot (check visually)

# --- Wikipedia lead images -------------------------------------------------
WIKI = {
    "india-harrier-wiki": "Tata Harrier",
    "india-scorpio-n": "Mahindra Scorpio-N",
    "india-punch": "Tata Punch",
    "india-nexon-ev": "Tata Nexon.ev",
    "india-brezza-wiki": "Maruti Suzuki Brezza",
}
for key, article in WIKI.items():
    q = urllib.parse.urlencode({
        "action": "query", "format": "json", "prop": "pageimages|imageinfo",
        "piprop": "name", "titles": article, "redirects": 1,
    })
    data = json.loads(subprocess.run(
        ["curl", "-sL", "-A", UA,
         f"https://en.wikipedia.org/w/api.php?{q}"],
        capture_output=True, text=True, timeout=60).stdout)
    pages = (data.get("query") or {}).get("pages") or {}
    fname = None
    for p in pages.values():
        fname = (p.get("pageimage"))
    if not fname:
        print(f"{key}: no wiki pageimage for {article}")
        continue
    q2 = urllib.parse.urlencode({
        "action": "query", "format": "json", "prop": "imageinfo",
        "iiprop": "url|size|mime|extmetadata", "iiurlwidth": 1024,
        "titles": f"File:{fname}",
    })
    data2 = json.loads(subprocess.run(
        ["curl", "-sL", "-A", UA,
         f"https://commons.wikimedia.org/w/api.php?{q2}"],
        capture_output=True, text=True, timeout=60).stdout)
    pages2 = (data2.get("query") or {}).get("pages") or {}
    for p in pages2.values():
        ii = (p.get("imageinfo") or [{}])[0]
        em = ii.get("extmetadata") or {}
        lic = strip_html((em.get("LicenseShortName") or {}).get("value"))
        cand = {"title": p.get("title"), "thumburl": ii.get("thumburl"),
                "pageurl": ii.get("descriptionurl"), "license": lic,
                "artist": strip_html((em.get("Artist") or {}).get("value")),
                "credit": "", "width": ii.get("width", 0),
                "height": ii.get("height", 0)}
        print(f"{key}: wiki lead for {article}: {cand['title']} "
              f"[{lic}] {cand['width']}x{cand['height']} "
              f"mime={ii.get('mime')} licence_ok={licence_ok(lic)}")
        base = key.replace("-wiki", "")
        meta.setdefault(base, {"country": "india", "slug": base,
                               "candidates": [], "picked": None})
        meta[base].setdefault("wiki_candidate", cand)

json.dump(meta, open(META_PATH, "w"), indent=1)
