# 🐾 PetCare – Evcil Hayvan Bakım ve Takip Uygulaması

**PetCare**, evcil hayvan sahiplerinin dostlarına ait profil bilgilerini, günlük mama ve su tüketimlerini, kilo gelişimlerini ve aşı/veteriner/ilaç/banyo takvimlerini tek bir yerden, internet bağlantısına ihtiyaç duymadan (**Offline-First**) takip etmelerini sağlayan Flutter tabanlı mobil uygulamadır.

> **Ders Bilgisi:** İstanbul Medeniyet Üniversitesi – Bilgisayar Mühendisliği Bölümü  
> **Ders:** Mobil Programlama Dersi Final Projesi  
> **Ders Sorumlusu:** Dr. Öğr. Üyesi Muhammet Sinan BAŞARSLAN  
> **Dönem:** 2026–2027 Güz Dönemi

---

# PetCare Mobile – Görev Dağılımı ve Git Çalışma Düzeni

## 1. Git Branch Yapısı

Projede herkes kendi görevine ait branch üzerinde çalışacak. `main` ve `dev` branch'lerine doğrudan kod gönderilmeyecek.

| Branch | Kullanım amacı |
|---|---|
| `main` | Tamamlanmış, test edilmiş ve sunuma hazır sürüm |
| `dev` | Üç kişinin geliştirmelerinin birleştirildiği entegrasyon branch'i |
| `feat/core-profile` | Kişi 1 – Veritabanı, temel mimari ve hayvan profili |
| `feat/home-stats` | Kişi 2 – Ana ekran, günlük takip, istatistik ve ayarlar |
| `feat/calendar-notif` | Kişi 3 – Bakım takvimi, aşı şablonu ve bildirimler |

### Branch oluşturma ve çalışma sırası

**İlk aşama – Kişi 1:**

Mevcut GitHub deposu üzerinden `dev` branch'i oluşturulacak:

```bash
git switch -c dev
git push -u origin dev
```

Ardından kendi çalışma branch'i oluşturulacak:

```bash
git switch -c feat/core-profile
```

Kişi 1 öncelikle aşağıdaki ortak altyapıyı hazırlayacak:

- `pubspec.yaml` ve gerekli paketler
- Dört veri modeli
- SQLite veritabanı bağlantısı
- Dört tablonun oluşturulması

Bu aşama tamamlandığında `feat/core-profile` üzerinden `dev` branch'ine Pull Request açılacak.

**İkinci aşama – Kişi 2 ve Kişi 3:**

Ortak altyapı `dev` branch'ine birleştirildikten sonra diğer kişiler projeyi klonlayıp kendi branch'lerini oluşturacak.

Kişi 2:

```bash
git clone https://github.com/Zeynep-2525/petcare_mobile.git
cd petcare_mobile
git switch dev
git pull origin dev
git switch -c feat/home-stats
git push -u origin feat/home-stats
```

Kişi 3:

```bash
git clone https://github.com/Zeynep-2525/petcare_mobile.git
cd petcare_mobile
git switch dev
git pull origin dev
git switch -c feat/calendar-notif
git push -u origin feat/calendar-notif
```

### Günlük Git çalışma kuralları

1. Herkes yalnızca kendi sorumluluğundaki dosyalarda çalışacak.
2. Çalışan küçük parçalar düzenli olarak commit edilecek.
3. Değişiklikler önce kişinin kendi branch'ine push edilecek.
4. Tamamlanan özellikler için GitHub üzerinden hedef branch'i `dev` olan Pull Request açılacak.
5. Birleştirme öncesinde değişiklikler kontrol edilip mümkünse diğer ekip üyelerinden biri tarafından incelenecek.
6. Yeni çalışmaya başlamadan önce `dev` üzerindeki güncel değişiklikler kendi branch'ine alınacak.

Branch güncelleme:

```bash
git fetch origin
git merge origin/dev
```

