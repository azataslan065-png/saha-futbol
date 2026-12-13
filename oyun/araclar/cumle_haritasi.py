# Ses Kaydı sayfasındaki (futbol-ligi/ses-kayit.html) cümle listesinden oyunun anlatım haritasını üretir:
#   varliklar/ses/cumleler.json = {"surum", "spiker": {id: [etiket]}, "yorumcu": {...}, "diyalog": [{"id", "tur", "s": [[rol, id]]}]}
# Kayıtlar Firebase'de [test/]sahaGorunum/ses/uzak/<rol>/<id> altında durur; oyun hangi kaydın hangi maç olayında çalacağını
# bu haritadan bilir. Ses Kaydı'na yeni cümle eklenince bu araç yeniden çalıştırılır:
#   python3 araclar/cumle_haritasi.py ../../futbol-ligi/ses-kayit.html
import json, sys
yol = sys.argv[1] if len(sys.argv) > 1 else "../../futbol-ligi/ses-kayit.html"
s = open(yol, encoding="utf-8").read()
a = s.index("var CUMLELER = ") + len("var CUMLELER = ")
C, _ = json.JSONDecoder().raw_decode(s[a:])
cikti = {"surum": C.get("surum"), "spiker": {}, "yorumcu": {}, "diyalog": []}
for rol in ["spiker", "yorumcu"]:
    for c in C[rol]:
        if c.get("tur") and not c.get("stad"): cikti[rol][c["id"]] = c["tur"]
for d in C.get("diyalog", []):
    if d.get("tur"): cikti["diyalog"].append({"id": d["id"], "tur": d["tur"], "s": [[x["rol"], x["id"]] for x in d["s"]]})
json.dump(cikti, open("varliklar/ses/cumleler.json", "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
print("spiker", len(cikti["spiker"]), "yorumcu", len(cikti["yorumcu"]), "diyalog", len(cikti["diyalog"]))
