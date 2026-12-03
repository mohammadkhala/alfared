# تطبيق أبناء الفريد — Flutter App

تطبيق الموبايل للمتجر الإلكتروني (iOS + Android).
متصل بـ API الخادم: `https://alfared.ps`

## المعلومات الأساسية

| المعلومة | القيمة |
|----------|--------|
| اسم التطبيق | شركة أبناء الفريد |
| Bundle ID (iOS) | `com.alfared.alfaredApp` |
| Package Name (Android) | `pss.alfared.shop` |
| Firebase Project | `alfared-app` |
| API Base URL | `https://alfared.ps/api/v1` |
| Development Team (iOS) | `PFK6UK85DW` |
| Keystore (Android) | `android/alfared-release.jks` (غير موجود في الريبو — من مستودع المفاتيح الخاص) |
| Key Alias | `alfared` |

## المتطلبات

- Flutter SDK >= 3.44 (البناء الحالي بـ 3.44.2)
- Dart >= 3.12
- Android Studio أو VS Code مع Flutter plugin
- Xcode >= 15 (لـ iOS) — أقل نسخة iOS يدعمها التطبيق: 15.0
- حساب Firebase للإشعارات
- macOS لبناء iOS

## التثبيت السريع

```bash
cd mobile-app

# 1) ثبت الـ dependencies
flutter pub get

# 2) شغّل على Android emulator
flutter run -d emulator-5554

# 3) شغّل على iOS simulator
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer flutter run -d <simulator-id>
```

> ملاحظة: إذا واجهت مشكلة مع Xcode، تأكد من تنفيذ:
> `sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer`

## بنية المشروع

```
lib/
├── config/           # api_config.dart — base URL + timeouts
├── models/           # User, Product, Category, Order
├── services/         # api_service (Dio + retry), fcm_service (Firebase)
├── providers/        # AuthProvider, CartProvider, LocaleProvider, ThemeProvider
├── theme/            # AppTheme + AppColors
├── utils/            # ImageHelper (تنظيف روابط الصور)
├── widgets/          # ProductCard, ProductCardSkeleton, GuestWall
├── l10n/             # AppStrings (عربي + إنجليزي + عبري)
└── screens/
    ├── splash_screen.dart
    ├── onboarding/   # شاشة الترحيب (مرة واحدة)
    ├── auth/         # Login + Register + OTP
    ├── home/         # Home + MainNavigation + Bottom nav
    ├── products/     # Products list + Detail + Categories
    ├── cart/         # Cart
    ├── checkout/     # Checkout + Success + Lahza WebView
    ├── orders/       # My orders + Detail/tracking
    ├── account/      # Account + Wishlist + Rewards + Addresses
    └── notifications_screen.dart
```

## إعداد Firebase

### Android
- الملف: `android/app/google-services.json`
- Package: `pss.alfared.shop`
- Firebase Project: `alfared-app`

### iOS
- الملف: `ios/Runner/GoogleService-Info.plist`
- Bundle: `com.alfared.alfaredApp`
- AppDelegate مُعد مع `FirebaseApp.configure()`
- Background Modes: `fetch` + `remote-notification`
- Entitlements: `aps-environment = production` (مطلوب لنسخة App Store)

### إرسال إشعار تجريبي على iOS Simulator
```bash
xcrun simctl push <device-id> com.alfared.alfaredApp - <<EOF
{
  "aps": {
    "alert": {"title": "طلب جديد", "body": "تم استلام طلبك بنجاح!"},
    "sound": "default"
  }
}
EOF
```

> ملاحظة: Push Notifications الحقيقية عبر FCM لا تعمل على المحاكي. تحتاج جهاز حقيقي.

## بناء النسخة النهائية

### Android — APK
```bash
flutter build apk --release
# الناتج: build/app/outputs/flutter-apk/app-release.apk
```

### Android — AAB (لـ Google Play)
```bash
flutter build appbundle --release
# الناتج: build/app/outputs/bundle/release/app-release.aab
```

### iOS
```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer flutter build ios --release
# أو افتح Xcode:
open ios/Runner.xcworkspace
# ثم Archive من Xcode
```

## التوقيع (Signing)

### Android
- Keystore: `android/app/upload-keystore.jks`
- الإعدادات في: `android/key.properties`
- SHA-256 Fingerprint: `6A:1B:51:BD:4B:7A:F6:8E:FD:F8:2A:7A:C4:00:32:5A:37:98:06:87:DA:6C:D9:6B:C3:54:AF:E8:81:62:12:37`

### iOS
- Automatic Signing مع Development Team: `PFK6UK85DW`
- Apple Developer: Mustafa Albustanji (BGQR7CF8MH)