Commit örneği:

```bash
git add .
git commit -m "feat: implement pet profile screen"
git push
```

**Önemli:** `main` yalnızca proje bütünleşik olarak test edildikten sonra güncellenecek.

---

# 2. Kişi Bazlı Görev Dağılımı

## KİŞİ 1 – Çekirdek Mimari, Veritabanı ve Hayvan Profili

**Branch:** `feat/core-profile`

### Sorumlu olduğu dosyalar

```text
pubspec.yaml

lib/
├── models/
│   ├── pet.dart
│   ├── weight_log.dart
│   ├── care_event.dart
│   └── daily_log.dart
├── services/
│   ├── database_helper.dart
│   └── image_service.dart
├── database/
│   └── pet_dao.dart
├── providers/
│   └── pet_provider.dart
├── screens/
│   └── profile/
│       ├── profile_screen.dart
│       ├── pet_detail_screen.dart
│       └── pet_form_screen.dart
└── widgets/
    ├── pet_avatar.dart
    └── empty_state.dart
```

### Yapılacak teknik işler

**1. Proje kurulumu ve bağımlılıklar**

- `pubspec.yaml` içerisinde gerekli paketlerin eklenmesi:
  - `sqflite`
  - `path`
  - `provider`
  - `flutter_local_notifications`
  - `timezone`
  - `table_calendar`
  - `fl_chart`
  - `image_picker`
  - `path_provider`
  - `intl`
- Gerekli asset yollarının tanımlanması.
- `flutter pub get` ile bağımlılıkların yüklenmesi.

Paket sürümleri proje ortamıyla uyumlu seçilecek.

**2. Veri modelleri (`models/`)**

Dört veri modelinin oluşturulması:

- `Pet`
- `WeightLog`
- `CareEvent`
- `DailyLog`

Her modelde:

- Gerekli alanlar ve veri tipleri tanımlanacak.
- `toMap()` ile SQLite'a uygun veri dönüşümü yapılacak.
- `fromMap()` ile veritabanından nesne oluşturulacak.
- `copyWith()` ile mevcut nesnenin belirli alanları güncellenebilecek.

Pet modelinde doğum tarihinden güncel yaşın yıl ve ay cinsinden hesaplanmasını sağlayan yardımcı getter bulunacak.

**3. SQLite veritabanı (`database_helper.dart`)**

- `petcare.db` isimli yerel veritabanı oluşturulacak.
- Singleton yapısı kullanılacak.
- Veritabanı bağlantısı tek noktadan yönetilecek.
- `onConfigure` içerisinde foreign key desteği etkinleştirilecek.
- Dört tablo oluşturulacak.
- İlişkili tablolarda `ON DELETE CASCADE` kullanılacak.

Tablolar:

| Tablo | Görevi |
|---|---|
| `pets` | Evcil hayvan profilleri |
| `weight_logs` | Tarihli kilo kayıtları |
| `care_events` | Aşı, veteriner, ilaç ve banyo kayıtları |
| `daily_logs` | Günlük mama ve su tüketimi |

`database_helper.dart` yalnızca veritabanı bağlantısı, oluşturulması ve tablo şemalarından sorumlu olacak. Diğer sorgular DAO dosyalarında tutulacak.

**4. PetDao (`database/pet_dao.dart`)**

Hayvan profiliyle ilgili veritabanı işlemleri:

- `insertPet`
- `getAllPets`
- `getPetById`
- `updatePet`
- `deletePet`

Yeni hayvan eklenirken girilen başlangıç kilosu da `weight_logs` tablosuna ilk kayıt olarak eklenecek. Bu işlem mümkünse tek bir transaction içerisinde gerçekleştirilecek.

Güncel kilo, `pets` tablosunda ayrı bir alan olarak tutulmayacak; en son kilo kaydından elde edilecek.

**5. Fotoğraf servisi (`image_service.dart`)**

