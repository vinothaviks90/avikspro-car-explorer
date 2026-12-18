import json, subprocess, urllib.parse, re, sys
def commons_search(term, limit=12):
    params = {"action":"query","format":"json","generator":"search","gsrsearch":term,
              "gsrnamespace":"6","gsrlimit":str(limit),"prop":"imageinfo",
              "iiprop":"url|extmetadata","iiurlwidth":"1024"}
    url = "https://commons.wikimedia.org/w/api.php?" + urllib.parse.urlencode(params)
    out = subprocess.run(["curl","-s","-m","40","-A","CarExplorerResearch/1.0",url],capture_output=True,text=True).stdout
    try: data=json.loads(out)
    except Exception: return []
    res=[]
    for p in (data.get("query") or {}).get("pages",{}).values():
        ii=(p.get("imageinfo") or [{}])[0]; em=ii.get("extmetadata") or {}
        artist=re.sub(r"<[^>]+>","",((em.get("Artist") or {}).get("value") or "")).strip()
        res.append({"title":p.get("title"),"page":ii.get("descriptionurl"),"thumb":ii.get("thumburl"),
                    "license":((em.get("LicenseShortName") or {}).get("value") or ""),"author":artist})
    return res
queries = {
 "FiveSeries_int": "BMW G60 5 Series interior",
 "X5_ext": "BMW G05 X5",
 "CT5_int": "Cadillac CT5 interior",
 "XT5_ext": "Cadillac XT5 2020",
 "XT5_int": "Cadillac XT5 2017 interior",
 "Optiq_int": "Cadillac Optiq interior",
 "IS_int": "Lexus IS 2021 interior",
 "NX_int": "Lexus NX 2022 interior",
 "TX_int": "Lexus TX interior",
 "RZ_int": "Lexus RZ interior",
 "GX_ext": "Lexus GX 550 2024",
 "CLA_ext": "Mercedes-Benz CLA C174",
 "CLA_int": "Mercedes-Benz CLA 2026 interior electric",
 "EClass_ext": "Mercedes-Benz W214 E-Class",
 "Cayenne_int": "Porsche Cayenne 2024 interior",
 "Nine11_ext": "Porsche 992 Carrera",
 "Nine11_int": "Porsche 992 interior",
 "MDX_int2": "Acura MDX 2022 interior cockpit",
}
out={}
for k,q in queries.items():
    out[k]=commons_search(q,12); print(k,len(out[k]),file=sys.stderr)
json.dump(out,open("photos/commons-raw3.json","w"),indent=1)
for k,v in out.items():
    print('###',k)
    for c in v[:8]: print(' ',c['license'],'|',c['title'][:90])
