#!/usr/bin/env python3
"""Fetch freely-licensed photos for each catalogue model from Wikimedia Commons.

For every model: search Commons, keep only free-licence JPEGs (PD / CC0 /
CC BY / CC BY-SA), landscape, >=1200px wide. Download the top pick at 1024px
and record the top-5 candidates (title, licence, artist, page URL) so a wrong
pick can be swapped without re-searching.
"""
import json, os, subprocess, sys, urllib.parse

ROOT = os.path.dirname(os.path.abspath(__file__))
STAGE = os.path.join(ROOT, "car-images-staging")
os.makedirs(STAGE, exist_ok=True)

API = "https://commons.wikimedia.org/w/api.php"
UA = "AviksProCarExplorer/1.0 (image sourcing; contact via app)"

MODELS = [
    # (country, slug, [queries in order])
    ("india", "swift",        ["Suzuki Swift 2024", "Maruti Suzuki Swift"]),
    ("india", "baleno",       ["Maruti Suzuki Baleno 2022", "Suzuki Baleno"]),
    ("india", "brezza",       ["Maruti Suzuki Brezza 2022", "Suzuki Brezza"]),
    ("india", "grand-vitara", ["Suzuki Grand Vitara 2022", "Maruti Suzuki Grand Vitara"]),
    ("india", "creta",        ["Hyundai Creta 2024", "Hyundai Creta"]),
    ("india", "venue",        ["Hyundai Venue 2022", "Hyundai Venue"]),
    ("india", "i20",          ["Hyundai i20 2023", "Hyundai i20"]),
    ("india", "nexon",        ["Tata Nexon 2023", "Tata Nexon"]),
    ("india", "punch",        ["Tata Punch", "Tata Punch SUV"]),
    ("india", "harrier",      ["Tata Harrier 2023", "Tata Harrier"]),
    ("india", "nexon-ev",     ["Tata Nexon EV 2023", "Tata Nexon.ev"]),
    ("india", "scorpio-n",    ["Mahindra Scorpio-N", "Mahindra Scorpio N"]),
    ("india", "thar",         ["Mahindra Thar 2020", "Mahindra Thar"]),
    ("india", "xuv700",       ["Mahindra XUV700", "Mahindra XUV 700"]),
    ("india", "seltos",       ["Kia Seltos 2023", "Kia Seltos"]),
    ("india", "sonet",        ["Kia Sonet 2024", "Kia Sonet"]),
    ("india", "innova-hycross", ["Toyota Innova Zenix", "Toyota Innova HyCross"]),
    ("india", "fortuner",     ["Toyota Fortuner 2021", "Toyota Fortuner"]),
    ("india", "elevate",      ["Honda Elevate", "Honda WR-V 2023"]),
    ("india", "hector",       ["MG Hector 2023", "MG Hector"]),
    ("canada", "corolla",     ["Toyota Corolla 2023 sedan", "Toyota Corolla E210"]),
    ("canada", "rav4",        ["Toyota RAV4 2023", "Toyota RAV4 XA50"]),
    ("canada", "camry",       ["Toyota Camry 2025", "Toyota Camry XV80"]),
    ("canada", "civic",       ["Honda Civic 2025 sedan", "Honda Civic eleventh generation"]),
    ("canada", "cr-v",        ["Honda CR-V 2023", "Honda CR-V sixth generation"]),
    ("canada", "accord",      ["Honda Accord 2023", "Honda Accord eleventh generation"]),
    ("canada", "elantra",     ["Hyundai Elantra 2024", "Hyundai Elantra CN7"]),
    ("canada", "kona",        ["Hyundai Kona 2024", "Hyundai Kona SX2"]),
    ("canada", "tucson",      ["Hyundai Tucson 2025", "Hyundai Tucson NX4"]),
    ("canada", "ioniq-5",     ["Hyundai Ioniq 5 2024", "Hyundai Ioniq 5"]),
    ("canada", "k4",          ["Kia K4 2025", "Kia K4"]),
    ("canada", "sportage",    ["Kia Sportage 2023", "Kia Sportage NQ5"]),
    ("canada", "ev6",         ["Kia EV6 2023", "Kia EV6"]),
    ("canada", "mazda3",      ["Mazda3 2023 sedan", "Mazda3 BP"]),
    ("canada", "cx-5",        ["Mazda CX-5 2023", "Mazda CX-5 KF"]),
    ("canada", "f-150",       ["Ford F-150 2024", "Ford F-Series fourteenth generation"]),
    ("canada", "maverick",    ["Ford Maverick 2022 pickup", "Ford Maverick P758"]),
    ("canada", "crosstrek",   ["Subaru Crosstrek 2024", "Subaru Crosstrek GU"]),
    ("canada", "model-3",     ["Tesla Model 3 Highland", "Tesla Model 3 2024"]),
    ("canada", "model-y",     ["Tesla Model Y Juniper", "Tesla Model Y 2025"]),
    ("canada", "tiguan",      ["Volkswagen Tiguan 2025", "Volkswagen Tiguan Mk3"]),
    ("canada", "rogue",       ["Nissan Rogue 2024", "Nissan Rogue T33"]),
]