- Galeriden fotoğraf seçme.
- Kameradan fotoğraf çekme.
- Seçilen fotoğrafı `path_provider` kullanarak uygulamanın kalıcı dosya dizinine kopyalama.
- Fotoğraf yolunu veritabanında saklanmak üzere döndürme.

**6. PetProvider (`providers/pet_provider.dart`)**

- Kayıtlı hayvanların listesini yönetme.
- Seçili evcil hayvanı yönetme.
- Hayvan ekleme, silme ve düzenleme işlemlerini ilgili DAO üzerinden gerçekleştirme.
- İşlem sonrasında ilgili ekranların güncellenmesini sağlama.

**7. Hayvan profili ekranları (`screens/profile/`)**

- Kayıtlı hayvanların listelenmesi.
- Hayvanlar arasında geçiş yapılması.
- Hayvan detaylarının görüntülenmesi.
- Yeni hayvan ekleme ve mevcut profili düzenleme.
- Hayvan silme işlemi.
- Ad, tür, ırk, doğum tarihi, kilo ve fotoğraf bilgilerinin alınması.

Mama ve su hedefleri için kilo üzerinden başlangıç önerisi sunulacak. Bu değerler kullanıcı tarafından değiştirilebilecek; kesin beslenme önerisi olarak sunulmayacak.

---

## KİŞİ 2 – Ana Ekran, Günlük Takip, Kilo Grafiği ve Ayarlar

**Branch:** `feat/home-stats`

### Sorumlu olduğu dosyalar

```text
lib/
├── main.dart
├── core/
│   └── theme/
│       └── app_theme.dart
├── database/
│   └── tracking_dao.dart
├── providers/
│   └── tracking_provider.dart
├── services/
│   └── seed_service.dart
└── screens/
    ├── home/
    │   └── home_screen.dart
    ├── stats/
    │   └── stats_screen.dart
    └── settings/
        └── settings_screen.dart
```

### Yapılacak teknik işler

**1. Tema ve uygulama navigasyonu**

`app_theme.dart`:

- Material 3 uyumlu uygulama teması.
- Renk paleti.
- Yazı stilleri.
- Buton ve kart tasarımları.

`main.dart`:

- Uygulamanın başlangıç yapısının oluşturulması.
- `MultiProvider` ile gerekli Provider sınıflarının sisteme eklenmesi.
- Alt gezinme çubuğunun hazırlanması.
- Ana Sayfa, Takvim, İstatistik ve Profil ekranlarının birleştirilmesi.
- Ayarlar ekranına erişim sağlanması.

Ana navigasyonun tüm ekranlar hazır olduğunda entegre edilmesi ve diğer kişilerin ekranlarıyla uyumlu çalışmasının sağlanması.

**2. TrackingDao (`database/tracking_dao.dart`)**

Günlük tüketim ve kilo geçmişi işlemleri:

Günlük kayıtlar:

- `getTodayLog(petId, date)`
- `incrementConsumption(petId, date, waterDelta, foodDelta)`
- `getDailyLogsByPet(petId)`

Bir güne ait kayıt yoksa sıfır değerleriyle kayıt oluşturulması sağlanacak. Aynı hayvan ve tarih için birden fazla günlük kayıt oluşması engellenecek.

Kilo kayıtları:

- `insertWeightLog`
- `getWeightLogsByPet`
- `deleteWeightLog`

Kilo kayıtları tarihe göre sıralanacak.

**3. Ana ekran (`screens/home/`)**

- Aktif evcil hayvanı seçmek için seçici bileşen.
- Günlük su tüketimini gösteren dairesel ilerleme göstergesi.
- Günlük mama tüketimini gösteren dairesel ilerleme göstergesi.
- Günlük hedeflerin ve mevcut tüketimin gösterilmesi.
- `+50 ml Su` butonu.
- `+25 g Mama` butonu.
- Tüketim miktarını geri alma veya elle düzenleme imkânı.
- Yaklaşan Bakımlar bölümü.

