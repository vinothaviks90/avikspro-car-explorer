#!/usr/bin/env python3
"""Round 2: apply manual candidate picks + targeted re-searches for models
whose first-round pick was the wrong generation/car."""
import json, os, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fetch_car_images import search, STAGE, UA

META_PATH = os.path.join(STAGE, "candidates.json")
meta = json.load(open(META_PATH))

# picks from round-1 candidate lists: key -> candidate index
PICKS = {
    "canada-rav4": 3,       # 23 Toyota RAV4 Prime XSE (XA50 gen)
    "canada-elantra": 1,    # 2024 Elantra N Line
    "canada-rogue": 2,      # 2024 Rogue SV
    "canada-tiguan": 2,     # Tiguan III (North America)
    "canada-crosstrek": 5,  # Crosstrek Sport 2024
    "canada-mazda3": 5,     # MAZDA3 SEDAN (BP)
    "india-venue": 5,       # 2022 Venue front right
    "india-thar": 5,        # Thar Red Rage (2020 gen)
}

# fresh targeted searches: key -> [queries]
RESEARCH = {
    "india-brezza":   ["2022 Maruti Suzuki Brezza ZXi", "Maruti Brezza 2023", "New Brezza 2022"],
    "india-harrier":  ["Tata Harrier SUV 2019", "Tata Harrier 2024 facelift", "Harrier Tata Motors"],
    "india-nexon-ev": ["Tata Nexon.ev", "Tata Nexon EV Max", "Nexon EV 2024"],
    "india-scorpio-n": ["Scorpio-N Mahindra 2022", "Mahindra Scorpio-N Z8", "Scorpio N 2023 SUV"],
    "india-punch":    ["Tata Punch Accomplished", "Tata Punch petrol", "Punch Tata Motors SUV"],
    "india-i20":      ["Hyundai i20 BC3", "Hyundai i20 2021 hatchback", "i20 Asta"],
    "canada-corolla": ["Toyota Corolla E210 sedan 2023", "Corolla Altis 2024", "Toyota Corolla LE 2023"],
}


def download(key, cand):
    dest = os.path.join(STAGE, f"{key}.jpg")
    r = subprocess.run(["curl", "-sL", "-A", UA, "-o", dest, cand["thumburl"]],
                       timeout=120)
    ok = r.returncode == 0 and os.path.getsize(dest) > 20000
    print(f"{key}: {'OK ' if ok else 'DL-FAIL'} {cand['title']} [{cand['license']}]")
    return ok


for key, idx in PICKS.items():
    cand = meta[key]["candidates"][idx]
    meta[key]["picked"] = cand
    download(key, cand)

for key, queries in RESEARCH.items():
    cands = []
    for q in queries:
        for c in search(q):
            if c["title"] not in [a["title"] for a in cands]:
                cands.append(c)
        if len(cands) >= 6:
            break
    meta[key]["candidates"] = cands[:8]
    print(f"== {key}: {len(cands)} candidates")
    for i, c in enumerate(cands[:8]):
        print("   ", i, c["title"])

json.dump(meta, open(META_PATH, "w"), indent=1)
