import json, subprocess, urllib.parse, sys

FREE = ("CC0", "CC BY", "CC BY-SA", "Public domain", "PD")

def commons_search(term, limit=12):
    params = {
        "action": "query", "format": "json",
        "generator": "search", "gsrsearch": term, "gsrnamespace": "6",
        "gsrlimit": str(limit),
        "prop": "imageinfo", "iiprop": "url|extmetadata", "iiurlwidth": "1024",
    }
    url = "https://commons.wikimedia.org/w/api.php?" + urllib.parse.urlencode(params)
    out = subprocess.run(["curl", "-s", "-m", "40", "-A", "CarExplorerResearch/1.0", url],
                         capture_output=True, text=True).stdout
    try:
        data = json.loads(out)
    except Exception:
        return []
    pages = (data.get("query") or {}).get("pages", {})
    results = []
    for p in pages.values():
        ii = (p.get("imageinfo") or [{}])[0]
        em = ii.get("extmetadata") or {}
        lic = ((em.get("LicenseShortName") or {}).get("value") or "")
        artist = ((em.get("Artist") or {}).get("value") or "")
        # strip html from artist
        import re
        artist = re.sub(r"<[^>]+>", "", artist).strip()
        results.append({
            "title": p.get("title"),
            "page": ii.get("descriptionurl"),
            "thumb": ii.get("thumburl"),
            "license": lic,
            "author": artist,
        })
    return results

models = [l.strip().split("|") for l in open("models.txt") if l.strip()]
out = {}
for name, term in models:
    ext = commons_search(f"{term} intitle:{term.split()[-1]}", 15)
    # fallback plain search
    if not ext:
        ext = commons_search(term, 15)
    interior = commons_search(f"{term} interior", 10)
    out[name] = {"exterior_candidates": ext, "interior_candidates": interior}
    print(name, "ext:", len(ext), "int:", len(interior), file=sys.stderr)
json.dump(out, open("photos/commons-raw.json", "w"), indent=1)
print("done")