Yaklaşan Bakımlar bölümünde Kişi 3'ün `CareProvider` sınıfından alınan tamamlanmamış etkinlikler arasından en yakın 2-3 kayıt gösterilecek.

**4. TrackingProvider (`providers/tracking_provider.dart`)**

- Günlük mama ve su tüketimlerini yönetme.
- Günlük hedeflere göre tüketim oranlarını hesaplama.
- Kilo geçmişini yönetme.
- Yeni kilo kaydı ekleme ve silme.
- Veriler değiştiğinde ilgili ekranların güncellenmesini sağlama.

**5. Kilo gelişim grafiği (`screens/stats/`)**

`fl_chart` kullanılarak etkileşimli çizgi grafik hazırlanacak.

- Tarihe göre kilo değişiminin gösterilmesi.
- Grafik noktalarına dokunulduğunda tarih ve kilo bilgisinin gösterilmesi.
- Başlangıç kilosu ve güncel kilonun gösterilmesi.
- Toplam kilo değişiminin hesaplanması.
- Yeni kilo ekleme penceresi.
- Geçmiş kilo kayıtlarının görüntülenmesi.

**6. Demo veri servisi (`seed_service.dart`)**

Sunumda kullanılmak üzere örnek veriler hazırlanacak:

- İki örnek evcil hayvan profili.
- Son 7 güne ait mama ve su tüketimleri.
- Son 6 aya ait kilo kayıtları.
- Örnek aşı, veteriner ve bakım etkinlikleri.

Demo verileri tek işlemle yerel SQLite veritabanına aktarılacak. Tekrar yükleme durumunda mükerrer kayıt oluşması engellenecek.

**7. Ayarlar ekranı (`screens/settings/`)**

- Örnek Demo Verisi Yükle.
- Tüm Verileri Sıfırla.
- 10 Saniye Sonraya Test Bildirimi Gönder.

Test bildirimi butonu Kişi 3'ün `NotificationService` sınıfını kullanacak.

---

## KİŞİ 3 – Akıllı Bakım Takvimi, Aşı Şablonu ve Bildirimler

**Branch:** `feat/calendar-notif`

### Sorumlu olduğu dosyalar

```text
assets/
└── data/
    └── vaccines_template.json

lib/
├── services/
│   └── notification_service.dart
├── database/
│   └── care_dao.dart
├── providers/
│   └── care_provider.dart
└── screens/
    └── calendar/
        ├── calendar_screen.dart
        ├── event_form_screen.dart
        └── care_history_screen.dart

android/
└── app/
    └── src/
        └── main/
            └── AndroidManifest.xml
```

### Yapılacak teknik işler

**1. Aşı şablonu (`vaccines_template.json`)**

Kedi ve köpek türleri için ayrı aşı ve parazit bakım şablonları hazırlanacak.

Her kayıt şu alanları içerecek:

- `title`: Aşı veya bakım adı.
- `type`: Etkinlik kategorisi.
- `offset_days`: Doğum tarihine göre hesaplanacak gün farkı.
- `notes`: Açıklama.

JSON dosyası `assets/data/vaccines_template.json` konumunda tutulacak.

Şablon, otomatik bakım takvimi oluşturmak için kullanılacak. Oluşturulan tarihler veteriner hekim tarafından kontrol edilip değiştirilebilir olacak. Standart bir veteriner reçetesi veya her hayvan için geçerli kesin aşı takvimi olarak sunulmayacak.

**2. Bildirim servisi (`notification_service.dart`)**

`flutter_local_notifications` ve `timezone` paketleri kullanılacak.

Yapılacak işlemler:

- Bildirim servisinin başlatılması.
- Cihazın yerel saat diliminin ayarlanması.
- Gerekli bildirim izinlerinin istenmesi.
- Zamanlanmış yerel bildirim oluşturulması.
- Bildirim iptal edilmesi.
- 10 saniye sonrasına test bildirimi gönderilmesi.

