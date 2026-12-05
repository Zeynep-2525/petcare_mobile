# 🐾 PetCare – Evcil Hayvan Bakım ve Takip Uygulaması

**PetCare**, evcil hayvan sahiplerinin dostlarına ait profil bilgilerini, günlük mama ve su tüketimlerini, kilo gelişimlerini ve aşı/veteriner/ilaç/banyo takvimlerini tek bir yerden, internet bağlantısına ihtiyaç duymadan (**Offline-First**) takip etmelerini sağlayan Flutter tabanlı mobil uygulamadır.

> **Ders Bilgisi:** İstanbul Medeniyet Üniversitesi – Bilgisayar Mühendisliği Bölümü  
> **Ders:** Mobil Programlama Dersi Final Projesi  
> **Ders Sorumlusu:** Dr. Öğr. Üyesi Muhammet Sinan BAŞARSLAN  
> **Dönem:** 2026–2027 Güz Dönemi

---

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
assets/
└── data/
    └── vaccines_template.json      # Türlere göre otomatik aşı şablonları
lib/
├── main.dart
├── core/
│   └── theme/
│       └── app_theme.dart          # Material 3 renk paleti ve tema yapılandırması
├── models/                         # Veri modelleri
│   ├── pet.dart
│   ├── weight_log.dart
│   ├── care_event.dart
│   └── daily_log.dart
├── services/                       # Veritabanı, bildirim, medya ve demo servisleri
│   ├── database_helper.dart
│   ├── notification_service.dart
│   ├── image_service.dart
│   └── seed_service.dart
├── providers/                      # State management sınıfları
│   ├── pet_provider.dart
│   └── care_provider.dart
├── screens/                        # Uygulama ekranları
│   ├── home/
│   ├── profile/
│   ├── stats/
│   ├── calendar/
│   └── settings/
└── widgets/                        # Ortak arayüz bileşenleri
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