## سجل الإصدارات

### 3 ديسمبر 2026: iOS 1.4.0 (16) و Android 1.1.5 (16)

| المتجر | النسخة | الحالة |
|--------|--------|--------|
| App Store | 1.4.0 (بناء 16) | أُرسلت للمراجعة، والإصدار تلقائي بعد الموافقة |
| Google Play | 1.1.5 (بناء 16) على Production، لكل المستخدمين | أُرسلت للمراجعة؛ **Managed publishing مفعّل**: بعد الموافقة لازم تضغط Publish من Publishing overview |

**شو انعمل:**
- بناء بـ Flutter 3.44.2 من مجلد خاص (`~/development/flutter-3.44.2`)؛ Flutter العام (Homebrew 3.38) قديم على المشروع.
- iOS: ملف Firebase جديد مسجّل على `com.alfared.alfaredApp` (الملف القديم كان على `ps.alfared.shop`، وعشان هيك الإشعارات ما كانت توصل)، والإشعارات على production، وأقل نسخة iOS صارت 15.0، وSwift Package Manager موقوف.
- كود الإشعارات: التطبيق صار يستنى رمز APNs قبل ما يطلب رمز FCM (من المبرمج).
- Android: التوقيع بـ `alfared-release.jks` (alias `alfared`)، والبصمة مطابقة لـ Play.
- رقم نسخة iOS على المتجر كان 1.3، فبنينا الآيفون بـ `--build-name=1.4.0 --build-number=16`.
- جاوبنا أسئلة أبل الجديدة للتصنيف العمري (كلها لا، وضل التصنيف 4+).
- التطبيق اشتغل على المحاكي: الرئيسية بتحمّل من الـ API، والتطبيق بيطلب إذن الإشعارات.

**الباقي:**
1. بعد موافقة جوجل: Publishing overview ثم Publish.
2. فحص الإشعارات على جهاز حقيقي (آيفون وأندرويد): اعمل طلب وغيّر حالته من لوحة التحكم.
3. النسخ الجاية: رقم النسخة موحّد الآن في `pubspec.yaml` على `1.4.1+17`، فيخدم المتجرين معاً — لا حاجة لرايات `--build-name` بعد اليوم. (كان iOS على 1.4.0 وأندرويد على 1.1.5، فرُفع أندرويد ليلحق؛ قفز الرقم لا يضرّ Play.)

**أوامر البناء المستخدمة:**
```bash
export PATH="$HOME/development/flutter-3.44.2/bin:$PATH"
flutter build ipa --release --build-name=1.4.0 --build-number=16 --export-method app-store   # الرايات لم تعد لازمة: الرقم موحّد في pubspec
flutter build appbundle --release
```

## الإصلاحات المطبّقة

### 1. إصلاح روابط الصور (ImageHelper)
الخادم يضيف `/storage/` لجميع روابط الصور حتى لو كانت روابط خارجية كاملة (مثل Unsplash).
الحل: `lib/utils/image_helper.dart` — يتحقق إذا الرابط يحتوي `/storage/http` ويزيل الجزء الزائد.

### 2. تحسين الاتصال بالـ API
- Timeout: رُفع من 30 ثانية إلى 60 ثانية (connect + receive)
- Retry: محاولتان إضافيتان تلقائياً لطلبات GET عند فشل الاتصال
- الملف: `lib/services/api_service.dart`

### 3. إعداد iOS Build
- إضافة `DEVELOPMENT_TEAM` لجميع Build Configurations (Debug + Release + Profile)
- إضافة `CODE_SIGN_STYLE = Automatic`
- إضافة Firebase + Push Notification capabilities

## نصوص المتجر (App Store / Google Play)

### ما الجديد — iOS 1.4.0 (16) / Android 1.1.5 (16)
```
شكل جديد للتطبيق، فيديو للمنتجات، ترجمة كاملة، إمكانية إلغاء الطلب، وتحسين الإشعارات.
```

### ما الجديد — What's New (1.1.3+14)
```
تتبع طلبك بسهولة، وادفع باختيار المدينة والحي، مع وضع داكن وتحسينات التسوق.
```

English:
```
Track orders easily, checkout with city and neighborhood, plus dark mode and shopping improvements.
```

### اسم التطبيق
```
شركة أبناء الفريد
```

### العنوان الفرعي (Subtitle)
```
متجر التجميل الأول في فلسطين
```

### النص الترويجي (Promotional Text)
```
عروض حصرية يوميا! خصومات تصل إلى 50% على أفضل الماركات العالمية. حمل التطبيق الآن واحصل على نقاط ولاء مع كل طلب. توصيل سريع لجميع مناطق فلسطين والداخل.
```

