# Wired Intel için ortak NPC davranışları

TASK-5.11 uygulama planı. Bu belge hedef mimariyi anlatır. Durum, bağımlılıklar ve kabul testleri Backlog.md içinde tutulur.

## Tasarım

Bot, autopilot, companion ve monster aynı AutonomousBrain üzerinden karar verir. Rol ve model yalnızca kullanılabilir eylemleri sınırlar. Character Lua dosyaları profili, yetenekleri ve klip eşlemelerini taşır. q3now gamesv karar, çarpışma ve hasar otoritesidir. gamecl pozları ve efektleri üretir. Wired motoruna oyuna özel bağımlılık eklenmez.

- Unreal [StateTree](https://dev.epicgames.com/documentation/en-us/unreal-engine/overview-of-state-tree-in-unreal-engine) ve [EQS](https://dev.epicgames.com/documentation/en-us/unreal-engine/environment-query-system-overview-in-unreal-engine) örneğindeki gibi algı, hafıza, hedef seçimi ve konum sorgularını ayır. Kişilik ve duygular hedef puanlarını etkiler.
- [Source görevleri](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/ai_basenpc_schedule.cpp) gibi her eylem ilerleme, bitiş, başarısızlık ve kesinti kurallarına sahip olsun. Script, emir ve otonom karar aynı anda hareket yazamasın.
- [F.E.A.R.](https://www.gamedevs.org/uploads/three-states-plan-ai-of-fear.pdf) yaklaşımıyla GOAP seçilen hedefe giden adımları gerektiğinde kursun. Planlayıcı her karede çalışmasın.
- [DOOM](https://www.gdcvault.com/play/1024186/Bringing-Hell-to-Life-AI) örneğindeki tam gövde saldırılarında hazırlık, temas ve toparlanma oyuncu tarafından okunabilsin. Klip değişse bile oyun olayı tek kez tüketilsin.

## Uygulama sırası

İlk adım TASK-5.11.1.1. TASK-41.2 klasik Q1 uyumluluğunu korur. Gelişmiş profil isteğe bağlıdır. İlk iki eylem geçince iskelet çalışması bağımsız yürüyebilir. GOAP için iskelet gerekmez.

### TASK-5.11.1 — Kesilebilir eylemler

- TASK-5.11.1.1 — Soldier atışını ortak eylem yürütücüsüne bağla
- TASK-5.11.1.2 — Dog sıçrayışını kayıt ve kesintiler boyunca koru
- TASK-5.11.1.3 — Ortak eylemi bot ve companion emirlerine bağla

Soldier atışını ve Dog sıçrayışını eski zamanlamayla kaydet, kes ve sürdür.

### TASK-5.11.2 — Algı ve ortak hafıza

- TASK-5.11.2.1 — Ajanın gözlemlerini süreli bellekte sakla
- TASK-5.11.2.2 — Görüş, ses ve hasarı araştırma davranışına bağla

Görüş kaybını, sesle araştırmayı ve unutmayı iki bağımsız ajanla doğrula.

### TASK-5.11.3 — Taktiksel konum, saklanma ve pusu

- TASK-5.11.3.1 — Recast üzerinde taktiksel noktaları sırala
- TASK-5.11.3.2 — Tehditten saklan veya güvenli yönde kaç
- TASK-5.11.3.3 — Gizli yaklaşarak pusu kur

Siperli ve açık iki odada saklanma, kaçış ve pusuyu tekrarla.

### TASK-5.11.4 — Dinamik kişilik ve duygular

- TASK-5.11.4.1 — Lua kişilik profillerinden bireysel özellikler üret
- TASK-5.11.4.2 — Korku, öfke, stres ve morali olaylardan güncelle
- TASK-5.11.4.3 — Panik ve cinnet geçişlerini sınırla

Aynı tehdide farklı kişiliklerle verilen tepkileri sabit tohumla yeniden üret.

### TASK-5.11.5 — Utility AI ve hiyerarşik kararlar

- TASK-5.11.5.1 — Hedefleri yetenek ve kişiliğe göre puanla
- TASK-5.11.5.2 — Görev bağlılığını ve acil kesintileri uzlaştır

Karar izinde seçilen hedefi, alternatif puanlarını ve kesinti gerekçesini karşılaştır.

### TASK-5.11.6 — Koordineli squad taktikleri

- TASK-5.11.6.1 — Squad bilgisini ve taktiksel konumları paylaş
- TASK-5.11.6.2 — Baskı ateşi, kuşatma ve yeniden gruplanmayı yönet

Üç ajanla lider kaybı ve rota kapanması altında koordineli saldırıyı doğrula.

### TASK-5.11.7 — İskelet animasyonu ve eylem senkronu

- TASK-5.11.7.1 — Anlamsal eylemleri MDL ve IQM kliplerine eşle
- TASK-5.11.7.2 — Hareket, gövde, bakış ve tepki katmanlarını harmanla
- TASK-5.11.7.3 — Ayak IK ve kök hareketini çarpışmayla uzlaştır

Aynı saldırıyı MDL ve iskeletli modelde hem görsel olarak hem sunucu event iziyle karşılaştır.

### TASK-5.11.8 — Dinamik eylem planlama ve bütünleşik test

- TASK-5.11.8.1 — GOAP ile sınırlı çok adımlı plan kur
- TASK-5.11.8.2 — Değişen koşullarda planı iptal edip yeniden kur
- TASK-5.11.8.3 — Klasik ve gelişmiş profilleri birlikte doğrula

E1M1 klasik karşılaştırmasını ve gelişmiş squad senaryosunu maliyet raporuyla birlikte tamamla.

## Zamanlama ve riskler

Klasik Q1 kararları 10 Hz kalır. Gelişmiş profil için başlangıç deneyinde duygu ve strateji 2–5 Hz, taktik 5–10 Hz, algı 10–20 Hz çalışır. Hasar olayla iletilir. Hareket sunucu adımında, görsel poz her çizim karesinde güncellenir. Bunlar ölçümle ayarlanacak başlangıç değerleridir.

Her aşamada odak testini, native ve WASM derlemelerini ve ilgili oyun senaryosunu doğrula. Sabit tohumla aynı olay izini tekrar üret. Yük altında aday, trace ve arama düğümü sayılarını ajan başına sınırla. E1M1 referansını değişiklik öncesinde kaydet. Yeni bütçeleri ölçerek belirle. Model denemelerinde dağıtım izni olan test varlıklarını kullan.
