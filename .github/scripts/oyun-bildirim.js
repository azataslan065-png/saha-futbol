// SAHA FUTBOL telefon bildirimi aktarıcısı (2026-12-20; 2026-12-24: kök eklendi, geçerlilik 24 saat).
// Test ve kök ayrı işlenir: test paneli → saha-futbol-test projesi (test sürümü), kök panel → saha-futbol projesi (gerçek sürüm).
// Yönetim Paneli → Merkez → SAHA FUTBOL → Bildirim'de "Telefona bildirim" seçilen kayıtlar ortak veritabanında
// test/uygulamaBildirim/saha-futbol altına yazılır (telefon: true). Bu betik 5 dakikada bir onları okur ve oyunun kendi
// Firebase projesinden (saha-futbol-test) "hepsi" konusuna Firebase Cloud Messaging ile gönderir; oyunu kuran her
// telefon bildirimi alır. Gönderilenler saha-futbol-test veritabanında pushGonderilen/<id> altında işaretlenir.
// Ortak veritabanını okumak için anonim oturum açılır; yenileme anahtarı saklanır (her çalışmada yeni hesap açılmaz).
const admin = require('firebase-admin');
const ORTAK_API = 'AIzaSyDzWf2yD0rlOUJCSHkHJg-JLvBssX1dNUY';
const ORTAK_DB = 'https://superlig-208e3-default-rtdb.europe-west1.firebasedatabase.app';
const KOK = process.env.ORTAM === 'kok';
const OYUN_DB = KOK ? 'https://saha-futbol-default-rtdb.europe-west1.firebasedatabase.app' : 'https://saha-futbol-test-default-rtdb.europe-west1.firebasedatabase.app';
const PROJE = KOK ? 'saha-futbol' : 'saha-futbol-test';
const YOL = (KOK ? '' : 'test/') + 'uygulamaBildirim/saha-futbol';
const KONU = 'hepsi';
// gizli değer bazen satır sonları bozulmuş yapıştırılır: özel anahtar gövdesi yeniden düzenlenir (um-bildirim.js ile aynı)
function anahtar(){
  let t = process.env.SA || '';
  try{ return JSON.parse(t); }catch(e){}
  const govde = (t.match(/-----BEGIN PRIVATE KEY-----([\s\S]*?)-----END PRIVATE KEY-----/) || [])[1];
  let duz = t.replace(/\r\n|\r|\n/g, '');
  if(govde != null){
    const b64 = govde.replace(/\\n/g, '').replace(/[^A-Za-z0-9+\/=]/g, '');
    const pem = '-----BEGIN PRIVATE KEY-----\\n' + b64.match(/.{1,64}/g).join('\\n') + '\\n-----END PRIVATE KEY-----\\n';
    duz = duz.replace(/-----BEGIN PRIVATE KEY-----[\s\S]*?-----END PRIVATE KEY-----(\\n)*/, pem);
  }
  return JSON.parse(duz);
}
async function jsonPost(url, govde, tur){
  const r = await fetch(url, { method: 'POST', headers: { 'Content-Type': tur || 'application/json' }, body: tur ? govde : JSON.stringify(govde) });
  return r.json();
}
(async () => {
  const sa = anahtar();
  if(sa.project_id !== PROJE){ console.log(`::error::anahtar ${sa.project_id} projesinin, beklenen ${PROJE}`); process.exit(1); }   // test bildirimi köke gitmesin
  admin.initializeApp({ credential: admin.credential.cert(sa), databaseURL: OYUN_DB });
  const db = admin.database();
  const durum = db.ref('pushGonderilen');
  // ortak veritabanı oturumu
  let yen = (await durum.child('_oturum').once('value')).val();
  let tok = '';
  if(yen){
    const j = await jsonPost('https://securetoken.googleapis.com/v1/token?key=' + ORTAK_API, 'grant_type=refresh_token&refresh_token=' + encodeURIComponent(yen), 'application/x-www-form-urlencoded');
    tok = j.id_token || ''; if(j.refresh_token && j.refresh_token !== yen) await durum.child('_oturum').set(j.refresh_token);
  }
  if(!tok){
    const j = await jsonPost('https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=' + ORTAK_API, { returnSecureToken: true });
    tok = j.idToken || ''; if(j.refreshToken) await durum.child('_oturum').set(j.refreshToken);
  }
  if(!tok){ console.log('::error::ortak veritabanı oturumu açılamadı'); process.exit(1); }
  const r = await fetch(`${ORTAK_DB}/${YOL}.json?auth=${tok}&orderBy=%22zaman%22&limitToLast=30`);
  const liste = (await r.json()) || {};
  if(liste.error){ console.log('::error::okunamadı: ' + liste.error); process.exit(1); }
  const simdi = Date.now();
  const gonderilen = (await durum.once('value')).val() || {};
  let n = 0;
  for(const [id, b] of Object.entries(liste)){
    if(!b || b.telefon !== true || gonderilen[id]) continue;
    const z = Number(b.zaman) || 0;
    if(z > simdi || simdi - z > 24 * 3600 * 1000) continue;        // planlı olan zamanını bekler; GitHub görevi 9 saate kadar geciktirebildiği için sınır 24 saat (6 iken bildirim kayboluyordu)
    const al = await durum.child(id).transaction((d) => d ? undefined : { t: simdi, durum: 'isleniyor' });
    if(!al.committed) continue;
    try{
      const mid = await admin.messaging().send({
        topic: KONU,
        notification: { title: String(b.baslik || 'SAHA FUTBOL').slice(0, 80), body: String(b.metin || '').slice(0, 500) },
        data: { baslik: String(b.baslik || ''), metin: String(b.metin || ''), id: String(id) },
        android: { priority: 'high', notification: { channelId: 'genel' } }
      });
      await durum.child(id).set({ t: simdi, durum: 'gonderildi', mid });
      console.log(`${id}: gönderildi (${b.baslik})`); n++;
    }catch(e){
      await durum.child(id).set({ t: simdi, durum: 'hata', hata: String(e && e.message || e).slice(0, 300) });
      console.log('::error::' + id + ': ' + (e && e.message));
    }
  }
  console.log((KOK ? 'KÖK: ' : 'TEST: ') + (n ? `${n} bildirim gönderildi` : 'Gönderilecek bildirim yok'));
  process.exit(0);
})().catch((e) => { console.log('::error::' + (e && e.message)); process.exit(1); });
