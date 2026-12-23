# گزارش اصلاحات Trade Diagnostics و Fibonacci — v0.2.132

**تاریخ:** 2026-12-23  
**مبنای کار:** بستهٔ کامل v0.2.131، شواهد خام MT5 بروکر XAUUSD و چارت‌های `elliottwaveanalyzer_charts_2612221905`.

## نتیجهٔ کلی

این مرحله یک اصلاح تشخیصی و نمایشی است؛ نه تغییر در قواعد Elliott، انتخاب Root، مجوز معامله یا محاسبات Target. هدف این است که وقتی هیچ Setup مجاز نیست، اندیکاتور علت واقعی را به‌جای پیام عمومی نشان دهد، و هر سطح فیبوناچی با Degree، نوع Retracement/Extension، قیمت دقیق و پیوندش به Count/Pivot مبدأ قابل شناسایی باشد.

نسخهٔ v0.2.132 از نظر رفتار معامله همان محدودیت‌های v0.2.131 را حفظ می‌کند. هیچ موج Provisional یا Unvalidated مجاز به تولید Setup نشده است.

## 1. علت نبود Setup در شواهد واقعی

برای جلوگیری از حدس، Probe رسمی با سورس همین بسته و CSV خام MT5 موجود در Evidence دوباره اجرا شد. هر دو CSV، ۱۶۰۰ کندل بستهٔ واقعی بروکر را دارند؛ بدون کندل مصنوعی، aggregation، gap-fill یا resampling. آخرین زمان آن‌ها ۱۸ دسامبر ۲۰۲۶ به ساعت ثبت‌شدهٔ سرور بروکر است، نه ۲۲ دسامبر؛ پس این Replay برای همان پنجرهٔ تاریخی ۱۸ دسامبر است و نباید به‌عنوان بازسازی دقیق انتهای چارت‌های ۲۲ دسامبر معرفی شود.

### M15 / LEGACY / 1600 bars

- Search complete و Validation complete؛ هیچ محدودیت بودجه‌ای فعال نبوده است (`maxSubTests=0`).
- ۷۴۶ Pivot Ledger records، ۹۱ Wave، ۹۰ completed، فقط ۲ structurally validated، ۸۹ provisional و ۱ in-progress.
- Root verification: `ATTEMPT_RESULT_NOT_SELECTED`؛ هفت بخش Root گزارش شده‌اند، اما فقط دو بخش اعتبارسنجی شده‌اند: `G1:A` و `G1:C`. سه بخش `G1:B/D/E` با `CANDIDATE_UNRESOLVED` باقی مانده‌اند و `G2:A/B` هنوز در وضعیت containing-pattern-in-progress هستند.
- صفر Target و صفر Trade Setup در همین پنجره.
- Trade Advisor مانع دقیق را مشخص کرد: `D1/G2 C: prior leg A validation incomplete`.

معنای آن: جست‌وجو تمام شده، اما موج C نمی‌تواند به Setup تبدیل شود، چون موج A پیشین در همان توالی هنوز اعتبار ساختاری لازم را ندارد. این رفتار با قانون عدم معامله روی پیش‌نیاز تأییدنشده سازگار است.

### M5 / LEGACY / 1600 bars

- Search و Validation کامل، ۷۵۶ Pivot، ۱۳۲ Wave، ۴ validated، ۱۲۸ provisional و ۱ in-progress.
- صفر Target و صفر Setup اجرایی.
- پیام دقیق همچنان `No trade: W1 of a new sequence ... wait for W2` است. این یک موج اول در توالی تازه است و قبل از شکل‌گیری/تأیید W2 نباید معامله صادر شود.

این دو Replay علت دو نوع Block متفاوت را نشان می‌دهند: M15 به‌خاطر پیش‌نیاز ساختاری تأییدنشده و M5 به‌خاطر در حال تشکیل بودن W1 و نبود W2. هیچ‌کدام Search Truncation نیست.

## 2. تغییر Trade Advisor

فایل تغییرکرده: `src/ew_trade_advisor.cpp`.

