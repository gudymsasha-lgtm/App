# Дозволи й глибоке посилання (після `flutter create .`)

## Android — `android/app/src/main/AndroidManifest.xml`

Перед тегом `<application ...>` додайте:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
```

Усередині тега `<activity android:name=".MainActivity" ...>` (поруч з наявним `<intent-filter>`) додайте:

```xml
<intent-filter>
  <action android:name="android.intent.action.VIEW"/>
  <category android:name="android.intent.category.DEFAULT"/>
  <category android:name="android.intent.category.BROWSABLE"/>
  <data android:scheme="io.gin.guest" android:host="login-callback"/>
</intent-filter>
```

Якщо збірка Android скаржиться на `minSdkVersion`, у `android/app/build.gradle(.kts)`
поставте `minSdk = 23`.

## iOS — `ios/Runner/Info.plist`

Усередині головного `<dict>` додайте:

```xml
<key>NSCameraUsageDescription</key>
<string>Камера потрібна, щоб сканувати QR-код кімнати.</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>Геолокація потрібна, щоб підтвердити, що ви в барі.</string>
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>io.gin.guest</string>
    </array>
  </dict>
</array>
```

iOS збирається лише на Mac із Xcode. Вхід через Apple потребує платного акаунта
Apple Developer; для домашнього тесту починайте з Android або вебу.

## Веб

Нічого додавати не треба. QR-сканер і геолокація працюватимуть лише на HTTPS або `localhost`.
