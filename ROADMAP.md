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

## 📌 3. Gelecek Geliştirme Yol Haritası (Roadmap)

### Faz 1: Gerçek Kullanıcı Profili ve Kimlik Doğrulama (Auth & Users Tablosu)
* **`users` Tablosu:** `id` (UUID), `email`, `apple_user_id`, `password_hash`, `display_name`, `avatar_url`, `created_at`.
* **`user_books` Genişletmesi:** `user_id UUID REFERENCES users(id)` kolonu eklenir (nullable). `device_id` korunur.
* **Claim Pattern (Veri Kaybetmeme):** Kullanıcı uygulamayı oturumsuz kullanırken `device_id` ile senkronize olur. Giriş yaptığı an `UPDATE user_books SET user_id = @UserId WHERE device_id = @DeviceId AND user_id IS NULL;` sorgusuyla anonim veriler hesabına bağlanır.
* **Çoklu Cihaz:** iPhone ve iPad aynı hesapla oturum açtığında kütüphane anlık eşitlenir.

### Faz 2: Topluluk Destekli Katalog Düzeltme (Vikipedi Mantığı)
* **`book_edit_proposals` Tablosu:** Kitap ID, önerilen alan adı, eski değer, yeni değer, öneren kullanıcı, onay durumu (`pending`, `approved`, `rejected`).
* **iOS Arayüzü:** Kitap detayından "Hatalı Bilgi Bildir / Düzelt" butonu.
* **Otomatik Konsensüs:** Aynı düzeltmeyi 3 bağımsız kullanıcı yaparsa admin beklemeden ana `books` tablosu güncellenir.

### Faz 3: Kurumsal Loglama ve Gözlemlenebilirlik
* **Backend:** Serilog entegrasyonu; günlük dönen txt dosyaları (`logs/app-YYYY-MM-DD.log`).
* **iOS:** Apple OSLog ve canlı sürümde Crashlytics / Sentry entegrasyonu.

### Faz 4: Zenginleştirilmiş Veri Kaynakları & CDN
* Türkçe kitaplar için ISBN bazlı ek veri kazıyıcıları.
* Kapak resimleri için yerel/S3 statik dosya depolama (dış Open Library sunucularına bağımlılığı sıfırlama).

### Faz 5: Barındırma ve Dağıtım (Deployment)
* Mac bağımlılığını sonlandırıp 7/24 kesintisiz hizmet veren bağımsız bir sunucuya geçiş (Raspberry Pi veya Linux VPS).

---

## 📌 4. Barındırma (Self-Hosting) ve Çoklu Kullanıcı Ölçekleme Stratejisi

### 🍓 A. Raspberry Pi ile Evde Barındırma (Home Server)
* **Mevcut Durum:** Donanım henüz temin edilmedi. Satın alım aşamasında aşağıdaki özellikler referans alınmalıdır.
* **Önerilen Donanım Modelleri:**
  1. **En İdeal Tercih: Raspberry Pi 5 (4GB veya 8GB RAM)**
     - 2.4 GHz 4 çekirdekli 64-bit ARM Cortex-A76 işlemci (Pi 4'ten 2-3 kat daha hızlı).
     - PCIe 2.0 desteği: NVMe M.2 SSD takılabilir. PostgreSQL veri yazma ve trigram arama hızını zirveye taşır.
  2. **Bütçe Dostu Alternatif: Raspberry Pi 4 Model B (4GB RAM)**
     - 1.5 GHz 4 çekirdekli Cortex-A72 işlemci; kişisel kullanım ve küçük çaplı eşitlemeler için yeterlidir.
* **Kritik Donanım Tavsiyesi (Çok Önemli):**
  - **MicroSD kart KULLANILMAMALIDIR.** PostgreSQL sürekli yazma-okuma yaptığı için microSD kartlar 3-6 ay içinde yavaşlar veya bozulur.
  - **USB 3.0 SSD** veya Pi 5 için **NVMe SSD HAT + M.2 NVMe SSD (128GB - 256GB)** tercih edilmelidir.
  - Orijinal Raspberry Pi güç adaptörü (Pi 5 için 27W USB-C, Pi 4 için 15W USB-C) voltaj dalgalanmalarını önlemek için şarttır.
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
