# Yumio (Squad 5, Database Systems I)

Tarif reel'lerinden tek dokunuşla market alışverişi.

| Klasör | Ne var? |
|---|---|
| `yumio-db` | MySQL şeması, trigger ve procedure'lar, örnek veri, sorgular |
| `yumio-api` | Laravel REST API + web admin paneli (`/admin`) |
| `yumio-app` | Flutter uygulaması: müşteri, içerik üreticisi, picker, kurye |

## Çalıştırma

Gerekenler: MySQL 8+, PHP 8.3+, Composer, Flutter.

```bash
./yumio.sh start                 # 1. terminal: veritabanı + API + admin paneli
cd yumio-app && flutter run      # 2. terminal: uygulama
```

- Admin paneli: http://127.0.0.1:8000/admin
- MySQL Workbench: host `127.0.0.1`, port `3307`, kullanıcı `root`, şifre boş
- `./yumio.sh reset` örnek verileri sıfırlar. Sunumdan önce çalıştırın.
- Script kendi MySQL'ini 3307 portunda açar, bilgisayardaki diğer veritabanlarına dokunmaz.
- Android'de önce `flutter doctor --android-licenses` gerekebilir.

### Yalnızca SQL dosyaları (MySQL Workbench)

`yumio-db` içindeki dosyaları sırayla açıp çalıştırın: `01_schema_ddl.sql`, `02_data_seed.sql`, `03_business_queries.sql`.
İlk dosya `yumio` veritabanını silip yeniden kurar. `04_concurrency_demo.sql` iki ayrı bağlantıyla adım adım çalıştırılır.

ER diyagramı final raporun 2. bölümündedir.

## Demo hesapları (şifre hepsinde `yumio123`)

| Rol | E-posta |
|---|---|
| Müşteri (Kadıköy) | burak@example.com |
| Müşteri (Beşiktaş, taze krema tükenmiş: yedek ürün demosu) | ayse@example.com |
| İçerik üreticisi | elif@example.com, mert@example.com |
| Picker / Kurye (Kadıköy) | picker2@example.com / courier2@example.com |
| Picker / Kurye (Beşiktaş) | picker1@example.com / courier1@example.com |
| Admin | admin@example.com |

## Testler

```bash
python3 yumio-db/run_tests.py            # iş kuralları ve eşzamanlılık
python3 yumio-api/tests/api_test.py      # HTTP üzerinden uçtan uca
cd yumio-app && flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/app_test.dart -d <simülatör>   # API açıkken, reset sonrası
```

## Demo sınırları

- Ödeme simülasyondur, kart istenmez ve para çekilmez. Gerçek ağ geçidi `POST /api/payments/webhook` adresine HMAC imzalı istek atar.
- Örnek tariflerin videosu yoktur, yerine dönen tabak gösterilir. Studio'dan yüklenen videolar oynatılır.
- Videolar S3 yerine `yumio-api/storage/app/private/videos` içinde durur.
- Haritadan konum seçimi yoktur, adresin koordinatı olarak ilçe merkezi kaydedilir.