Temel metotlar:

- `initialize()`
- `scheduleNotification(CareEvent event)`
- `cancelNotification(int notificationId)`
- `scheduleTestNotification()`

Android bildirim izinleri `AndroidManifest.xml` dosyasında yapılandırılacak. Özellikle Android 13 ve sonrası için çalışma zamanı bildirim izni kontrol edilecek.

Cihaz yeniden başlatıldığında bildirimleri geri yükleme ve tam zamanlı alarm izinleri gibi ek senaryolar ilk sürüm için zorunlu tutulmayacak. Öncelik temel bildirim işlevinin gerçek Android cihazda çalışması olacak.

**3. CareDao (`database/care_dao.dart`)**

Bakım etkinliklerinin SQLite işlemleri:

- `insertEvent`
- `getEventsByPet`
- `getEventsByDate`
- `getUpcomingEvents`
- `markAsCompleted`
- `deleteEvent`

Tamamlanmış ve tamamlanmamış etkinliklerin ayrı filtrelenebilmesi sağlanacak.

**4. CareProvider (`providers/care_provider.dart`)**

- Bakım etkinliklerini yönetme.
- Yeni etkinlik ekleme.
- Etkinlikleri listeleme.
- Etkinlikleri tamamlandı olarak işaretleme.
- Etkinlik silme.
- İlgili bildirimleri oluşturma ve iptal etme.
- Otomatik aşı takvimi oluşturma.

`generateVaccineSchedule(Pet pet)` metodu:

- JSON şablonunu okuyacak.
- Evcil hayvanın türüne göre uygun kayıtları seçecek.
- Doğum tarihine göre önerilen tarihleri hesaplayacak.
- İlgili `CareEvent` kayıtlarını oluşturacak.
- Gelecek tarihli etkinlikler için bildirim zamanlayacak.

**5. Takvim ekranı (`screens/calendar/`)**

`table_calendar` kullanılarak bakım takvimi hazırlanacak.

- Aylık takvim görüntüsü.
- Etkinlik bulunan günlerde işaretleyici gösterimi.
- Seçilen günün etkinliklerini listeleme.
- Etkinlik detaylarını görüntüleme.
- Etkinliği tamamlandı olarak işaretleme.
- Yeni bakım etkinliği ekleme.
- Otomatik Aşı Takvimi Oluştur butonu.

**6. Etkinlik ekleme formu**

Kullanıcıdan şu bilgiler alınacak:

- Etkinlik türü: Aşı, Veteriner, İlaç, Banyo.
- Etkinlik başlığı.
- Açıklama ve notlar.
- Tarih seçimi.
- Saat seçimi.

Etkinlik kaydedildiğinde veritabanına aktarılacak ve uygun bildirim oluşturulacak.

**7. Geçmiş bakım kayıtları (`care_history_screen.dart`)**

Tamamlanmış bakım etkinlikleri listelenecek.

Kategori filtreleri:

- Tümü
- Aşı
- Veteriner
- İlaç
- Banyo

Geçmiş kayıtların tarih ve açıklama bilgileri görüntülenecek.

---

# 3. Ortak Dosya ve Entegrasyon Kuralları

Merge conflict ve entegrasyon sorunlarını azaltmak için her dosyanın tek bir sorumlusu olacak.

