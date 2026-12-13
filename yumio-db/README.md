# Yumio veritabanı (Squad 5)

| Dosya | İçerik |
|---|---|
| `01_schema_ddl.sql` | 15 tablo, view, trigger, stored procedure ve ödeme süresi event'i |
| `02_data_seed.sql` | Yaklaşık 90 günlük örnek veri (tamamı kurgusal) |
| `03_business_queries.sql` | 12 iş sorgusu ve `FOR UPDATE` transaction örneği |
| `04_concurrency_demo.sql` | İki ayrı bağlantıyla adım adım eşzamanlılık demosu |
| `run_tests.py` | 55 otomatik test (geçici MySQL'de çalışır) |

## Kurulum

MySQL Workbench'te dosyaları 01, 02, 03 sırasıyla açıp çalıştırın. Komut satırından:

```bash
cat 01_schema_ddl.sql 02_data_seed.sql | mysql --default-character-set=utf8mb4 -u root -p
mysql --default-character-set=utf8mb4 --table -u root -p < 03_business_queries.sql
python3 run_tests.py
```

`01_schema_ddl.sql` varsa mevcut `yumio` veritabanını **silip yeniden kurar**. Root şifresi yoksa `-p` kısmını silin.
