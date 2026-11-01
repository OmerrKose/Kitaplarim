# 📚 Kitaplarım Projesi — Kapsam, Mühendislik Kuralları ve Yol Haritası

> **Proje Bileşenleri:**
> - **İstemci (Client):** Kitaplarım — iOS 17+ (SwiftUI, SwiftData, Swift Concurrency, WidgetKit, Live Activities)
> - **Sunucu (Backend):** KitaplarimBackend — .NET 10 Minimal API, Entity Framework Core, PostgreSQL
> - **Son Güncelleme:** 18 Ekim 2026

---

## 🎯 1. Proje Kapsamı (Project Scope)

### İstemci (iOS — Kitaplarım)
* **Kişisel Kütüphane Yönetimi:** Okunan, okunmakta olan, okunacak ve yarım bırakılan kitapların takibi; özel listeler, etiketler ve filtreler.
* **Okuma Seansı & Canlı Etkinlik:** Kronometre/zamanlayıcı ile okuma seansı, Dynamic Island & Kilit Ekranı Live Activity desteği.
* **OCR & Alıntı Yönetimi:** Apple Vision framework ile kamera veya fotoğraftan kitap alıntısı tarama ve kartvizit formatında paylaşma.
* **İstatistik & Analitik:** Yıllık okuma hedefleri, aylık bitirilen kitap/sayfa grafikleri, kategori dağılımları ve başarı rozetleri (badges).
* **WidgetKit Desteği:** Şu An Okunan, Günlük Alıntı ve Yıllık Hedef widget'ları.
* **Barkod Tarayıcı:** VisionKit `DataScannerViewController` ile EAN-13 ISBN barkod okuma ve toplu ekleme.

### Sunucu (Backend — KitaplarimBackend)
* **Katalog Arama Motoru:** PostgreSQL `pg_trgm` (trigram) GIN indeksleri ile Türkçe başlık ve yazar adlarında yazım hatası toleranslı (fuzzy) anlık arama (<10ms).
* **Barkod ISBN Sorgulama:** ISBN-10 ve ISBN-13 check-digit doğrulaması, çoklu ISBN dizisi (`text[]`) üzerinden anında eşleşme.
* **Offline-First Senkronizasyon:** `user_books` tablosu üzerinde `POST/GET /api/v1/sync` uç noktaları ile Last-Write-Wins çakışma çözümlü çift yönlü kütüphane yedekleme.

---

## 📐 2. Mühendislik İlkeleri ve Kod Yazım Kuralları

Bu kurallar, projenin 6 ay sonra da temiz, anlaşılır ve yüksek performanslı kalması için **kesin kurallar** olarak kabul edilir:

### 📁 A. Dosya ve Dizin Disiplini
1. **Gereksiz Dosya Açma (Zero File Proliferation):**
   - 10-20 satırlık küçük bir extension, enum, DTO veya helper için asla yeni bir `.swift` veya `.cs` dosyası oluşturulmaz.
   - İlgili modelin, servisin veya ekranın alt kısmına `// MARK: - ...` ile eklenir. Sadece bağımsız, geniş ve birden fazla yerde kullanılan büyük yapılar için yeni dosya açılır.
2. **Aşırı Büyük Dosyalardan Kaçınma (Single Responsibility):**
   - Bir SwiftUI görünümü 350-400 satırı aşıyorsa her şey tek `body` içine yığılmaz; mantıksal alt kartlara (`HeroCard`, `StatusSection`, `Row`) bölünerek `Views/Components/` altına taşınır.
   - Backend'de controller veya servisler şişirilmez; Minimal API route group'ları ayrık tutulur.
3. **Ölü Kod ve Artıkları Hemen Temizleme:**
   - Kullanılmayan prototipler, test dosyaları, artık ihtiyaç duyulmayan API istemcileri (örn. silinen dış servis dosyaları) projede "belki lazım olur" diye tutulmaz, hemen temizlenir.