وقتی `SelectTradeWave()` هیچ موج واجد شرایطی پیدا نمی‌کند، Advisor اکنون شمارنده‌های تشخیصی می‌سازد و برای نخستین پیش‌نیاز مسدودشده، هویت Degree/Group/Label و اولین Leg شکست‌خورده را توضیح می‌دهد. موارد قابل گزارش شامل primary/alternate in-progress، superseded/deep ABC-A، prior-leg validation و خارج‌بودن از TradeDegree است.

نمونهٔ پیام جدید برای M15 Replay:

`No eligible setup: primary in-progress=1; prior-leg validation blocked=1 [D1/G2 C: prior leg A validation incomplete]. Validation gates unchanged.`

این تغییر فقط متن `trade.note` است. الگوریتم `SelectTradeWave`، `HasValidatedTradePrerequisites`، قواعد Elliott، Entry/Stop/TP، RR، وضعیت سفارش، Trade eligibility و C ABI تغییر نکرده‌اند. قفل‌های ایمنی سست نشده‌اند.

## 3. ردیابی شمارش دستی M15

در چارت M15 کاربر یک مسیر سفید دستی و یک بخش دایره‌کشی‌شده مشخص کرده است. آن تصویر مختصات عددی/Anchor ID قابل استخراج برای هر رأس سفید ارائه نمی‌کند؛ بنابراین نسبت‌دادن یک Rule rejection مشخص به آن شمارش از روی تصویر به‌تنهایی قابل دفاع نیست.

با این حال، روی پنجرهٔ خام MT5 M15 تا ۱۸ دسامبر، Legacy selected-swing stream در همان محدودهٔ زمانی دارای Pivotهای مهم زیر است:

| Bar index در پنجرهٔ ۱۶۰۰ کندلی | زمان ثبت‌شدهٔ بروکر | سمت | قیمت |
|---:|---|---|---:|
| 594 | 2026-12-03 15:00 | HIGH | 3778.09 |
| 665 | 2026-12-04 09:45 | LOW | 3630.66 |
| 728 | 2026-12-07 02:30 | HIGH | 3823.14 |
| 749 | 2026-12-07 07:45 | LOW | 3753.31 |
| 761 | 2026-12-07 10:45 | HIGH | 3797.82 |
| 796 | 2026-12-07 19:30 | LOW | 3747.47 |
| 876 | 2026-12-08 16:30 | HIGH | 3801.43 |
| 920 | 2026-12-09 04:30 | LOW | 3736.62 |
| 970 | 2026-12-09 17:00 | HIGH | 3816.95 |
| 987 | 2026-12-09 21:15 | LOW | 3717.89 |
| 990 | 2026-12-09 22:00 | HIGH | 3806.93 |
| 991 | 2026-12-09 22:15 | LOW | 3742.36 |
| 994 | 2026-12-09 23:00 | HIGH | 3854.25 |

پس درشت‌مقیاس، چرخش‌های قیمتی این بخش در دادهٔ خام و selected Legacy swings وجود دارند؛ نشانه‌ای از حذف کامل آن موج‌حرکت‌های بزرگ از Pivot stream مشاهده نشد. اما این هنوز اثبات نمی‌کند تمام رأس‌های مسیر سفید شما دقیقاً به همین Pivotها نگاشت می‌شوند یا همان Count در Search تولید شده است. برای بستن این Trace باید هر رأس سفید به timestamp/price معین نگاشت شود، سپس Pivot Ledger، Root/Count enumeration، validation reason و renderer filtering به‌ترتیب بررسی شوند. تا آن زمان علت دقیق عدم ترسیم آن شمارش **باز** می‌ماند؛ هیچ Ruleی برای تحمیل مسیر دستی تضعیف نشده است.

## 4. Fibonacci: برچسب و انتساب

فایل تغییرکرده: `mql5/Indicators/ElliottWaveAnalyzer.mq5`، تابع `DrawTargets`.

