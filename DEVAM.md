# Görev: SAHA FUTBOL'u Godot 4.6 ile SIFIRDAN kurmak (istem: 207 satırlık "Yeniden Geliştirme İstemi")
Repo: (yeni depo, açılacak)  Dal: main  Klasör: oyun/  Başlangıç: 2026-12-12 19:00
Kural: Eski godot/ denemesinden ve eski SAHA'dan kod, grafik, model ALINMAZ. Her şey yeni.

## Adımlar
- [x] 0. Proje iskeleti (oyun/): Mobile, Jolt, 60 Hz + enterpolasyon, sensör yatay, immersive/edge-to-edge, arm64
- [x] 1. Saha/kale/ışık SIFIRDAN yeniden: araclar/saha_dokulari.py (çizgi/aşınma/şerit maskesi + çim lifi), dunya/cim.gdshader,
      dunya/kale.gd (tek parça yuvarlak direk, Verlet ağ, kapsama korumalı elle mip), dunya/isik.gd (PSSM, odak dilimi, bias)
- [x] 2. Gölge test görüntüleri (araclar/golge_testi.gd) → sohbete gönderildi
- [x] 3. Model: Quaternius Universal Base Characters Standard (kullanıcı yükledi) → varliklar/karakter/ (erkek gövde, saç, kaş, sakal).
      Forma kodla: oyuncu/forma.gdshader (CUSTOM0 = dinlenme konumu; forma, yaka, kısa kol, şort, tozluk, krampon).
      Animasyon aktarımı: araclar/retarget.gd (UAL1 DEF- rig → UE rig, ortak A_TPose referansı) → varliklar/anim/futbolcu_anim.res
      Krampon: ayak köşe bulutundan dilim zarfı + süper-elips halkalar (foot/ball kemiklerine bağlı), çıplak ayak çizilmez.
      Ham UAL klasörü (kadın manken dahil) depodan silindi; oyunda yalnız erkek gövde.
      EKSİK: forma numarası/isim, yüz/ten çeşitleri, Mixamo klipleri (kullanıcıya liste verildi)
- [x] 4. Hareket senkronu: ayak kayması testi GEÇTİ (araclar/raporlar/). Başsız ölçüm: yürüme ort 0,07 en çok 0,5 cm;
      hafif koşu/koşu/depar ≤0,03 cm; ivme ≤2,6 cm (sınır 6). Görüntülü koşuda depar en çok 3,4 cm (sınır 3, kare zamanlaması farkı).
      Düzeltmeler: kilidin topuk evresinde erken kopması (BIRAK 0,6 çarpanı kaldırıldı), parmak kilidi son pozdan başlar.
      EKSİK: geri koşu, yan adım, dönüş, fren, kalkış klipleri (Mixamo bekleniyor) · eğilme/additive katman yok
- [~] 5. Top fiziği: dunya/top.gd (|v|v sürtünme, Magnus, rüzgâr, zemin kuru/ıslak/kar, direk silindiri, ağ yumuşak duvar + Verlet dalga),
      top.gdshader (panel), test: araclar/top_testi.gd. Top sürme: adım olayına bağlı dokunuş (mac.gd _adim).
- [~] 6. Kontroller (arayuz/dokunmatik.gd: çubuk, ŞUT güç, PAS, ORTA, KOŞ; topsuz KAY/BASKI/DEĞİŞ) + yayın kamerası (ana.gd)
- [~] 7. Yapay zekâ ilk sürüm (mac/mac.gd: şekil kayması, 1. ve 2. baskı, topla karar, kaleci plonjon/tutma)
- [x] 8. Kurallar: faul (kayma zamanlaması/açısı, adama müdahale), sarı/kırmızı/ikinci sarı (oyundan çıkar), avantaj,
      ofsayt (pas anında sondan ikinci savunmacı + top), serbest vuruş + baraj, korner, penaltı, taç, kale vuruşu,
      uzatma (ölü süreden), devre arası + taraf değişimi, istatistik + olay günlüğü. Duran top kamerası.
      Simülasyon: araclar/mac_simulasyon.gd (rapor: dokumanlar/mac_simulasyonu.txt). Kök neden düzeltmesi: top elindeki
      kaleci, dağıtım yerine konumlanma YZ'sine giriyordu → topu sonsuza kadar tutuyordu.
- KULLANICI (22:59): "Prompt'taki her şeyi ekle" → kalan bütün maddeler sırayla eklenecek.
- [ ] 9. Stadyum/taraftar/gece/hava · [ ] 10. Menüler/Firebase · [ ] 11. Lig/arkadaş/takım/antrenman · [ ] 12. Ses/tekrar/bildirim
- [ ] 13. CI: oyun-apk.yml → "oyun-test" sürümü

