# گزارش پذیرش Release v0.2.139 — ۲۵ دسامبر ۲۰۲۶

## دامنه
یک Release یکپارچه بر مبنای MQL5 v1.70.14 با C++17 و ABI `0x00020009`. اصلاحات Root Search، Trade Eligibility، انتقال Ask تاریخی، Target lifecycle و Pivot chronology در یک سورس ادغام شده‌اند؛ Candidateهای میانی جداگانه تحویل نشده‌اند.

## اصلاحات
- Production C ABI در کل تاریخچهٔ ورودی Root Search می‌کند؛ recent-window فقط در پروفایل صریح `SOURCE_DEFAULTS` برای Diagnostics/Parity باقی است.
- Search و Validation کامل از «Count پیدا شد یا نه» جدا هستند. معامله فقط با Search جامع، Validation کامل، هندسهٔ معتبر و پیش‌نیازهای ساختاری کامل مجاز می‌شود.
- Ask OHLC تاریخی از Tickهای مشاهده‌شده با `CopyTicksRange(COPY_TICKS_ALL)` دریافت می‌شود. هیچ Ask از Spread یا قیمت جاری بازسازی نمی‌شود. BUY entry=Ask/exit=Bid؛ SELL entry=Bid/exit=Ask؛ Quote ناقص Fail-Closed است.
- Target وضعیت forward/touched/passed/unknown دارد؛ سطح منقضی‌شده دیگر به‌عنوان Projection آینده امتداد نمی‌یابد.
- توالی Pivot هم‌کندل/نامرتب در LEGACY، RANGE FRACTION، ATR و MDF رد می‌شود؛ SMC خارج از Guard جدید است.

## Build و آزمون
- GCC 14.2 Linux x86_64 Release: PASS.
- CTest: 5/5 PASS، شامل دو Fixture واقعی Dukascopy، Alternate Count، ABI Root-scope/Trade-gate و Pivot chronology.
- `ew_v17014_foundation_tests`: PASS.
- MQL static scan: 18 فایل، صفر ایراد UTF-8/delimiter/local-include؛ این MetaEditor Compile نیست.
- 16 فایل `source_reference/` بایت‌به‌بایت با Manifest مرجع برابرند.

## داده و نتایج
- منبع عمومی `CarlosSilva1/xauusd-ticks`، revision `d14fc64dc3b0452732e60662d94b500a6bb3d534`، CC-BY-4.0؛ 286,823,542 Tick، بازهٔ 2021-05-24 تا 2026-05-22 UTC؛ OHLCهای Bid/Ask جداگانه؛ بدون synthetic/resampling/interpolation/gap-fill.
- M15 Lookbackهای 1Y تا 5Y در Snapshot مشترک 2026-05-18 و Snapshotهای منتخب با Search/Validation کامل و بدون Budget Stop اجرا شدند. در Lookbackهای 2Y تا 5Y پیش‌نیاز C unresolved بود و مجوز معامله صادر نشد.
- H1 چهار Snapshot مستقل یک‌ساله با Search/Validation کامل داشت. یک هندسهٔ 2024 با RR1≈0.30 و RR2≈1.03 به‌درستی رد شد.
- چهار بازپخش معتبر M15 با سمت Quote صحیح: یک BUY تا TP3 و سه معامله پیش از TP1 با Stop خاتمه یافتند. نمونه برای Win Rate/Expectancy کافی نیست و OHLC ترتیب Tick درون کندل را مشخص نمی‌کند.
- در 16 سطح Target: شش مورد پیش از Snapshot لمس/Anchor پذیرفته، چهار مورد پیش از Snapshot بدون لمس range دقیق عبور کرده، دو Projection آینده بعداً لمس و چهار Projection تا انتهای داده لمس‌نشده ماند.

## محدودیت‌ها
- یک‌سالهٔ M15/ATR به سقف زمان محلی رسید و `INCOMPLETE_TIMEOUT` است.
- پوشش ساختاری عمومی M1 سال‌های 2011–2024 و پذیرش چندسالهٔ MDF/ATR هنوز انجام نشده‌اند.
- Windows/MSVC، MetaEditor و runtime MT5 برای ABI جدید `0x00020009` از محیط Linux اجرا نشده‌اند. اسکریپت `build-windows.ps1` در بسته Build، CTest 5/5 و Foundation tests را اجرا می‌کند. تأیید قبلی کاربر مربوط به ABI `0x00020008` است.
- Parity سه‌پروفایل و Smoke gate بسته‌شده تکرار نشدند.

## بستهٔ واحد
- `ElliottWave_MQL5_v1.70.14_CPP_Migration_v0.2.139.zip` — 964,467 bytes.
- SHA-256: `bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2`.
- ZIP integrity PASS؛ 203 فایل در آرشیو و 202/202 فایل دارای checksum در `SHA256SUMS.txt` تأیید شدند.
- Build در Windows از Developer PowerShell for VS 2022 و ریشهٔ بسته: `powershell -NoProfile -ExecutionPolicy Bypass -File .\build-windows.ps1 -Configuration Release`.

## اصلاح خطای کامپایل Indicator در همان Release — 2026-12-25

- خطای گزارش‌شده: `undeclared identifier 'g_tf'` و `cannot convert enum` در خط فراخوانی `EW_BuildObservedAskOhlc` در `ElliottWaveAnalyzer.mq5`.
- علت: `g_tf` فقط در EA تعریف شده است؛ Indicator تاریخچهٔ خود را با `CopyRates(_Symbol,(ENUM_TIMEFRAMES)_Period,...)` می‌گیرد و متغیر `g_tf` در فایل Indicator وجود ندارد.
- اصلاح: آرگومان timeframe فراخوانی به `(ENUM_TIMEFRAMES)_Period` تغییر یافت؛ این دقیقاً تایم‌فریم همان آرایهٔ `rates[]` و نوع مورد انتظار تابع است. منطق Bid/Ask یا تحلیل تغییر نکرد.
- Static scan پس از اصلاح: 18 فایل، صفر ایراد. ZIP CRC PASS؛ 203 فایل آرشیو؛ 202/202 checksum match.
- فایل ZIP با همان نام `ElliottWave_MQL5_v1.70.14_CPP_Migration_v0.2.139.zip` به‌روزرسانی شد؛ نسخه/ABI جدیدی ساخته نشد. SHA-256 جدید: `bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2`.
- MetaEditor در محیط ساخت حاضر در دسترس نیست؛ بنابراین این اصلاح از سمت من MetaEditor-compiled اعلام نمی‌شود. نتیجهٔ کامپایل فایل اصلاح‌شده باید در MetaEditor کاربر تأیید شود.


## تأیید اجرای Release توسط کاربر — 2026-12-25
- پس از اصلاح فراخوانی timeframe در Indicator (استفاده از `(ENUM_TIMEFRAMES)_Period`)، کاربر تأیید کرد کامپایل کدها و اجرای اندیکاتور روی چارت بدون مشکل بوده است.
- بنابراین گیت Compile/MT5 runtime برای بستهٔ اصلاح‌شدهٔ `v0.2.139` با ABI `0x00020009` بسته است. یادداشت قبلی این گزارش که می‌گفت MetaEditor در محیط ساخت در دسترس نبود، دربارهٔ محیط ساخت است و به معنای ناموفق بودن تست کاربر نیست؛ اکنون تأیید اجرای خارجی کاربر ثبت شده است.
- نسخه و فایل ZIP رسمی تغییر نکرده‌اند. Parity سه‌پروفایلی و Smoke gate تکرار نشده‌اند.
