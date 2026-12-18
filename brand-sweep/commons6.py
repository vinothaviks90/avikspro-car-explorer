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
 "Nine11_int4": "Porsche 911 992 dashboard steering wheel",
 "Cayenne_int4": "Porsche Cayenne 2024 dashboard steering wheel",
 "CT5_int4": "Cadillac CT5-V steering wheel",
}
out={}
for k,q in queries.items():
    out[k]=commons_search(q,12); print(k,len(out[k]),file=sys.stderr)
json.dump(out,open("photos/commons-raw6.json","w"),indent=1)
for k,v in out.items():
    print('###',k)
    for c in v[:10]: print(' ',c['license'],'|',c['title'][:95])
