import json, subprocess, urllib.parse, re, sys
def commons_search(term, limit=15):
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
 "CT5_int3": "intitle:CT5 intitle:interior",
 "XT5_int3": "intitle:XT5 intitle:interior",
 "Optiq_int3": "intitle:Optiq",
 "TX_int3": "intitle:TX intitle:interior Lexus",
 "CLA_int3": "intitle:CLA intitle:interior",
 "Cayenne_int3": "intitle:Cayenne intitle:interior",
 "Nine11_int3": "intitle:992 intitle:interior",
 "RZ_int3": "intitle:RZ intitle:interior",
 "Five_int3": "intitle:G60 intitle:interior",
 "TX_int4": "\"Lexus TX\" interior",
}
out={}
for k,q in queries.items():
    out[k]=commons_search(q,15); print(k,len(out[k]),file=sys.stderr)
json.dump(out,open("photos/commons-raw5.json","w"),indent=1)
for k,v in out.items():
    print('###',k)
    for c in v[:10]: print(' ',c['license'],'|',c['title'][:95])