- برچسب Projection اکنون Degree، نوع `RET` یا `EXT`، متن نسبت و قیمت دقیق را نشان می‌دهد؛ مانند `PROJ D1 RET 38.2% @ 3652.34`.
- برچسب Actual پذیرفته‌شده نیز جداگانه با قیمت واقعی رسم می‌شود؛ مانند `ACT D1 RET 38.2% @ 3643.61`.
- Retracement و Extension از Line Style متفاوت استفاده می‌کنند؛ سطوح Actual همچنان خط پیوسته‌اند.
- Tooltip شامل Count/Wave، قیمت و زمان Pivot آغاز و پایان، زمان‌های تأیید آن دو Anchor، قیمت Projection و وضعیت معتبر بودن Projection basis است.
- فیلتر `LabelFits` برای کاهش هم‌پوشانی متن‌ها حفظ شده است؛ خود Target یا Pivot از موتور حذف نمی‌شود.

هیچ فرمول Fibonacci، نسبت، tolerance، پذیرش Actual-price، Projection basis، Target Builder یا Trade Geometry تغییر نکرده است. این اصلاح فقط مشاهده‌پذیری chart را بهتر می‌کند. MetaEditor و MT5 در این محیط در دسترس نبودند؛ نمایش نهایی برچسب‌ها باید پس از Compile و اجرا در ترمینال کاربر تأیید شود.

## 5. فایل Preset

`MT5_XAUUSD_EXHAUSTIVE_CHART_PROFILE_v0.2.132.set` دقیقاً همان مقادیر پروفایل v0.2.131 را حفظ می‌کند و فقط نام/نسخهٔ فایل به‌روز شده است. از جمله `InpLookback=1600` و `InpMaxSubTests=0`. تنظیمات Search/Trade/MTF عمداً تغییر نکرده‌اند تا اجرای بعدی با خط مبنای همین چارت‌ها قابل مقایسه باشد.

## 6. Build و آزمون‌ها

- GCC Release build: PASS.
- CTest: 3/3 PASS (`ew_legacy_real_market_tests`, `ew_registry_abi_real_market_tests`, `ew_alternate_count_model_tests`).
- Standalone Foundation tests: PASS؛ شامل Assertion جدید روی شناسه و علت prior-leg validation.
- Standalone `ew_target_coverage_probe`: روی CSV واقعی M15 و M5 با همان preset، ۱۶۰۰ کندل، LEGACY، `maxSubTests=0` اجرا شد؛ هر دو Search/Validation کامل.
- MQL static lexical/delimiter/BOM scan: 28 فایل `.mq5/.mqh` در کل بسته؛ صفر مشکل.
- C ABI همچنان `0x00020008` است؛ هیچ record layout یا ABI field تغییر نکرده است.
- هر ۱۶ فایل `source_reference/` نسبت به v0.2.131 byte-identical باقی مانده‌اند.
- Parity suite سه‌پروفایلی بسته‌شده و Smoke test تکرار نشده‌اند.
- Windows/MSVC DLL build و MetaEditor compile این بسته در محیط حاضر انجام نشده‌اند. کاربر v0.2.131 را قبلاً با موفقیت کامپایل کرده بود؛ این تأیید به source جدید v0.2.132 تعمیم داده نمی‌شود.

## 7. وضعیت پذیرش و کارهای باز

| مورد | وضعیت |
|---|---|
| Trade blocking explanation | پیاده‌سازی و آزمون C++ PASS؛ تأیید نمایش زنده نیازمند MT5 |
| Fibonacci degree/type/price/anchor labels | پیاده‌سازی؛ MetaEditor/MT5 display NOT RUN |
| M15 manual white-wave trace | بخشی از Pivot ledger تحلیل شد؛ رأس‌های دستی هنوز timestamp/price قطعی ندارند، بنابراین OPEN |
| Long-history MDF | همچنان OPEN؛ اجرای uncapped روی کل M15 در مهلت قبلی کامل نشده بود |
| Target/Projection تا 22 دسامبر | NOT VERIFIED؛ CSV خام در Evidence تا 18 دسامبر است |
| MN1/D1 MTF history gaps | OPEN |
| EA order lifecycle | NOT VERIFIED؛ log/order/deal واقعی موجود نیست |

هیچ Setup یا سفارش واقعی ایجاد نشده است و هیچ ادعای پذیرش کامل موتور یا EA از این مرحله مطرح نمی‌شود.
