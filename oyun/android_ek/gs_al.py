# CI: hizmet hesabıyla Firebase'den Android uygulamasının google-services.json dosyasını alır (depoya konmaz).
# Kullanım: SA='<hizmet hesabı json>' python3 gs_al.py <proje> <paket> <çıktı>
import base64, json, os, sys, time, urllib.error, urllib.request
from google.oauth2 import service_account
from google.auth.transport.requests import Request
proje, paket, cikti = sys.argv[1], sys.argv[2], sys.argv[3]
k = service_account.Credentials.from_service_account_info(json.loads(os.environ["SA"]), scopes=["https://www.googleapis.com/auth/firebase", "https://www.googleapis.com/auth/cloud-platform"])
k.refresh(Request())
def al(url):
	r = urllib.request.Request(url, headers={"Authorization": "Bearer " + k.token})
	return json.load(urllib.request.urlopen(r))
uyg = al("https://firebase.googleapis.com/v1beta1/projects/%s/androidApps?pageSize=100" % proje).get("apps", [])
a = next((x for x in uyg if x.get("packageName") == paket), None)
if a is None and len(sys.argv) > 4:          # 4. değişken: görünen ad → uygulama projeye eklenir
	r = urllib.request.Request("https://firebase.googleapis.com/v1beta1/projects/%s/androidApps" % proje, method="POST",
		data=json.dumps({"packageName": paket, "displayName": sys.argv[4]}).encode(), headers={"Authorization": "Bearer " + k.token, "Content-Type": "application/json"})
	try: o = json.load(urllib.request.urlopen(r))
	except urllib.error.HTTPError as e: print("::error::Android uygulaması eklenemedi (%d): %s" % (e.code, e.read().decode()[:300])); sys.exit(1)
	for _ in range(20):
		if o.get("done"): break
		time.sleep(3); o = al("https://firebase.googleapis.com/v1beta1/" + o["name"])
	a = o.get("response"); print("Android uygulaması eklendi:", paket)
if a is None: print("::error::%s projesinde %s paketli Android uygulaması yok" % (proje, paket)); sys.exit(1)
c = al("https://firebase.googleapis.com/v1beta1/projects/%s/androidApps/%s/config" % (proje, a["appId"]))
open(cikti, "wb").write(base64.b64decode(c["configFileContents"]))
print("google-services.json alındı:", a["appId"])
