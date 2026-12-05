# VAI Music

کلاینت Flutter برای VAI با رابط Liquid Glass روی اندروید. برنامه بعد از ورود به همان سرور `https://vai.playabik.co` متصل می‌شود. در حالت پیش‌نمایش، چهار قطعهٔ کوتاه و تصاویر همراه برنامه برای بررسی رابط و پخش در دسترس‌اند.

## ساخت

به Flutter 3.50.1، Dart 3.14.0، JDK 21، Android SDK 35 و 36، Build Tools 36.0.0، NDK 28.2.13676358 و CMake 3.22.1 نیاز است.

```sh
flutter pub get
flutter analyze
flutter build apk --release --target-platform android-arm64,android-x64
flutter build web --no-web-resources-cdn
```

خروجی APK یک بیلد Release با کلید آزمایشی Flutter است. برای انتشار عمومی باید با کلید انتشار صاحب برنامه امضا شود. نسخهٔ وب برای پیش‌نمایش رابط و پخش نمونه است. ورود حساب و پخش زنده برای APK طراحی شده‌اند. پوشهٔ iOS همراه سورس است و هدف استقرار 15.0 تنظیم شده است.

## اتصال به VAI

- ورود و بازیابی نشست از `/api/vai/auth/login` و `/api/vai/auth/me` استفاده می‌کنند. نشست در فضای امن دستگاه ذخیره می‌شود.
- خانه، جست‌وجو، هنرمند، آلبوم و پخش از مسیرهای موجود `/api/music` استفاده می‌کنند.
- کتابخانه، لایک شخصی، پلی‌لیست شخصی و انتشارهای ذخیره‌شده با `/api/vai/auth/account-state` و شمارهٔ بازبینی همگام می‌شوند.
- V Party و دوستان از مسیرهای `/api/vai/social` استفاده می‌کنند. به‌روزرسانی اتاق از WebSocket موجود و بازیابی دوره‌ای وضعیت استفاده می‌کند.
- ثبت‌نام، بازیابی رمز و تکمیل آن‌بوردینگ از رابط وب موجود VAI انجام می‌شوند.

در دستگاه‌هایی که رندر شیدر شیشه پشتیبانی می‌شود از شیدر استفاده می‌شود. کتابخانه در دستگاه‌های دیگر ظاهر شیشهٔ مات را به‌عنوان fallback نمایش می‌دهد.

## دارایی‌های بصری

لوگو، آیکن، و تصویر پیش‌فرض کاور از پوشهٔ `images` مخزن VAI آمده‌اند. فایل‌های Söhne در CSS سایت معرفی شده‌اند و پوشهٔ `fonts/` در `.gitignore` مخزن قرار دارد. قلم‌های Söhne برای متن لاتین، Söhne Mono برای زمان و اعداد و Rokh برای متن فارسی ثبت شده‌اند.

## پکیج‌های رابط

- [cupertino_native_better 2.2.0](https://pub.dev/packages/cupertino_native_better/versions/2.2.0) · [مخزن](https://github.com/gunumdogdu/cupertino_native_better)
- [adaptive_liquid_glass 0.2.5](https://pub.dev/packages/adaptive_liquid_glass/versions/0.2.5)
- [cupertino_ui](https://pub.dev/packages/cupertino_ui)

قید `cupertino_native_better: ^2.19.0` در pubspec حفظ شده است. نسخهٔ قفل‌شدهٔ `adaptive_liquid_glass` برابر 0.8.0 است تا حالت شیدر قابل‌فعال‌سازی اندروید در دسترس باشد. تنظیمات کاهش شفافیت و رنگ پخش‌کننده محلی‌اند. تایمر خاموشی و انتخابگر زمان به پخش‌کنندهٔ محلی تعلق دارند.

برای تشخیص ورود در بیلد محلی، از `--dart-define=VAI_AUTH_DIAGNOSTICS=true` استفاده کنید. ثبت تشخیصی رمز و توکن نشست را درج نمی‌کند و در بیلد عادی غیرفعال است.
