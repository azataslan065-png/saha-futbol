# Hizmet hesabı gizlisini (telefondan kopyalanmış olabilir) temiz JSON dosyasına çevirir: bozuk satır sonları,
# bölünmüş satırlar, görünmez boşluklar onarılır (firebase-kurallar.yml ile aynı yöntem). Kullanım: SA=... python3 anahtar_onar.py <çıktı>
import json, os, re, sys, textwrap
t = os.environ.get("SA", "").replace("\ufeff", "").replace("\u00a0", " ").replace("\u200b", "")
bilgi = json.loads(t, strict=False)
for a, d in list(bilgi.items()):
	if isinstance(d, str) and a != "private_key": bilgi[a] = re.sub(r"\s+", "", d)
govde = re.sub(r"-----(BEGIN|END) PRIVATE KEY-----", "", bilgi.get("private_key", "")).replace("\\n", "")
govde = re.sub(r"\s+", "", govde)
bilgi["private_key"] = "-----BEGIN PRIVATE KEY-----\n" + "\n".join(textwrap.wrap(govde, 64)) + "\n-----END PRIVATE KEY-----\n"
json.dump(bilgi, open(sys.argv[1], "w"))
print("hizmet hesabı:", bilgi.get("project_id"))