FREE_PREFIXES = ("public domain", "cc0", "cc by", "cc-by")
BAD = ("nc", "nd")  # non-commercial / no-derivatives markers in short names


def curl_json(url):
    out = subprocess.run(["curl", "-sL", "-A", UA, url],
                         capture_output=True, text=True, timeout=60)
    return json.loads(out.stdout)


def licence_ok(short):
    if not short:
        return False
    s = short.strip().lower()
    if any(b in s for b in BAD):
        return False
    return s.startswith(FREE_PREFIXES)


def strip_html(x):
    import re
    return re.sub(r"<[^>]+>", "", x or "").strip()


def search(query):
    q = urllib.parse.urlencode({
        "action": "query", "format": "json",
        "generator": "search", "gsrsearch": f"{query} filetype:bitmap",
        "gsrnamespace": 6, "gsrlimit": 12,
        "prop": "imageinfo",
        "iiprop": "url|size|mime|extmetadata", "iiurlwidth": 1024,
    })
    data = curl_json(f"{API}?{q}")
    pages = (data.get("query") or {}).get("pages") or {}
    cands = []
    for p in pages.values():
        ii = (p.get("imageinfo") or [{}])[0]
        if ii.get("mime") != "image/jpeg":
            continue
        w, h = ii.get("width", 0), ii.get("height", 0)
        if w < 1200 or w <= h:
            continue
        em = ii.get("extmetadata") or {}
        lic = strip_html((em.get("LicenseShortName") or {}).get("value"))
        if not licence_ok(lic):
            continue
        cands.append({
            "title": p.get("title"),
            "thumburl": ii.get("thumburl"),
            "pageurl": ii.get("descriptionurl"),
            "license": lic,
            "artist": strip_html((em.get("Artist") or {}).get("value")),
            "credit": strip_html((em.get("Credit") or {}).get("value")),
            "width": w, "height": h,
        })
    return cands


def score(cand, query):
    t = cand["title"].lower()
    s = 0
    for word in query.lower().split():
        if word in t:
            s += 2
    if "front" in t or "frontansicht" in t:
        s += 1
    for bad in ("rear", "heck", "interior", "dashboard", "wheel", "logo",
                "engine", "detail", "cockpit"):
        if bad in t:
            s -= 3
    return s


def main():
    only = sys.argv[1:] or None
    meta = {}
    for cc, slug, queries in MODELS:
        key = f"{cc}-{slug}"
        if only and key not in only and slug not in only:
            continue
        picked, all_cands = None, []
        for q in queries:
            cands = search(q)
            cands.sort(key=lambda c: -score(c, q))
            for c in cands:
                if c["title"] not in [a["title"] for a in all_cands]:
                    all_cands.append(c)
            if cands:
                picked = cands[0]
                break
        entry = {"country": cc, "slug": slug, "candidates": all_cands[:6],
                 "picked": picked}
        meta[key] = entry
        if picked:
            dest = os.path.join(STAGE, f"{key}.jpg")
            r = subprocess.run(["curl", "-sL", "-A", UA, "-o", dest,
                                picked["thumburl"]], timeout=120)
            ok = r.returncode == 0 and os.path.getsize(dest) > 20000
            print(f"{key}: {'OK ' if ok else 'DL-FAIL'} {picked['title']} "
                  f"[{picked['license']}] {picked['width']}x{picked['height']}")
        else:
            print(f"{key}: NO CANDIDATE")
    with open(os.path.join(STAGE, "candidates.json"), "w") as f:
        json.dump(meta, f, indent=1)


if __name__ == "__main__":
    main()