| Dosya | Sorumlu kişi |
|---|---|
| `pubspec.yaml` | Kişi 1 |
| `main.dart` | Kişi 2 |
| `app_theme.dart` | Kişi 2 |
| `database_helper.dart` | Kişi 1 |
| `pet_dao.dart` | Kişi 1 |
| `tracking_dao.dart` | Kişi 2 |
| `care_dao.dart` | Kişi 3 |
| `pet_provider.dart` | Kişi 1 |
| `tracking_provider.dart` | Kişi 2 |
| `care_provider.dart` | Kişi 3 |
| `image_service.dart` | Kişi 1 |
| `notification_service.dart` | Kişi 3 |
| `seed_service.dart` | Kişi 2 |
| `AndroidManifest.xml` | Kişi 3 |
| Profil ekranları | Kişi 1 |
| Ana ekran, istatistik ve ayarlar | Kişi 2 |
| Takvim ve geçmiş bakım ekranları | Kişi 3 |

### Ortak çalışma kuralları

1. `database_helper.dart` üzerinde yalnızca Kişi 1 çalışacak. Diğer kişiler kendi DAO dosyalarını kullanacak.
2. Herkes kendi Provider sınıfını yönetecek. Başka bir kişinin Provider dosyasına doğrudan müdahale edilmeyecek.
3. Modüller arasında kullanılacak metotların isimleri ve parametreleri ortak altyapı hazırlanırken kararlaştırılacak.
4. Bir kişinin modülündeki değişiklik diğer modüllerin çalışmasını bozmayacak şekilde yapılacak.
5. Herkes kendi geliştirdiği özelliklerin temel testlerini yapmakla sorumlu olacak.
6. Entegrasyon sırasında tespit edilen hatalar ilgili dosyanın sorumlusuyla birlikte düzeltilecek.

---

# 4. Geliştirme ve Test Sırası

| Aşama | Yapılacak işlem | Sorumlu |
|---|---|---|
| 1 | Git branch yapısının oluşturulması | Kişi 1 |
| 2 | Paketlerin, modellerin ve SQLite şemasının hazırlanması | Kişi 1 |
| 3 | Ortak altyapının `dev` branch'ine birleştirilmesi | Kişi 1 |
| 4 | Diğer kişilerin kendi branch'lerini oluşturması | Kişi 2 ve 3 |
| 5 | DAO ve Provider sınıflarının hazırlanması | Herkes |
| 6 | Ekranların geliştirilmesi | Herkes |
| 7 | Modüllerin `dev` branch'inde birleştirilmesi | Herkes |
| 8 | Uygulamanın bütünleşik olarak test edilmesi | Üç kişi |
| 9 | Hata düzeltmeleri ve son düzenlemeler | İlgili sorumlular |
| 10 | Sunuma hazır sürümün `main` branch'ine alınması | Üç kişi |

## 5. Tamamlanma Kriterleri

Her kişi kendi görevini yalnızca ekranı oluşturduğunda tamamlamış sayılmayacak.

- Veriler SQLite üzerinden doğru şekilde kaydedilmeli ve okunabilmeli.
- Uygulama kapatılıp yeniden açıldığında kalıcı veriler korunmalı.
- Bir hayvan silindiğinde ilişkili kayıtlar da silinmeli.
- Modüller birbirleriyle doğru veri alışverişi yapmalı.
- Hatalı veya eksik veri girişlerinde uygulama çökmemeli.
- Her modül diğer modüllerle birleştirildiğinde çalışmaya devam etmeli.
- Uygulamanın temel özellikleri gerçek Android cihazda test edilmeli.

**Projenin temel hedefi:** Çevrimdışı çalışabilen, hayvan profillerini, günlük tüketimleri, kilo gelişimini ve bakım takvimini tek bir uygulamada birleştiren, verileri cihazda saklayan çalışır bir Flutter uygulaması geliştirmektir.

## ✨ Temel Özellikler

