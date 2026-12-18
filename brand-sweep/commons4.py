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
 "FiveSeries_int2": "BMW i5 interior",
 "CT5_int2": "Cadillac CT5 dashboard",
 "XT5_int2": "Cadillac XT5 cockpit interior view",
 "Optiq_int2": "Cadillac Optiq dashboard interior",
 "IS_int2": "Lexus IS 350 interior dashboard",
 "TX_int2": "Lexus TX 500h interior seats",
 "CLA_int2": "Mercedes-Benz CLA C174 cockpit",
 "Cayenne_int2": "Porsche Cayenne PO536 cockpit",
 "Nine11_int2": "Porsche 992 Carrera cockpit dashboard",
 "RZ_int2": "Lexus RZ 450e interior dashboard",
 "EClass_int2": "Mercedes-Benz W214 interior",
}
out={}
for k,q in queries.items():
    out[k]=commons_search(q,12); print(k,len(out[k]),file=sys.stderr)
json.dump(out,open("photos/commons-raw4.json","w"),indent=1)
for k,v in out.items():
    print('###',k)
    for c in v[:8]: print(' ',c['license'],'|',c['title'][:90])
