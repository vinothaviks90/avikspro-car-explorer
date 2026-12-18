import json, re, glob

# index all commons candidates by title
index = {}
for f in sorted(glob.glob("photos/commons-raw*.json")):
    d = json.load(open(f))
    def add(c):
        if isinstance(c, dict) and c.get("title"):
            index[c["title"]] = c
    if isinstance(d, dict):
        for v in d.values():
            if isinstance(v, dict):
                for lst in v.values():
                    if isinstance(lst, list):
                        for c in lst: add(c)
            elif isinstance(v, list):
                for c in v: add(c)
print("indexed titles:", len(index))

sel = json.load(open("photos/selections.json"))

def thumb1024(u):
    if not u: return None
    u = u.split("?")[0]
    u = re.sub(r"/(1280|800|640)px-", "/1024px-", u)
    return u

models = []
for f in ["frag-acura-audi.json","frag-bmw-cadillac.json","frag-lexus.json","frag-mercedes.json","frag-porsche-volvo-tesla.json"]:
    models += json.load(open(f))
print("fragment models:", len(models))

missing = []
for m in models:
    key = f"{m['manufacturer']} {m['model']}"
    s = sel.get(key)
    if s is None:
        missing.append(("NO-SELECTION", key)); continue
    for kind, fields in (("ext", ("image","imageCredit","imageLicense","imagePage")),
                         ("int", ("interiorImage","interiorCredit","interiorLicense","interiorPage"))):
        title = s.get(kind)
        if title is None:
            m[fields[0]] = None; m[fields[1]] = None; m[fields[2]] = None; m[fields[3]] = None
            continue
        c = index.get(title)
        if c is None:
            missing.append(("NOT-IN-INDEX", key, kind, title)); continue
        m[fields[0]] = thumb1024(c["thumb"])
        m[fields[1]] = c["author"] or None
        m[fields[2]] = c["license"] or None
        m[fields[3]] = c["page"]

# order per assignment list
order = ["Acura MDX","Acura ADX","Audi A3","Audi A5","Audi Q3","Audi Q7","Audi Q8",
"BMW 5 Series","BMW X1","BMW X5","BMW X7","BMW iX",
"Cadillac CT5","Cadillac XT5","Cadillac Lyriq","Cadillac Optiq",
"Lexus IS","Lexus NX","Lexus TX","Lexus UX","Lexus RZ","Lexus GX",
"Mercedes-Benz CLA","Mercedes-Benz GLA","Mercedes-Benz GLB","Mercedes-Benz GLE","Mercedes-Benz E-Class",
"Porsche Cayenne","Porsche Taycan","Porsche 911","Tesla Cybertruck",
"Volvo XC40","Volvo XC90","Volvo EX30"]
by = {f"{m['manufacturer']} {m['model']}": m for m in models}
models = [by[k] for k in order if k in by]
extra = [k for k in by if k not in order]
if extra: print("EXTRA:", extra)
json.dump(models, open("can-canada-premium.json","w"), indent=1, ensure_ascii=False)
print("wrote", len(models), "models")
print("problems:", missing)