* **Çoklu Evcil Hayvan Profili:** Ad, tür, ırk, doğum tarihi (otomatik yaş hesabı), kilo ve cihaz galerisinden/kamerasından seçilen fotoğraf ile profil yönetimi.
* **Günlük Mama & Su Takibi:** Evcil hayvanın kilosuna göre önerilen günlük hedef hesabı, dairesel ilerleme göstergeleri ve tek dokunuşla `+50 ml Su` / `+25 g Mama` ekleme sayaçları.
* **Kilo Gelişim Grafiği:** Zamana bağlı kilo değişimlerinin etkileşimli çizgi grafik (`fl_chart`) üzerinde görselleştirilmesi.
* **Akıllı Bakım Takvimi & Otomatik Aşı Şablonu:** `table_calendar` entegrasyonu ile aşı, veteriner, ilaç ve banyo planlama; kedi ve köpekler için tek tuşla standart aşı takvimi oluşturma.
* **Zamanlanmış Yerel Bildirimler:** Sunucu gerektirmeden belirlenen gün ve saatte cihaz bildirimi tetikleme (`flutter_local_notifications`).
* **Geçmiş Bakım Kayıtları:** Tamamlanan sağlık ve bakım işlemlerinin kategori bazlı filtrelenerek arşivlenmesi.

---

## 🛠️ Kullanılan Teknolojiler ve Paketler

| Katman | Teknoloji / Paket | Kullanım Amacı |
| :--- | :--- | :--- |
| **Framework & Dil** | Flutter (Dart) | Çapraz platform mobil uygulama geliştirme |
| **Yerel Veritabanı** | `sqflite`, `path` | İlişkisel (1-N) SQLite veritabanı yönetimi |
| **Durum Yönetimi** | `provider` | `ChangeNotifier` ile katmanlı state yönetimi |
| **Bildirim Sistemi** | `flutter_local_notifications`, `timezone` | Zamanlanmış çevrimdışı yerel bildirimler |
| **Takvim & Grafik** | `table_calendar`, `fl_chart` | Etkileşimli bakım takvimi ve kilo değişim grafiği |
| **Medya & Dosya** | `image_picker`, `path_provider` | Fotoğraf seçimi ve yerel dizin depolama |
| **Tarih & Formatlama** | `intl` | Tarih/saat biçimlendirme ve yerelleştirme |

---

## 🗄️ Veritabanı Mimarisi (`petcare.db`)

Uygulama verileri cihaz üzerinde ilişkisel **SQLite** tablolarında tutulmaktadır:

1. **`pets`**: Evcil hayvan temel profil bilgileri (`id`, `name`, `species`, `breed`, `birth_date`, `target_water_ml`, `target_food_gr`, `photo_path`)
2. **`weight_logs`**: Tarih bazlı kilo kayıtları (`id`, `pet_id` [FK], `weight`, `recorded_at`)
3. **`care_events`**: Aşı, veteriner, ilaç ve banyo etkinlikleri (`id`, `pet_id` [FK], `type`, `title`, `notes`, `scheduled_at`, `is_completed`, `notification_id`)
4. **`daily_logs`**: Günlük mama ve su tüketim miktarları (`id`, `pet_id` [FK], `date`, `food_amount`, `water_amount`)

---

## 📂 Proje Klasör Yapısı

```text
lib/
├── main.dart
├── core/
│   └── theme/
│       └── app_theme.dart
├── models/
├── services/
├── providers/
│   ├── pet_provider.dart
│   ├── tracking_provider.dart
│   └── care_provider.dart
├── database/
│   ├── pet_dao.dart
│   ├── tracking_dao.dart
│   └── care_dao.dart
├── screens/
│   ├── home/
│   ├── profile/
│   ├── stats/
│   ├── calendar/
│   └── settings/
└── widgets/
```
## 🚀 Kurulum ve Çalıştırma
Projeyi yerel ortamınızda çalıştırmak için:
### 1. Depoyu klonlayın
git clone [https://github.com/KULLANICI_ADIN/petcare-mobile.git](https://github.com/KULLANICI_ADIN/petcare-mobile.git)
cd petcare-mobile

### 2. Bağımlılıkları yükleyin
flutter pub get

### 3. Bağlı cihazda veya emülatörde çalıştırın
flutter run
