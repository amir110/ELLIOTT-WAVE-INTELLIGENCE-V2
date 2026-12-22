# تفکیک نمایش Registry و Competing Root — بستهٔ v0.2.130

## مبنا
- بستهٔ پایه: `ElliottWave_MQL5_v1.70.14_CPP_Migration_v0.2.129.zip`.
- چارت‌های اجرای جدید: `elliottwaveanalyzer_charts_2612221731` (۱۰ تایم‌فریم W1, D1, H12, H4, H1, M30, M15, M5, M2, M1).
- کاربر موفقیت C++ Build و MQL5 Compile بستهٔ v0.2.129 را تأیید کرد.

## نتیجهٔ مرور Worklog
اصلاح قبلی renderer برای رسم مستقل `COMPETING_ROOT` از `ALTERNATE` قبلاً انجام شده و در چارت‌های جدید قابل مشاهده بود؛ تکرار آن لازم نبود. مسئلهٔ باز، تراکم بصری ناشی از نمایش هم‌زمان Registry History و Alternate Count Archive با سقف ۸۰ بود.

## تغییر پیاده‌سازی‌شده
در `mql5/Indicators/ElliottWaveAnalyzer.mq5` گروه‌های زیر مستقل شده‌اند:

| گروه | Input | سقف پیش‌فرض |
|---|---|---:|
| Root رقابتی جاری | `InpShowActiveCompetingRoots` | 12 |
| Root رقابتی تاریخی | `InpShowHistoricalCompetingRoots` | 8 |
| Alternate جاری | `InpShowActiveAlternateCounts` | 12 |
| Alternate تاریخی/Superseded | `InpShowHistoricalAlternateCounts` | 8 |
| Wave Registry history | `InpShowRegistryHistory` / `InpMaxRegistryHistoryDraw` | 24 |

پیش‌فرض: گروه‌های جاری روشن، گروه‌های تاریخی خاموش، برچسب‌های Count تاریخی خاموش. سقف کلی `InpMaxAlternateCountDraw` همچنان محافظ باقی مانده است. Registry history جدیدترین Nodeها را اول رسم می‌کند.

طبقه‌بندی جاری/تاریخی برای Countها از Membership role می‌آید؛ نه از node-level HISTORICAL bit. این کار مانع پنهان‌شدن اشتباه Nodeای می‌شود که دست‌کم یک Membership جاری دارد. سقف‌ها فقط روی رسم اعمال می‌شوند.

## تضمین عدم تغییر
هیچ C++ logic، Registry node/membership، Candidate، Preferred selection، Search، Structural Validation، Target، Trade Advisor، EA، C ABI `0x00020008` یا فایل `source_reference` تغییر نکرده است. خاموش‌کردن یک گروه فقط اشیای chart آن گروه را پنهان می‌کند؛ دادهٔ Archive/Registry باقی می‌ماند.

## آزمون‌ها
- GCC 14.2 Release configure/build: PASS.
- CTest: 3/3 PASS.
- Static delimiter/BOM scan: 28 فایل MQL، صفر خطا.
- Indicator input declarations: 91، بدون نام تکراری.
- `source_reference`: 16/16 فایل byte-identical با v0.2.129.
- MetaEditor compile و live MT5 chart review برای v0.2.130: هنوز انجام نشده؛ Compile موفق کاربر فقط مربوط به v0.2.129 است.

## موارد باز
- بررسی Seedهای تک‌پیوتی M15/M5 روی دادهٔ خام واقعی.
- تکمیل MDF بدون پذیرش خروجی budget-limited به‌عنوان Exhaustive.
- Target/Forward Projection در پنجرهٔ داده تا زمان چارت جدید.
- دسترسی MN1 برای MTF در W1/D1.
- اعتبارسنجی چرخهٔ سفارش EA به‌صورت جداگانه.

بستهٔ جدید: `ElliottWave_MQL5_v1.70.14_CPP_Migration_v0.2.130.zip`.
SHA-256: `ad3d65df375d35178fd535962c94d1aa4f869f1067713a06faa6555ba38d7063`.
