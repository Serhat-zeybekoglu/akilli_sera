# Akıllı Sera (Flutter)

ESP32-S3 + SHT35 için iOS/Android izleme uygulaması. Özellikler: çoklu cihaz (2+ ESP),
sensörlere isim verme, anlık sıcaklık/nem, geçmiş grafiği, uygun aralık eşikleri, demo modu.

## Kurulum
1. Flutter SDK kurun (flutter.dev). iOS derlemesi için macOS + Xcode gerekir; Android için Android Studio yeterli.
2. Bu klasörde:
   ```
   flutter create --org com.seram --platforms=ios,android .
   flutter pub get
   ```
   (`flutter create .` mevcut `lib/` ve `pubspec.yaml` dosyalarını ezmez, sadece ios/ ve android/ klasörlerini üretir.)
3. **iOS** – `ios/Runner/Info.plist` içindeki `<dict>` bloğuna ekleyin:
   ```xml
   <key>NSLocalNetworkUsageDescription</key>
   <string>Sera cihazlarınıza yerel ağda bağlanmak için gerekli.</string>
   <key>NSAppTransportSecurity</key>
   <dict><key>NSAllowsLocalNetworking</key><true/></dict>
   ```
4. **Android** – `android/app/src/main/AndroidManifest.xml` içinde `<manifest>` altına
   `<uses-permission android:name="android.permission.INTERNET"/>` ekleyin ve `<application ...>` etiketine
   `android:usesCleartextTraffic="true"` yazın.
5. `flutter run` — cihaz yoksa Ana Sayfa'daki **Demo verisiyle dene** ile arayüzü görebilirsiniz.

## Notlar
- Cihaz adresi olarak IP kullanın (modemden ESP'ye sabit IP/DHCP rezervasyonu verin). `.local` adları iOS'ta çalışır, Android'de güvenilir değildir.
- ESP tarafının konuşacağı arayüz `API.md` dosyasında.
- Dosya yapısı: `lib/api` (cihaz iletişimi), `lib/app_state.dart` (durum + kayıt), `lib/screens`, `lib/widgets`.