## Şu an
KARAR (12 Ara 22:03): oyuncu modeli şimdilik Mixamo "Ch38" (varliklar/mixamo/ch38_nonpbr.fbx). Quaternius gövdesi duruyor ama kullanılmıyor.
Animasyon kütüphanesi: araclar/kutuphane.gd → varliklar/anim/futbolcu_anim.res (67 Mixamo + 3 UAL aktarımı: yuru/kos/depar).
Forma renkleri: oyuncu/kumas.gdshader (Shirt/Shorts/Socks mesh'leri).
Hız ekseni (22:50): yuru = Mixamo Walking (klipte 2 döngü), jog = Mixamo jog_forward, kos = UAL Jog_Fwd aktarımı,
depar = UAL Sprint aktarımı (zemin düzeltmesi artık bilek + parmağa göre). Mixamo Fast Run / Sprint kütüphanede kos_mx / depar_mx
olarak duruyor (Mixamo Sprint 4,4 m/s ile yavaş). anim_olc.gd klipteki döngü sayısını ölçüyor (timeline_length = döngü sayısı).
Kayma testi (görüntülü): koşu/depar/hızlanma geçti; hafif koşu en çok 3,1 cm (sınır 3); yürümenin ilk adımları 17–28 cm (kalkış),
sonraki adımlar ≤4 cm; fren ivmesinde bir adım 24 cm. SIRADAKİ: kalkış ve fren geçişleri (yürüme başlangıcı, durma) düzeltilecek.
Rifle_Start_Run ve Standing_Torch_Run_Forward_Stop kollarda tüfek/meşale duruşu taşıyor → üst gövde maskesi gerekecek.

## Notlar / kararlar
- Ekran görüntüleri her ilerlemede sohbete atılacak.
- Godot 4.6.1'de TwoBoneIK3D ve AnimationNodeAnimation.use_custom_timeline var (doğrulandı).
- Ekran görüntüsü: xvfb + lavapipe Vulkan, --rendering-method mobile.
- Kullanıcı (12 Ara 19:03–19:05): mevcut oyun geliştirilmiyor; grafik/görüntü dahil HER ŞEY sıfırdan. Eski godot/ ve oyuncu.glb kullanılmaz.
- Model/animasyon kaynağı kararı: Quaternius CC0.
- Ekran görüntüsü: xvfb + lavapipe Vulkan (/tmp/cek.sh), ayak testi: --fixed-fps 60.

## 2026-12-13
- [x] Giriş ekranı (§5): canlı 3D sahne, başlık parlaması, "Başlamak için dokun", ad/avatar/SL, ≡ hesap menüsü, bakım modu, zorunlu güncelleme, tanıtım, takım seçimi, bildirim izni, günlük ödül, zayıf cihazda düşük performans önerisi.
- [x] Ana menü (§6): Lig · Arkadaş maçı · Takım · Antrenman · Ayarlar sekmeleri; Ayarlar kalıcı (user://ayarlar.cfg). Maç → menüye dönüş.
- [x] Sunucu autoload (Firebase REST, test/ öneki; varliklar/firebase.json yoksa çevrimdışı). Ses autoload (kayıt yoksa sentez düdük/vuruş/direk/ağ, tribün uğultusu).
- [x] Gol tekrarı (yayın + kale arkası ağır çekim, dokununca atla), maç sonu ekranı (istatistik, maçın adamı, SL ödülü, lig tablosuna işleme, golleri izle).
- [x] Antrenman modları: serbest, şut, serbest vuruş, penaltı, pas, koni slalomu; en iyi derece kaydı.
- [x] Transfer piyasası (günlük), forma renk düzenleyici, duran top uzmanları; oyuncu hız/şut/pas değerleri maçı etkiler.
- [x] Skorbordda takım kısaltmaları, rüzgâr oku.
- [ ] Firebase yapılandırması (proje bilgisi AZAT'tan bekleniyor), sesler için gerçek kayıtlar, VAR, sakatlık, yetenek hareketleri, Yönetim Paneli içeriği (§8), bildirimler (§9).

## 2026-12-13 (öğleden sonra)
- [x] Ayak senkronu bütün fazlarda sınır içinde; yönlü hareket (geri/yan), gövde eğimi.
- [x] Yapay zekâ: pas seçimi, pas isabeti %80–90; şut bloğu, kaleci kornere çeler, ofsayt zamanlaması.
- [x] Yetenek hareketleri, ikinci basış, VAR, sakatlık, zemine göre oyuncu, zorluk, kontrol yardımı.
- [x] Admin Paneli'ne bağlandı (futbol-ligi Merkez, ortak sistem; karma: oyun verisi saha-futbol-test'te). Ayrı yönetim paneli kaldırıldı.
- [x] Lig: takımlar/sezon panelden, fikstür oyunda; sonuçlar lig/s<sezon>/sonuclar.
- [x] Çevrimiçi arkadaş maçı (ev sahibi yetkili, ~9 anlık görüntü/sn, SSE); menüde davet haberi.
- [ ] Telefona bildirim: Admin Paneli → Bildirim "telefona" Uygulama Merkezi üzerinden; SAHA FUTBOL Uygulama Merkezi'ne eklenince çalışır. Oyunun kendi olayları (davet vb.) için sunucusuz aktarıcı (GitHub Actions) gerekirse sonra.
- [ ] Kalan: medya depolama, otomatik çözünürlük (FPS'e göre), M51'de 60 FPS ölçümü, yana/çapraz hareketteki ara sıra ayak kayması.

## 2026-12-13 (akşam) — kullanıcı: kamera çatı kesmesi, top yapışması, arayüz yeniden tasarım, panel ayarları
- [x] Kamera: kameranın arkasındaki tribünün çatı/duvar/direkleri gizlenir (stadyum.kamera_ayarla), kamera basamaklara giremez
      (kamera_sinir), kadraj topun derinliğini izler, köşelerde ±44 m. Araç: araclar/kamera_goruntu.gd
- [x] Top sürme dokunuş modeli: top hep serbest fizik; dokunuş ayak ucu temasında (AyakKilidi.son_parmak) ya da oyuncu topa
      basmak üzereyken; hedef = oyuncunun simüle edilen (Futbolcu.tahmin) T sn sonraki yerinin L m önü; taban ile durdurma;
      oyuncu topa yönelir (_topa_yonel). Karşılama yastığı (gelen hızın %8–22'si). Kopma 4,5 m; açılan topa daha yakın rakip alır.
      Test: araclar/surme_testi.gd (kayıp 0, yapışık kare 0). Simülasyon: pas isabeti ~%89. Not: faul sayısı düştü.
- [x] Arayüz yeniden tasarım: arayuz/tema.gd (Barlow Condensed OFL, kök tema + varsayılan tema birleşimi), arayuz/simge.gd
      (vektör simgeler + Arma), menü (sol ray, Ana sayfa, lig tablosu + fikstür, kadro tablosu, antrenman kutucukları, ayar
      kartları), maç içi düğmeler/çubuk/şut yayı, skorbord olay simgeleri, duraklatma, maç sonu.
- [x] Panel: merkez.js "liste" alan türü (futbol-ligi 6d707de, test 2026-12-13-C). SAHA FUTBOL yonetim.json: takimlar,
      hakem, varsayilan_hava/saat, sponsorlar (oyuncuya özel), led_yazilari, piyasa_oyunculari. Oyun: cekirdek/takimlar.gd.
- Kök: hâlâ AZAT'tan firebase_kok.json bilgisi + FIREBASE_KOK_HIZMET + IMZA_PAROLASI bekleniyor.

## 2026-12-14 — kullanıcı: "sesleri ses-kayit.html'den kayıt alıp oyuna ekliyoruz; sistemi buna göre uyarla, kalanları bitir"
- [x] Anlatım: cekirdek/anlatim.gd (autoload Anlatim) + mac/anlatici.gd. Kayıtlar [test/]sahaGorunum/ses/uzak/{spiker,yorumcu},
      anonsSes, taraftarSes (testte kök+test birleşik, kökte yalnız kök). Cümle→olay haritası varliklar/ses/cumleler.json
      (araclar/cumle_haritasi.py, ses-kayit.html CUMLELER'den). Biçim baytlardan (SesCozucu): WAV/MP3/OGG; webm/m4a atlanır.
      Efekt kanalları: Anlatim, Anons (hoparlör), Taraftar (kalabalık), StatMuzik. Önbellek user://anlatim (80 MB).
      Maç motoru yeni "anlatim" sinyali: basla, ikinci, uzatma, sut, kafa, kurtaris, kacti, korner(+Once), serbest(+Once),
      penalti(+Once), tac, kale, kapma, kayma, avantaj. Test: araclar/anlatim_testi.gd (sahte dizin, gerçek maç).
      Hata bulundu/düzeltildi: kesilen konuşma "finished" vermiyor → kuyruk kilitleniyordu (artık kare kare izleniyor).
- [x] ses-kayit.html (kök+test): yüklemeden önce webm/m4a/ogg → WAV 22.050 Hz (oyunUyumlu); yönetici "Oyun uyumluluğu"
      kartı eski kayıtları dönüştürür; taraftar takım listesinde SAHA FUTBOL takımları; spiker kaydına tur alanı.
- [x] Panel "Ses kayıtları" → "Ses efektleri" (spiker/yorumcu/tezahürat adresleri kaldırıldı). Ses._kayit: biçim baytlardan
      (önceden panel adresleri hep OGG sanılıyordu, MP3/WAV çalmıyordu).
- [x] Yönlü ayak kayması: _yonlu_adim BlendSpace2D üçgen ağırlıklarıyla vektörel adım (yan 23→2 cm, çapraz 57→3 cm);
      yana/çapraz harekette kilit 12 cm'de bırakılır (dokumanlar/ayak_kaymasi_yonlu.csv).
- [x] Sürme: çubuk bırakınca durdurma 1,2 m; açılan topa yavaş çubukta da yetişme.
- Açık: push bildirim aktarıcısı (uygulama-merkezi) — kullanıcı kararı bekliyor.

## 2026-12-14 (gece) — "Prompt'taki eksikleri yap; kolaydan zora, kullanıcının yapacakları en sonda"
- [x] 1. Temas gölgesi (oyuncu + top) — dunya/temas_golgesi.gd
- [x] 2. Kart/sakatlık cezaları sonraki maça (Kadro.mac_sirasi / mac_sonu_isle; kadro rozetleri; değişiklik listesi)
- [x] 3. Yarım maça devam + bırakınca hükmen
- [x] 4. İlk 11 anonsu, maç önü bekleme + diyalog, isim sesleri (isimSes) dokunuşta
- [x] 5. Maç sonu: oyuncu puanları, sonucu görsel kaydet, paylaş, rövanş (arkadaş maçı)
- [x] 6. Forma: Lig renklerine dön, Renk Arama Motoru
- [x] 7. Oyuncu kartı (gelişim, maç sayısı, ort. puan, alış, kâr/zarar)
- [x] 8. Transfer: teklif ver, kendi oyuncunu sat/çek
- [x] 9. Sponsor: 1 forma + 2 stadyum, logo, hedef/prim
      Not: test betiklerinde yeni class_name sınıfı doğrudan yazılmaz (autoload derleme anında yok → sınıf bozuk önbelleğe girer); load() ile çalışma anında. Yeni sınıftan sonra --import şart.
- [x] 10. Antrenman: 15 mod + serbest/rastgele maç (kontrol eğitimi 7 adım, şut, şut isabeti, serbest vuruş + zıplayan baraj,
      korner, penaltı, penaltı kurtarma (kaleci kullanıcıda, DAL), kafa (10 orta), savunma, pas, slalom, kapı avı 8, hızlı sürme 45 m,
      topu koru 20 sn). Test: araclar/antrenman_testi.gd (sanal oyuncu, 15/15 mod biter, betik hatası yok).
      Yan düzeltmeler: ani dönüş çalımı hiç tetiklenmiyordu (çubuk süzgeci) → son 0,25 sn geçmişi; havadaki topa ŞUT = kafa
      (düğmede KAFA), kafa kaleye yönlü; kaleci uzanma modeli (penaltı ~%90 kurtarılıyordu); isabetli şut yerçekimini sayar;
      top dışarıdayken antrenman bekleme döngüsü (önceden _bekle her karede sıfırlanıp takılıyordu); üst yazı–rüzgâr çakışması.
- [x] 11. Ayarlar → Düğme yerleşimi (sürükle, boy %70–140, Varsayılan/Vazgeç/Kaydet; Ayar.dugme_yerlesim) + oyun kolu (sol çubuk, A pas, X şut, B/Y orta, RB/RT koş, Start duraklat)
- [x] 12. Güvenli alan (çentik): Tema.guvenli_kenar() (DisplayServer safe area → görünüm birimi, 1 sn'de bir; ters yatay),
      maç HUD'u (skorbord, rüzgâr, duraklat, düğmeler) ve menü kökü içeri çekilir. Ek: Radar (Ayarlar'da vardı, oyunda yoktu)
      → alt ortada mini saha (antrenmanda gizli, misafirde ters).
- [x] 13. Koşu bandı zaten vardı (şeritli pist). Fotoğrafçılar: kale arkalarında 20 çömelmiş figür (yelek, tabure, tele objektif, monopod), MultiMesh; antrenmanda gizli
- [x] 14. Oyuncu görünümü: 5 ten + 5 saç rengi + kel (addan kalıcı, ağırlıklı), saç gölgelendiricisi (oyuncu/sac.gdshader); test paneli → Oyuncu görünümü listesi (ad/soyad → ten, saç). Boy farkı yok (animasyon adım ölçümleri ölçeğe bağlı, ayak kayar).
- [x] 15. Rakibi incele (güç, sıra, son 5 maç, muhtemel ilk 11, en güçlü oyuncu), sezon ödülü (sıraya göre bir kez; panel: sezon_odulleri), takım stadyumları (ev sahibinin stadı: koltuk rengi + ad; panel Takımlar: stadyum, koltuk). Yan düzeltme: bütün rakipler aynı kadroyla çıkıyordu → takıma özel kadro tohumu.
- [x] 16. Arkadaşlar (istek/kabul/ret/geri al/sil, çevrimiçi nokta + menüde/maçta, Davet et), oda kodu (4 hane, WhatsApp paylaş, süre seçimi), duraklatma yansıması ("X maçı duraklattı", iki tarafta maç bekler), çevrimiçi turnuva 4/8 (kur/katıl/başlat/ayrıl(hükmen)/sil, ağaç, beraberlikte penaltı, sonucu ev sahibi yazar), arkadaş maçı nötr stadyum. Test kuralları: cevrimici, arkadaslar, odalar, turnuvalar. CI: araclar/arkadas_testi.gd + ag_testi duraklatma.
- [x] 17. Topla koşu: top_sur (Dribble) döngüsü 1,3–4,8 m/s arası top sürülürken karışır (kalça izi dinlenme konumuna çekildi; klip 2,4 m önde başlıyordu). Sürme testi öncesi/sonrası aynı (kayıp 0). Yapılmadı: yerinde dönüş klipleri (don_sag_90/sol_90/180) kalça açısı verisi tutarsız (180°lik klipte başla=bitir) → yeniden aktarım gerekir; root motion ve şut fazı mevcut zamanlamayla kaldı.
- [x] 18. İki parmak beceri (sağ yarıda iki parmakla kaydır = kesme çalımı o yöne, iki parmakla dokun = topu kaldırma; araclar/beceri_testi.gd) + maç sonu performans (ortalama FPS, en kötü %1)
- [x] 19. Canlı izleme: ev sahibi canli/<id> (adlar, skor, dakika; 20 sn) yazar; Arkadaş → Canlı maçlar → İzle (girdi yok, düğmeler gizli, maç sonunda sonuç yazısı ve menü). Kural: canli. CI: ag_testi 3. süreç (izle).
- [x] 20. İPTAL (kullanıcı 18.12): oyun ayrı, lig akışı oyunda kalır, Puan Tablosu'na işlemez. ÖNCEKİ NOT: eski SAHA protokolü (activeDisplayLeague → leagues/<lig>/teams+matches, yönetici onaylı takım seçimi, sahaOnayli maç, canlı yazım isLive/sahaCanliTs/homeGoals/awayGoals/minute/events/sahaStats/tabela, sonunda played) ile oyunun iç ligi Puan Tablosu ligine mi bağlansın?
- [x] Ek (18.12): LED yazıları sağa kayar; LED medyası (panel: fotoğraf + video→kare şeridi; oyunda şeritte foto, panolarda video); rüzgâr göstergesi kaldırıldı, duraklat sağ köşe
- [ ] Kullanıcı: FCM (google-services), Google girişi (OAuth istemcisi)

# Yeni iş listesi (AZAT, 2026-12-18 22:37) — Google girişinden sonra, sırayla
- [x] G. Google ile giriş (CI: oyun anahtarı geçişi + şifresiz giriş geçti; kök için kural: oyunAnahtar/$uid yalnız sahibi okur, googleDonus — köke geçişte eklenecek) (ekosistem google-giris.html + oturum kodu ile dönüş; oyun anahtarı ile oyun veritabanı). FCM İPTAL.
- [x] Y1. Maç öncesi seremoni (detaylı), devre arası soyunma odasına gidiş / dönüş, maç sonu skora göre tepkiler (tünel, diziliş, selamlaşma, dağılış; devre arası tünele gidiş-dönüş; maç sonu tepkileri; atlanabilir)
- [x] Y2. Pozisyon tekrarına geçiş efekti (arayuz/tekrar_gecis.gd: eğik şerit süpürme + SAHA amblemi, açı değişiminde ve canlıya dönüşte de; TEKRAR / AĞIR ÇEKİM rozeti)
- [x] Y3. Kök neden: sürüş dokunuşu oyuncunun istenen hıza çıkacağını varsayıp topu 10 m/sn itiyordu → en çok oyuncu hızı + 3,5 m/sn (maçta 3 m+ kaçan kare 10 → 0)
- [x] Y4. Donma kök nedeni: pas/şut animasyonu ~1,5 sn sonuna kadar oynuyor + kullanıcı %35 hıza düşüyordu → vuruştan sonra koşuya döner, yalnız vuruş anı %60. (kaleci kısmı Y5 ile) (top kaçmıyor, koşarken pas/şut sonrası takılma yok; kaleci eldiveni, iki takımdan ayrışan kaleci forması; Y5 davranış)
      Ayrıca taç sonsuz döngüsü (Y9 hatası) düzeltildi.
- [x] Y5. Şut anında kalecinin yanlış tepkisi; kaleci/oyuncu davranışının bozulduğu durumlar (şut anında gerçek fizikle varış tahmini, yalnız rakip vuruşuna dalış, dalış konumlanmayla ezilmiyor)
- [x] Y6. Orta hakem + yan hakemler (koşan) (mac/hakemler.gd: çapraz sistem, ofsayt bayrağı, faul/kart işareti)
- [x] Y7. Lig maçından sonra diğer fikstür maçları izlenebilir ya da elle simüle edilebilir (Lig sekmesi "Diğer maçlar": İzle — yapay zekâlar, HIZ 1×/2×/4×, tören, tekrarlar; Simüle et / Hepsini simüle et — güce göre Poisson; maç sonunda "Diğer maçlar" düğmesi)
- [x] Y8. Kullanıcı kendi takımını kurar/özelleştirir (logo, forma, renk); hazır takımlar kaldırılır, admin takım ekleyemez → güncel istek: kullanıcı kendi takımını kurar (ad, kısaltma, stadyum, renk, arma) + oyuna kayıtlı 17 hazır takım (rastgele kurulmuş kadrolar) = 18 takım, 34 hafta; bütün oyuncu adları varliklar/veri/lig.json (396 ad, araclar/lig_uret.py), Ses Kaydı\'nda "SAHA FUTBOL oyuncuları" grubu; lig kişisel (kariyer/<uid>), yönetici takım ekleyemez
- [x] Y9. Taç elle (top baş üstünde tutulur, PAS kısa / ORTA-ŞUT uzun, ≤14 m/sn, ayakla vuruş yok), taçtan doğrudan gol yok (kale vuruşu/korner), taç/korner/kale vuruşundan ofsayt yok, geri pas kuralı (kaleci arkadaş pasını / taçı elle alamaz). Test: araclar/kural_testi.gd
- [x] Y10. Bütün simge/logolar özgün çizim (hazır emoji yok) (arayuz/simge.gd: 19 simge iki tonlu özgün çizim; armalar biçim/desen/amblem/kurdele — addan türetilir, "arma" alanıyla değiştirilebilir; metinlerdeki emoji ve sistem okları kaldırıldı)
- [x] Y11. Topa vuruş sesi ve ilgili sesler yeniden (uyumlu) (araclar/ses_uret.py: şut/pas/kafa vuruşu, dokunuş, sekme, tutuş, direk, ağ, düdük tek/devre/maç sonu, tuş; aynı stadyum yankısı; kameraya uzaklıkla kısılma, ±%5 perde)
- [x] Y12. Kök neden: kabul edilen sponsor sözleşmesi kopya olarak donuyordu → her okumada panel listesiyle eşitlenir (kapatılan/silinen biter); sponsor varken yöneticinin LED yazıları gösterilmiyordu → birlikte

## 2026-12-19 istekleri
- [x] Geçiş animasyonu: oyun teması + A amblemi, yalnız pozisyon başı/sonu, açı değişiminde yok, yazı yok
- [x] Maç içi olay yazıları ekranda yok
- [x] Menü ve giriş arka planı: 2B tema (stadyum kaldırıldı)
- [x] Kök: kariyer/<uid> kuralı + yönetim.json (takımlar alanı kaldırıldı) — onayla

## 2026-12-19 (09:52) büyük liste — sıra: hızlı düzeltmeler → maç akışı → seremoniler → lig/kupa → hava → taraftar → stadyum → VAR → basın → sözleşme → istatistik → arkadaş ligi → klip → arayüz
- [x] Z1 Tekrar etiketi maç sonuna kadar kalıyor (düzeltildi: setter ile yeniden çizim)
- [x] Z2 Reklam panosu tünele bitişik olmasın
- [x] Z3 Kaleci topu alınca oyunu hemen kurmasın; kullanıcı başlatınca başlasın
- [x] Z4 Tekrarda yalnız sol üstte "Pozisyon tekrarı" düğmesi, geçiş (atla) tuşları sağ üstte
- [x] Z5 Gol akışı: sevinç → tekrar → oyuncular yerlerine yürür → santra; duran topta oyuncu topu alıp getirir
- [x] Z6 Seremoniler gerçek akış: tünel, giriş, tokalaşma (takımlar+hakemler), kaptanlar orta sahada yazı tura, kale/santra seçimi, yerler, düdük; devre; maç sonu tebrik + sahadan ayrılış; derbi; kupa (uzatma/penaltı, hakem yazı tura, IFAB sırası); kupa finali ödül töreni (madalyalar, kupa kaldırma, kutlama)
- [x] Z7 (cekirdek/kupa.gd: ön eleme 4. hafta, son 16 8., çeyrek 14., yarı 22., final 30. haftadan sonra; uzatma 2×15, IFAB penaltı atışları, final ödül töreni) (2) Saha Süper Lig + Saha Kupası fikstürü iç içe (gerçek takvim gibi)
- [x] Z8 (dunya/hava.gd 9 tür, dunya/gok.gdshader bulut/güneş/yıldız/şimşek, sis, karda izler ve biriken kar, rüzgâr seçimi, gök gürültüsü; menüde Maç ayarları ekranı) Hava durumu yeniden ve detaylı + maç öncesi ayarlar (hava, saat…) + (13) kar ve sis
- [x] Z9 (11) Gol sevinci: kullanıcıya 3 seçenek, sağ kenar ortada dengeli düğmeler; seçmezse sevinç yok
- [x] Z10 (dunya/taraftar_mesh.gd + taraftar.gdshader: 14.6 bin koltuğun hepsi dolu, eklemli model, atkı/bayrak, oturma-kalkma, gol/üzüntü/maç sonu) (12) Taraftar: her koltukta gerçek taraftar modeli, takım bayrağı/atkı/forma, oturup kalkma, gol/maç sonu tepkileri, koreografi
- [x] Z11 (cekirdek/tesis.gd, 5 seviye mimari, canlı TV 4+, tesisler, menü Takım → Stadyum) (9) Stadyum geliştirme: kötü ve küçük stadyumla başla, bütçeyle stadyum/tesis yükselt, her seviyede farklı mimari, belli seviyeden sonra canlı TV ekranı (skor, dakika, takım adları, logolar)
- [x] Z12 (KolPoz IK: kulak/tv/işaret; monitör; ofsayt çizgili tekrar; penaltı/kırmızı incelemesi; VAR grafiği) (10) VAR: hakem kulağa dokunur, monitöre gider, izler, karar anı, işaret
- [x] Z13 (arayuz/basin_toplantisi.gd: 3D salon, sponsor panosu, kürsü, muhabirler, flaş; 3 soru, cevaplar moral/taraftar; moral sonraki maçta ±%4) (5) Basın toplantısı: kamera karşısında teknik direktör, sorular, cevap seçimi, animasyon
- [x] Z14 (cekirdek/sozlesme.gd: sözleşme sezonu+maaş, uzatma 1-3 sezon, kiralık al/ver, sezon sonu işlemleri) (8) Sözleşme ve kiralık
- [x] Z15 (asist kaydı, simüle maç golcü/asistçi, Lig → İstatistikler: gol/asist krallığı, kartlar) (1) Gol/asist krallığı ve istatistik sayfası
- [x] Z16 (cekirdek/arkadas_ligi.gd: 3-10 kişi, rövanşlı/tek, çember fikstür, davetle maç, tablo, şampiyon; test kuralı arkadas_ligleri) (16) Arkadaş ligi
- [x] Z17 (cekirdek/gif_yazici.gd uyarlanmış palet + LZW; maç sonu "Gol videosu" düğmeleri, 15 kare/sn yakalama, Resimler/SAHA FUTBOL) (14) Gol klibini video olarak kaydet/paylaş
- [x] Z18 (panel tur:muzik + test yonetim.json Arka plan müziği; Ses çalma listesi menü/maç; hava seçenekleri güncellendi) Admin arka plan müziği ekleyebilsin
- [x] Z19 (galeriden logo, logo1/logo2 ayrı, KitOnizleme, ayrıntılı renk seçici) Takım kurma: logo galeriden, logo renkleri ve forma renkleri ayrı, forma kiti önizlemesi, admin tema oluşturucusu gibi detaylı renk seçici
- [x] Z20 (ana sayfa iki sütun + kulüp durumu + 4 sütunlu kutucuk ızgarası; Lig alt sekmeleri; Takım 3 sütunlu ızgara) Menü arayüzü ve düğme düzeni yeniden

## 2026-12-19 23:01 isteği (Y)
- [x] Y1 Açılış: Godot açılış ekranı kapalı, Azat GAMES videosu (ogv) ilk sahne
- [x] Y2 Giriş ekranına "Godot Game Engine 4.6" logosu
- [x] Y3 Gol videosu galeriye inmiyor → kaldır (doğrulanamıyor)
- [x] Y4 Yapay zekâ duran topu çabuk kullanıyor → bekleme
- [x] Y5 Top koşu temposunda kontrolden çıkmasın (depar dokunuşu kısaltıldı)
- [x] Y6 Admin müzik: panelde görünmüyor; dosyadan seçme
- [x] Y7 Admin paneli komutları oyunlara ulaşmıyor → denetim ve düzeltme
- [x] Y8 (1) Alt lig, düşme/çıkma
- [x] Y9 (2) Avrupa kupası: lig fikstürü gibi, kendi marşı/teması/geçiş animasyonu; Saha Kupası kendi geçişi
- [x] Y10 (3) Teknik direktör kariyeri
- [x] Y11 (4) Altyapı akademisi + gözlemci
- [x] Y12 (6) Sahada sürükle-bırak kadro
- [x] Y13 (7) Maç içi anlık taktik
- [x] Y14 (8) Çalım hareketleri
- [x] Y15 (9) Koreografi + stadyumlar kapalı köşe + canlı TV yayını (0,3 sn gecikmeli, dört tarafta, saha dışında)
- [x] Y16 (11) Haber ve sosyal medya akışı (detaylı)
- [x] Y17 (12) Bilet ve mağaza fiyatlarını kullanıcı belirler
- [x] Y18 (14) Hava maç içinde yavaş yavaş değişir

## Not (2026-12-20): sonraki komutla birlikte düzelt
- [x] (2026-12-20 yapıldı) Kök veritabanı kuralı: uygulamaOzel.$app.$k doğrulamasına liste (hasChildren) desteği — testtekiyle aynı düzeltme; kök panelde müzik listesi gibi liste içeren ayarlar kaydedilemiyor. AZAT'ın bir sonraki komutuyla birlikte yapılacak (kök değişikliği → onaylı).
- [x] (2026-12-20) Telefon bildirimi: FCM eklentisi (oyun/android_ek), test APK Gradle ile; aktarıcı .github/workflows/oyun-bildirim.yml (5 dk). Kök için (AZAT 2026-12-20): kök sürüm onaylandığında com.azat.sahafutbol bildirim sistemini Claude kuracak — kök Firebase projesi saha-futbol'da Android uygulamasını (com.azat.sahafutbol) Claude ekler (hizmet hesabı FIREBASE_KOK_HIZMET ile), kok-apk.yml'e aynı Gradle/FCM adımı, aktarıcıya kök yolu (uygulamaBildirim/saha-futbol, kök DB) eklenir.

## 2026-12-20 04:08 isteği (W) — seçilenler: 3-4-6-7-8-9-10-12-14
- [x] W1 (3) Ezeli rakip: rekabet geçmişi, derbi atmosferi, özel haberler
- [x] W2 (4) Taraftar memnuniyeti — iyisiyle kötüsüyle detaylı (sonuç, fiyat, transfer, basın; coşku/destek/protesto/boykot, tribünde görünür)
- [x] W3 (6) Kupa müzesi (3D vitrin) ve kulüp tarihi — detaylı (sezon arşivi, rekorlar, efsaneler)
- [x] W4 (7) Transfer pazarlığı: teklif/karşı teklif, menajer, serbest kalma maddesi, transferin son günü
- [x] W5 (8) Sezon öncesi kamp + hazırlık turnuvası
- [x] W6 (9) Milli takım arası: çağrı, değer/moral, sakatlık riski
- [x] W7 (10) Hakem kişilikleri: sert/serbest, kart eğilimi, maç öncesi açıklama, tartışmalı karar haberleri
- [x] W8 (12) Kulüp finansı: bütçe, maaş tavanı, kredi, yönetim kurulu toplantısı
- [x] W9 (14) Otomatik maç özeti — detaylı ve özenli (en iyi anlar kurgulanır, spiker anlatımı, geçişler)
Kural: maç içinde ekrana olay yazısı yok (AZAT 2026-12-19). Önce test; kök onaysız değil.

## 2026-12-24 13:07 — AZAT: "Onay veriyorum herşeyi uygula" (KÖK DAHİL ONAYLI)
- [ ] K1 Bildirim göndericisi Cloudflare: gönderim anahtarının (Firebase hizmet hesabı) Cloudflare gizlisine de konması gerekiyor → AZAT onayı bekleniyor. Ara çözüm: GitHub aktarıcısı test+kök, geçerlilik 24 saat.
- [x] K2 Otomatik kalite (FPS'e göre) + canlı TV yükü
- [x] K3 Yana/çapraz koşuda ayak kayması
- [x] K4 (kök v1.1.0 yayımlandı, Uygulama Merkezi yayını AZAT'ta) Kök: kariyer kuralı, yonetim.json (yeni alanlar, takimlar kaldır), com.azat.sahafutbol FCM, kök APK
