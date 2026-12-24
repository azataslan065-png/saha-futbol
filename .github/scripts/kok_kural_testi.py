# Kök Firebase kuralları oyuncu gözüyle çalışıyor mu: geçici hesap açar, oyunun yazdığı yolları dener, izlerini ve hesabı siler.
import json, sys, time, urllib.error, urllib.request
y = json.load(open("oyun/varliklar/firebase_kok.json")); DB, K = y["databaseURL"], y["apiKey"]
def ist(url, veri=None, yontem=None):
	r = urllib.request.Request(url, data=None if veri is None else json.dumps(veri).encode(), method=yontem, headers={"Content-Type": "application/json"})
	try: return 200, json.load(urllib.request.urlopen(r, timeout=30))
	except urllib.error.HTTPError as e: return e.code, e.read().decode()[:200]
h = "https://identitytoolkit.googleapis.com/v1/accounts:"
s, o = ist(h + "signUp?key=" + K, {"email": "kural.testi.%d@sahafutbol.oyun" % int(time.time()), "password": "kt%d" % time.time_ns(), "returnSecureToken": True})
if s != 200: print("::error::KÖK KURAL: hesap açılamadı", o); sys.exit(1)
t, u = o["idToken"], o["localId"]; hata = 0
def dene(ad, yol, veri, beklenen):
	global hata
	s, _ = ist("%s/%s.json?auth=%s" % (DB, yol, t), veri, "PUT"); ok = (s == 200) == beklenen; hata += not ok
	print("KÖK KURAL:", "TAMAM" if ok else "HATA", ad, s)
	if s == 200: ist("%s/%s.json?auth=%s" % (DB, yol, t), None, "DELETE")
d = "kuraltesti%d" % int(time.time())
try:
	dene("kendi kariyeri", "kariyer/%s/lig/s0/sonuclar/x" % u, {"ev": "A", "dep": "B", "skor": [1, 0]}, True)
	dene("başkasının kariyeri yazılamaz", "kariyer/%s/lig/s0" % d, {"a": 1}, False)
	dene("arkadaşlık", "arkadaslar/%s/%s" % (d, u), {"durum": "istek"}, True)
	dene("oda", "odalar/" + d, {"a": 1}, True)
	dene("turnuva", "turnuvalar/" + d, {"a": 1}, True)
	dene("arkadaş ligi", "arkadas_ligleri/" + d, {"a": 1}, True)
	dene("canlı maç", "canli/" + d, {"a": 1}, True)
	dene("çevrimiçi", "cevrimici/" + d, {"ad": "x", "t": 1}, True)
	dene("test düğümü kökte yok", "test/x", 1, False)
finally: ist(h + "delete?key=" + K, {"idToken": t})
sys.exit(1 if hata else 0)