### الوصف (Description)
```
شركة أبناء الفريد التجارية - أضخم معرض للمنتجات في فلسطين!

أكثر من 5000 منتج من أفضل الماركات العالمية للعناية بالبشرة والشعر والجسم ومستحضرات التجميل، متوفرة الآن بين يديك عبر تطبيقنا.

مميزات التطبيق:
- تصفح أكثر من 5000 منتج من أشهر الماركات العالمية
- أسعار منافسة وعروض يومية حصرية
- بحث سريع وفلاتر متقدمة حسب القسم والسعر والتقييم
- سلة تسوق ذكية متزامنة على جميع أجهزتك
- نظام نقاط ولاء - اكسب نقاط مع كل طلب واستبدلها بخصومات
- كوبونات خصم حصرية لمستخدمي التطبيق
- تتبع طلبك لحظة بلحظة من الاستلام حتى التوصيل
- إشعارات فورية بحالة طلبك والعروض الجديدة
- قائمة المفضلة لحفظ منتجاتك المفضلة
- دفع عند الاستلام أو إلكترونيا عبر بوابة لحظة
- توصيل سريع لجميع مناطق فلسطين والداخل

من نحن:
شركة أبناء الفريد التجارية - الخليل، فلسطين. نوفر لكم أفضل المنتجات بأسعار الجملة للمحلات والمتاجر وصفحات التسويق الإلكتروني والأفراد.

خدمة عملاء متميزة عبر الواتساب على مدار الساعة.

حمل التطبيق الآن وابدأ التسوق!
```

### الكلمات المفتاحية (Keywords)
```
تجميل,عناية,بشرة,شعر,ماركات,فلسطين,الخليل,عروض,خصم,توصيل,متجر,كريم,عطور,مكياج,الفريد
```

### التصنيف
- Primary: Shopping
- Secondary: Lifestyle

### التصنيف العمري
- 4+ (بدون محتوى مقيد)

### التشفير (App Encryption Documentation)
- يستخدم فقط تشفير النظام: HTTPS/TLS + Keychain (`flutter_secure_storage`)
- في App Store Connect اختر: **None of the algorithms mentioned above**
- لا خوارزميات خاصة (proprietary) ولا تشفير إضافي منفّذ داخل التطبيق

### التوقيع
- **iOS:** Automatic Signing — Team `PFK6UK85DW` (Mustafa Albustanji) — Bundle ID `com.alfared.alfaredApp`
- **Android:** Package `pss.alfared.shop` — يُوقَّع بـ `android/alfared-release.jks` (alias `alfared`)، بصمته المطابقة لـ Play:
  `SHA1: 61:01:F7:48:0A:FB:EA:7F:A1:87:33:C8:D5:BD:AB:01:85:A5:08:77`
  (المفتاح القديم `upload-keystore.jks` ببصمة `68:01:2B:...` مرفوض من Play — لا تستخدمه)
- **رقم النسخة:** موحّد للمتجرين في `pubspec.yaml` (حالياً `1.4.1+17`). ابنِ بلا رايات:
  `flutter build ipa --release --export-method app-store` و `flutter build appbundle --release`.
  الشرطان اللذان فرضا التوحيد: نسخة iOS يجب أن تتجاوز 1.4.0، ورقم البناء يجب أن يتجاوز 16 على المتجرين.

## الميزات

- تسجيل دخول + تسجيل بحساب جديد (مع +970/+972)
- تصفح المنتجات والأقسام والـ Banners
- بحث + فلاتر ترتيب (سعر، تقييم، الأحدث، الأكثر مبيعاً)
- تفاصيل المنتج مع معرض صور + variants (لون/مقاس/وزن) + تقييمات
- سلة متزامنة مع الخادم
- Checkout مع كوبون + نقاط ولاء + مناطق توصيل
- دفع: نقداً عند الاستلام / بوابة لحظة الإلكترونية
- تتبع الطلبات بـ timeline تفاعلي
- طلب إرجاع للطلبات المُسلّمة
- المفضلة + نقاط الولاء + سجل المعاملات
- Push Notifications عند تغيير حالة الطلب
- 3 لغات: عربي + إنجليزي + عبري
- RTL كامل + خط Cairo
- Dark Mode
- شاشة Onboarding للمستخدمين الجدد

## الخطوط

ضع ملفات الخط في `assets/fonts/`:
- Cairo-Regular.ttf
- Cairo-Bold.ttf
- Cairo-Black.ttf

تنزيل: [Google Fonts — Cairo](https://fonts.google.com/specimen/Cairo)
