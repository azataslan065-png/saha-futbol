# CI: Godot Android derleme şablonuna (oyun/android/build) bildirim eklentisini ekler.
#  1) Java kaynakları → src/com/azat/saha  2) firebase-messaging bağımlılığı → build.gradle
#  3) eklenti kaydı, mesaj servisi, bildirim izni → AndroidManifest.xml  4) Firebase değerleri → res/values
# Kullanım: python3 kur.py <android/build klasörü> <google-services.json> <paket adı>
import json, os, re, shutil, sys
yer, gs, paket = sys.argv[1], sys.argv[2], sys.argv[3]
bu = os.path.dirname(os.path.abspath(__file__))
# Şablon düzeni sürüme göre değişir (src/ ya da src/main/java, AndroidManifest.xml kökte ya da src/main/)
def ilk(*yollar):
	for y in yollar:
		if os.path.exists(os.path.join(yer, y)): return os.path.join(yer, y)
	return None
for kok, dz, ds in os.walk(yer):
	d = kok[len(yer):].count(os.sep)
	if d <= 3 and any(x in ds for x in ["AndroidManifest.xml", "build.gradle", "GodotApp.java", "GodotApp.kt"]): print(" şablon:", kok, [x for x in ds if x.endswith((".xml", ".gradle", ".java", ".kt"))][:6])
java_kok = ilk("src/main/java", "src")
hedef = os.path.join(java_kok, "com", "azat", "saha"); os.makedirs(hedef, exist_ok=True)
for f in os.listdir(os.path.join(bu, "src", "com", "azat", "saha")):
	shutil.copy(os.path.join(bu, "src", "com", "azat", "saha", f), hedef)
g = os.path.join(yer, "build.gradle"); s = open(g).read()
if "firebase-messaging" not in s:
	s = re.sub(r"\ndependencies\s*\{", "\ndependencies {\n    implementation platform('com.google.firebase:firebase-bom:33.7.0')\n    implementation 'com.google.firebase:firebase-messaging'\n", s, count=1)
	open(g, "w").write(s)
assert "firebase-messaging" in open(g).read(), "build.gradle dependencies bulunamadı"
m = ilk("src/main/AndroidManifest.xml", "AndroidManifest.xml"); s = open(m).read()
if "SahaBildirim" not in s:
	s = s.replace("<application", '<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />\n    <application', 1)
	ek = ('\n        <meta-data android:name="org.godotengine.plugin.v2.SahaBildirim" android:value="com.azat.saha.SahaBildirim" />'
		'\n        <meta-data android:name="com.google.firebase.messaging.default_notification_channel_id" android:value="genel" />'
		'\n        <service android:name="com.azat.saha.SahaMesajServisi" android:exported="false">'
		'\n            <intent-filter><action android:name="com.google.firebase.MESSAGING_EVENT" /></intent-filter>'
		'\n        </service>\n')
	s = re.sub(r"(<application[^>]*>)", lambda x: x.group(1) + ek, s, count=1)
	open(m, "w").write(s)
# google-services.json → strings (google-services gradle eklentisinin ürettiği değerlerin aynısı)
j = json.load(open(gs))
pi = j["project_info"]
istemci = next(c for c in j["client"] if c["client_info"]["android_client_info"]["package_name"] == paket)
deg = {
	"google_app_id": istemci["client_info"]["mobilesdk_app_id"],
	"gcm_defaultSenderId": pi["project_number"],
	"project_id": pi["project_id"],
	"google_api_key": istemci["api_key"][0]["current_key"],
	"google_crash_reporting_api_key": istemci["api_key"][0]["current_key"],
}
if pi.get("storage_bucket"): deg["google_storage_bucket"] = pi["storage_bucket"]
if pi.get("firebase_url"): deg["firebase_database_url"] = pi["firebase_url"]
res = ilk("src/main/res", "res") or os.path.join(yer, "res")
os.makedirs(os.path.join(res, "values"), exist_ok=True)
with open(os.path.join(res, "values", "firebase_degerler.xml"), "w") as f:
	f.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n')
	for k, v in deg.items(): f.write('    <string name="%s" translatable="false">%s</string>\n' % (k, v))
	f.write("</resources>\n")
print("bildirim eklentisi eklendi:", paket, deg["project_id"])
