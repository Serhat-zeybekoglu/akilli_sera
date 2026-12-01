# ESP32 ↔ Uygulama sözleşmesi (v1)

Uygulama, ESP32-S3'e aynı Wi‑Fi ağı üzerinden **HTTP + JSON** ile bağlanır (varsayılan port 80).
Şimdilik yalnızca okuma uçları var; röle/kontrol uçları sonraki sürümde eklenecek.
Sensör isimlerini (ör. "Domates tablası") uygulama kendi hafızasında tutar; ESP'nin isimden haberi olmasına gerek yok.

## GET /api/state
Anlık değerler. Uygulama bunu 3–30 sn'de bir çağırır.

```json
{
  "uptime": 86400,
  "sensors": [
    { "id": "sht35_0", "temp": 24.61, "hum": 61.2, "ok": true }
  ]
}
```
- `id`: sensörün **sabit** kimliği (yeniden başlatmada değişmemeli).
- `ok`: SHT35 okuması başarısızsa (CRC/I²C hatası) `false` yapın; `temp`/`hum` `null` olabilir.
- İleride bir ESP'ye ikinci sensör eklerseniz `sensors` dizisine bir eleman daha eklemeniz yeterli.

## GET /api/history?sensor=sht35_0&hours=24   (isteğe bağlı)
Geçmiş kayıtlar, **eskiden yeniye** sıralı. `hours` değerleri: 6, 24, 168.

```json
{
  "sensor": "sht35_0",
  "interval": 60,
  "points": [[1733040000, 24.61, 61.2], [1733040060, 24.63, 61.0]]
}
```
- Her nokta: `[unix_saniye_UTC, sıcaklık, nem]`. Zaman için ESP'de NTP gerekir.
- En fazla ~500 nokta döndürmeniz yeterli (uzun aralıklarda seyreltin).
- Bu uç yoksa `404` dönün; uygulama otomatik olarak, açıkken topladığı verileri grafikte gösterir.
- N16R8'in 16 MB flash'ı (LittleFS) ile haftalık kayıt rahatça tutulabilir.