### ⚡ B. Performans & Bellek (SwiftUI & Swift Concurrency)
1. **Render İçinde Ağır İşlem Yasaktır:**
   - SwiftUI `body` veya `computed property` içinde her render döngüsünde O(n) String dizisi oluşturulmaz (`allBooks.map` yerine `widgetFingerprint` gibi hafif hash'ler kullanılır).
   - Arama sözlükleri veya filtre indeksleri her body çağrısında baştan kurulmaz; `@State` ile önbelleğe alınıp sadece veri boyutu değiştiğinde güncellenir.
2. **Modern Concurrency Standartları:**
   - Eski Objective-C mirası `DispatchQueue.main.asyncAfter` kesinlikle kullanılmaz. Zamanlamalar `Task { @MainActor in try? await Task.sleep(...) }` ile yapılandırılmış ve iptal edilebilir (cancellable) olmalıdır.
   - Ağ çağrıları ve arka plan işleri için `actor` ve `async/await` kullanılır; UI güncellemeleri `@MainActor` ile güvenceye alınır.
3. **Bellek Sızıntısı (Retain Cycle) Koruması:**
   - Closure ve timer yapılarında UIKit / AVFoundation delegasyonlarında her zaman `[weak self]` kullanılır.

### 🛡 C. Backend & Veritabanı Kuralları (.NET & PostgreSQL)
1. **Sıfır SQL Injection / Wildcard Enjeksiyonu:**
   - EF Core `EF.Functions.ILike` sorgularında kullanıcıdan gelen metinler doğrudan interpolasyon yapılmaz; `%`, `_` ve `\` karakterleri `EscapeLikePattern` ile kaçışlanır.
2. **Salt-Okunur Sorgularda `AsNoTracking` Zorunludur:**
   - Sadece istemciye JSON dönen listeleme ve senkronizasyon okuma sorgularında EF Core change-tracker devre dışı bırakılır (`AsNoTracking()`).
3. **Eşzamanlılık (Concurrency) ve Yarış Durumu Koruması:**
   - Veritabanı ekleme/güncelleme (Upsert) işlemlerinde benzersiz anahtar çakışması (`DbUpdateException`) yakalanıp kontrollü olarak retry edilmelidir.
4. **Log Tablosu Şişirmeme İlkesi:**
   - Sistem ve HTTP logları ana PostgreSQL veritabanında tablo olarak TUTULMAZ; Serilog ile dönen dosyalara veya harici log toplayıcıya yazılır.

### 🌐 D. Kullanıcı Deneyimi & Hata Yönetimi Prensibi
1. **Hataları Sessizce Yutmama (No Silent Failures):**
   - Ağ bağlantısı koptuğunda veya sunucuya erişilemediğinde boş liste `[]` dönülüp kullanıcı yanıltılmaz. UI katmanına gerçek ağ hatası fırlatılır ve "Tekrar Dene" butonu sunulur.
2. **Offline-First Prensibi:**
   - Cihazdaki SwiftData kütüphanesi ana gerçeklik kaynağıdır. Kullanıcı internetsizken bile 0ms gecikmeyle okuma yapabilir, sayfa ilerletebilir. Ağ geldiğinde arka planda senkronizasyon tamamlanır.

---

## 📌 3. Gelecek Geliştirme Yol Haritası (Roadmap — 2026-11-01 güncel)

Sıra önceliği gösterir. Her faz kendi commit'i ve (gerekiyorsa) sunucu dağıtımıyla kapanır.

### Faz A: Cihaz Testi ve Operasyon (şimdi)
* Gerçek iPhone'da test turu: barkod + flaş + bip, aksansız arama ve sayfalama, detay sayfası (küçülen kapak, satır içi ilerleme), ödünç + hatırlatma, seri, seans → seri/günlük hedef, listeye çoklu ekleme, CSV dışa/içe aktarma, ekran kapalıyken bağlantının geri gelmesi.
* Sunucuda `deploy/server-setup.sh` bir kez `sudo` ile çalıştırılır (günlük log döndürme LaunchDaemon'ı kurulur).
* Sunucu Wi-Fi'ı zayıf (−75 dBm): USB-C Ethernet veya 5 GHz.
* Otomatik veritabanı yedeği: günlük `pg_dump -Fc` → `~/KitaplarimData/backups/` (14 gün), haftalık geliştirme Mac'ine `rsync`, ayda bir `pg_restore` provası.

### Faz B: Katalog Veri Kalitesi (backend)
* Kurallı temizlik (`backfill-metadata` adımları + ingest kuralları): Türkçe baskıda Kiril yazar adını eleme/Türkçe karşılığına eşleme, yazar ↔ yayınevi yer değiştirmesini düzeltme ("Yayınları/Yayınevi" sezgisi), ISBN kontrol hanesi doğrulama, aynı eserin mükerrer baskılarını tek eserde gruplama, yalnızca onaylı Türkçe tür listesi.
* Boş `language` alanlarını Türkçe harf/yayınevi/ISBN öneki sinyalleriyle doldurma (%44 boş).
* İkinci veri kaynağı kararı: ISBNdb (ücretli) veya anahtarlı Google Books; alan bazlı birleştirme (açıklama/kapak/tür ikinci kaynaktan).
* Kapak görsellerini sunucuda saklama (Open Library'ye bağımlılığı azaltma).

### Faz C: Kalan Teknik Borç (iOS)
* `BookDetailView.swift` (~830 satır) bölümlere ayrılır (ödünç, listeler, araç çubuğu, başlık).
* `Localizable.xcstrings` kaynak dili `tr` yapılır; anahtar şeması düzenlenir.
* `ListRow` içindeki `AsyncImage` → `CachedAsyncImage`.
* Çökme raporlama (Sentry vb.) — yayın öncesi.

### Faz D: Sesli Okuma — "Kitaplarım Okuyucu"
Hedef: Apple Books benzeri okuma + Storytel benzeri dinleme, ama **yalnızca hukuken okunabilir metinlerle**.
* **D1 — Kullanıcının kendi DRM'siz dosyaları:** EPUB/PDF/TXT "Dosyalar"dan içe aktarılır, cihazda (uygulama Documents) saklanır → çevrimdışı çalışır, sunucuya gönderilmez (telifli dosyayı başkası adına barındırmamak için). Okuyucu: Readium Swift Toolkit (BSD-3; EPUB/PDF görüntüleme, konum, vurgulama, yerleşik TTS). Ses: `AVSpeechSynthesizer` Türkçe sesleri (ücretsiz, cihaz içi, gelişmiş ses indirilebilir); hız, uyku zamanlayıcı, okunan cümle vurgusu, kilit ekranı/Now Playing kontrolleri (Background Modes: Audio). Dinlenen/okunan sayfa kitabın ilerlemesine, seanslara ve günlük okuma kaydına yazılır.
* **D2 — Kamu malı Türkçe eserler kitaplığı:** FSEK'e göre koruma, eser sahibinin ölümünü izleyen yıldan başlayarak 70 yıl sürer; bu sürenin dolduğu yazarların özgün Türkçe metinleri (ör. Vikikaynak, Project Gutenberg kaynaklı) sunucuda haklar meta verisiyle (`rights_status`, kaynak, lisans, doğrulama tarihi) küratörlü tutulur; EPUB indirilir ve cihazda önbelleğe alınır. **Çeviriler çevirmenin ömrü + 70 yıl ayrıca korunur** — yabancı klasiklerin Türkçe çevirileri çoğunlukla dahil edilemez. Her eser yayından önce elle doğrulanır.
* **D3 — Daha doğal ses (opsiyonel):** Sunucuda açık kaynak Piper TTS ile yalnızca kamu malı metinler için önceden ses dosyası üretimi; ses modeli lisansları ayrı kontrol edilir. Ticari bulut TTS (Azure/Google) kitap başına maliyetlidir.
* **Kapsam dışı (hukuki risk):** Telifli kitapların dijital kopyalarını internetten bulma, sunucuda barındırma veya dağıtma; DRM'li dosyaları açma; Internet Archive/Open Library "ödünç" kopyaları (ABD'de Hachette v. Internet Archive davası yayıncılar lehine sonuçlandı).

### Faz E: Ticarileşme (karar noktası — hukuki danışmanlık gerekir)
* Telifli e-kitap/sesli kitap **satışı**, yayınevleriyle lisans/dağıtım sözleşmesi, DRM (ör. Readium LCP), ödeme altyapısı, şirket/vergi ve KVKK uyumu gerektirir; bu, kütüphane uygulamasından ayrı bir iş modelidir (Storytel, Apple Books ile rekabet).
* Önerilen sıra: (1) uygulama içi premium özellikler (okuyucu, gelişmiş istatistik, tema) için abonelik/tek seferlik ödeme — App Store In-App Purchase; (2) kitap satın alma için yayınevi/kitapçı yönlendirme (affiliate) bağlantıları; (3) ancak kullanıcı tabanı oluşursa yayınevleriyle lisans görüşmesi.

### Faz F: Hesap ve Topluluk
* **Kimlik doğrulama:** `users` tablosu (`id`, `email`, `apple_user_id`, `display_name`, `created_at`); `user_books.user_id` (nullable), `device_id` korunur. Claim pattern: girişte `UPDATE user_books SET user_id = @UserId WHERE device_id = @DeviceId AND user_id IS NULL`. Çoklu cihaz eşitlemesi.
* **Topluluk destekli katalog düzeltme:** `book_edit_proposals` (alan, eski/yeni değer, öneren, durum); detayda "Hatalı Bilgi Bildir"; 3 bağımsız aynı düzeltme → otomatik onay.
* **Barındırma:** Kullanıcı sayısı artarsa Mac'ten bağımsız sunucuya geçiş (bkz. Bölüm 4).

### 🏁 Son Adım: Apple Developer Program Hesabı Gerektirenler
Ücretsiz Apple hesabıyla çalışmayan yetenekler; hesap açıldığında bu sırayla eklenir:
1. **iCloud Drive yedekleme:** Entitlement (`com.apple.developer.icloud-container-identifiers`, `icloud-services: CloudDocuments`, `ubiquity-container-identifiers` → `iCloud.com.omerkose.Kitaplarim`) + Info.plist `NSUbiquitousContainers` (public, ad "Kitaplarım"). Uygulama kodu iOS `4fb054b` commit'inde hazırdı (`CloudBackupService.resolveICloudDriveFolderURL`, ana thread dışında çözümleme). `AppModelContainer` içindeki `cloudKitDatabase: .none` **korunmalı**: iCloud yetkisi eklendiğinde SwiftData CloudKit eşitlemesini kendiliğinden açmaya çalışır ve uygulama açılışta çöker.
2. **Push bildirimleri (APNs, `aps-environment`):** Yalnızca sunucudan tetiklenen bildirim gerekirse (ör. topluluk düzeltmesi onaylandı). Günlük okuma ve ödünç hatırlatmaları **yerel bildirim** olduğu için hesap gerektirmez ve şu an çalışır.
3. **TestFlight / App Store dağıtımı**, **Sign in with Apple** (Faz F), **In-App Purchase** (Faz E).

---

## 📌 4. Barındırma (Self-Hosting) ve Çoklu Kullanıcı Ölçekleme Stratejisi

### 🍏 A. MacBook Air ile Evde Barındırma (Home Server) — Devreye Alındı ✅
* **Mevcut Durum:** macOS 12.7.6 (Monterey) x86_64 MacBook Air dedicated ev sunucusu olarak devreye alındı (`192.168.1.200:5050`).
* **Mimari:**
  - **Veritabanı:** Postgres.app 16 binary'leri, veri dizini `~/KitaplarimData/pg16` (`pg_trgm` GIN indeksleri, `kitaplarim_catalog`). RAM: ~16 MB.
  - **Backend Servisi:** .NET 10 Minimal API self-contained `osx-x64` derlemesi (`~/KitaplarimBackend`). RAM: ~102 MB.
  - **Servis Yönetimi:** `/Library/LaunchDaemons` (`com.omerkose.postgres16`, `com.omerkose.kitaplarimbackend`, `UserName omer`): oturum açılmadan açılışta başlar, KeepAlive ile çökünce yeniden kalkar. Kurulum: `KitaplarimBackend/deploy/server-setup.sh`, dağıtım: `deploy/deploy.sh`.
  - **Donanım Avantajı:** Dahili batarya kesintisiz güç kaynağı (UPS) görevi görür.
  - **Güç Ayarları:** `pmset disablesleep 1`, `sleep 0` (kapak kapalıyken çalışma) ve `autorestart 1` (elektrik gelince otomatik açılış).
  - **Güvenlik:** macOS uygulama güvenlik duvarı açık, SSH yalnızca `omer` + anahtar ile. PostgreSQL logları `logging_collector` ile 7 günlük döner; backend logu Serilog'a (Faz 3) kadar dönmez.
* **Uzaktan Erişim:** Modemde port açmadan **Cloudflare Tunnel (`cloudflared`)** veya **Tailscale** ile ücretsiz, güvenli ve CGNAT engeline takılmayan erişim sağlanır.
---

### 🚀 B. İleride Çok Sayıda Kullanıcı Olursa Ne Olur? (Ölçekleme Kılavuzu)

Uygulamanın mimarisi **Offline-First** (Çevrimdışı-Öncelikli) tasarlandığı için sunucu yükü geleneksel web uygulamalarına göre **%80-90 daha düşüktür**. Çünkü kullanıcı sayfayı her çevirdiğinde sunucuya istek gitmez; sadece ara sıra biriken delta paketler (`/api/v1/sync`) eşitlenir.

#### 1. Aşama: Kişisel / Aile / Arkadaşlar (1 – 100 Kullanıcı)
* **Altyapı:** 1 adet Raspberry Pi 5 (4GB/8GB) + SSD + Cloudflare Tunnel.
* **Durum:** Pi 5, optimize edilmiş .NET 10 Minimal API ve PostgreSQL ile bu yükü işlemciyi %5 bile zorlamadan saniyede <5ms yanıt süresiyle kaldırır. Elektrik maliyeti aylık ~15-20 TL'dir.

#### 2. Aşama: Küçük Topluluk / Erken Büyüme (100 – 10.000 Kullanıcı)
* **Darboğaz:** Bu aşamada sınır Raspberry Pi'nin işlemcisi değil, **evinizin internet altyapısıdır**:
  - Ev internetlerindeki düşük yükleme (Upload) hızı eşzamanlı isteklerde tıkanıklık yaratır.
  - Evdeki elektrik kesintisi veya modem resetlenmesi hizmet kesintisine (downtime) yol açar.
* **Çözüm (Buluta Taşınma - Lift & Shift):**
  - Raspberry Pi üzerindeki `docker-compose.yml` dosyası, hiçbir kod değişikliği yapılmadan doğrudan ucuz bir Linux Bulut Sunucusuna (VPS) kopyalanır.
  - **Örnek VPS Sağlayıcıları:** Hetzner Cloud (aylık ~4–5 € - ARM64 Ampere işlemciler) veya DigitalOcean Droplet (~6 $/ay).
  - Tek komutla (`docker compose up -d`) sistem bulutta 7/24 %99.9 kesintisiz çalışmaya başlar.

#### 3. Aşama: Yüksek Trafik / App Store Hiti (10.000 – 100.000+ Kullanıcı)
* **Altyapı Dönüşümü (Dağıtık Mimari):**
  1. **Veritabanı Ayrıştırma:** PostgreSQL, uygulama sunucusundan ayrılıp yönetilen (managed) bir servise taşınır (örn: Supabase, Neon Serverless Postgres veya AWS RDS).
  2. **Statik Görsel Depolama (CDN):** Kitap kapak görselleri veritabanından veya sunucu diskinden çıkarılıp **Cloudflare R2** veya **AWS S3** gibi sınırsız bant genişliği sunan CDN depolama havuzlarına aktarılır.
  3. **Yatay Ölçekleme (Horizontal Scaling):** .NET 10 Minimal API stateless (durumsuz) çalıştığı için gelen yük arttıkça container sayısı (Docker instances) 2'ye, 4'e veya 8'e kolayca katlanır.

---

## 📌 5. Tamamlanan Geliştirmeler Özeti (Changelog)
- [x] **Dış API Temizliği:** Google Books ve Open Library istemci bağımlılıkları tamamen söküldü; iOS sadece kendi yerel backend'ine bağlandı.
- [x] **Kapak Görseli JSON Fix:** `BookItem` içindeki `thumbnailURL` anahtarı düzeltildi, kapaklar görünür hale getirildi.
- [x] **Arama UX'i:** 3 karakterden az aramalarda yanlış "Sonuç bulunamadı" yerine "Arama Yapılıyor..." imleç yönlendirmesi eklendi.
- [x] **Arama Satırı Hitbox:** Arama listesindeki satırların boşluklarına tıklandığında da detay ekranının açılması sağlandı (`.contentShape(Rectangle())`).
- [x] **Offline-First Sync:** `user_books` tablosu, `POST/GET /api/v1/sync` uç noktaları ve iOS `LibrarySyncService` (`NWPathMonitor` destekli) hayata geçirildi.
- [x] **Settings Entegrasyonu:** Ayarlar ekranına canlı senkronizasyon durumu ve manuel "Şimdi Eşitle" butonu eklendi.
- [x] **Ölü Kod Tasfiyesi:** İçi boş deprecated servis dosyaları (`GoogleBooksAPI.swift`, `OpenLibraryAPI.swift`, `OpenLibraryModels.swift`) silindi, dokümantasyon güncellendi.
- [x] **BookDetailView Silme Aksiyonu:** Kitap detay sayfasına kırmızı tehlike bölgesi butonu, navigation menu kısayolu ve onay diyaloğu (`confirmationDialog`) eklendi.
- [x] **Çift Yönlü Sync & Tombstone Desteği:** `LibrarySyncService` sunucudan gelen delta güncellemelerini (`reconcileServerChanges`) işler hale getirildi; silinen kitaplar tombstone kuyruğuna alınarak sunucuya aktarıldı.
- [x] **iCloud Seans Yedeği:** `CloudBackupService` yedeğine `ReadingSession` (süre, okunan sayfalar, seans tarihi) serileştirme/geri yükleme yeteneği kazandırıldı.
- [x] **Backend Paket Sürüm Hijyeni:** EF Core ve Relational paketleri `10.0.12` sürümüne sabitlendi, MSB3277 derleme uyarısı sıfırlandı.
- [x] **Editoryal Görsel Kimlik & 4 Sekmeli Navigasyon:** Parşömen/bordo tema (`Theme.swift`), ekslibris rozet mühürleri (`BadgesGridSection.swift`) ve `Kitaplık · Listeler · Okuma · Ara` sekme yapısı (`ContentView.swift`) devreye alındı.
- [x] **Batch Sync & Yedekleme Tekilleştirme:** Sunucu senkronizasyonunda `ToDictionaryAsync` ile toplu sorgulama, client-echo filtreleme ve iCloud yedeğinde ISBN/Başlık+Yazar çakışma kontrolü eklendi (`dbfdcd7`, `4cd9832`).
- [x] **Widget & Live Activity Yenilemesi:** `CurrentlyReadingWidget`, `ReadingGoalWidget` ve `DailyQuoteWidget` (`Small/Medium/Large`) sıcak kağıt gradyanı, özel kapsül ilerleme çubukları ve kapak önbelleklemesi ile yeniden tasarlandı; `ReadingSessionLiveActivity` Dynamic Island yerleşimi, `timerReferenceDate` sayacı ve çift yönlü seans senkronizasyonu düzeltildi.
- [x] **Kitap Detay & Ana Sayfa UX İyileştirmeleri:** Kitap detay sayfasına yatay kaydırılabilir özet şeridi, interaktif sayfa `Slider` + adım kontrolleri ve kart tabanlı not/liste bölümleri eklendi; ana sayfada son 10 kitap gösterimi + **"Tüm Kitapları Gör"** tam katalog ekranı ve 10 saniyede bir otomatik kontrol yapan kalıcı bağlantı durumu bandı devreye alındı.
- [x] **Backend & Veritabanı Sertleştirme:** `user_books` `(device_id, id)` bileşik anahtar migration'ı (`HardenSchemaAndCompositeKey`), `authors_text` GIN trigram indeksi, `enrichment_attempts` sınırı (maks. 3), `/health` veritabanı kontrolü, `RateLimiter` ve `Dockerfile` / `docker-compose.yml` eklendi.
- [x] **Arama & Katalog (2026-10):** Sayfalama (`limit`/`offset`), Türkçe öncelikli ve aksansız arama (`search_text` + GIN trigram), tür/dil normalizasyonu sunucuda, Türkçe başlık düzeltici (Deniz Yüret deasciifier, MIT), single-flight Open Library istekleri, `migrate` komutu, çıktı önbelleği, log döndürme.
- [x] **iOS Mimari (2026-10):** Özellik bazlı klasör düzeni, arka plan `@ModelActor` deposu, senkronizasyon servisinin bölünmesi, uygulama/widget ortak kaynakları, `os.Logger`, AVFoundation barkod tarayıcı (flaş donması çözüldü).
- [x] **Yeni Özellikler (2026-10):** Ödünç takibi, okuma serisi ve günlük sayfa hedefi, yerel hatırlatmalar, tahmini bitiş tarihi, seri/cilt sırası, tarama bip sesi, Goodreads uyumlu CSV dışa aktarma, sunucu tarafında CSV içe aktarma önizlemesi, listeye çoklu kitap ekleme.
- [x] **UX (2026-10/11):** Küçülerek üst çubuğa yerleşen kapak, satır içi ilerleme düzenleme, sade ayarlar metinleri, tema değişiminin açık sayfalara anında yansıması, kompakt bağlantı şeridi, sadeleştirilmiş akışlar.
