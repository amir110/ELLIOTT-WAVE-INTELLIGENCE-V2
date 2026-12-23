# گزارش نگهداری داده و آزمون واقعی Hugging Face XAUUSD — 2026-12-23

## دریافت و نگهداری دادهٔ خام

- Dataset: CarlosSilva1/xauusd-ticks
- Revision ثابت: d14fc64dc3b0452732e60662d94b500a6bb3d534
- مجوز اعلام‌شده در کارت Dataset: CC-BY-4.0
- 174 فایل Parquet، مجموع 286,823,542 Tick، 2,652,343,193 بایت
- بازهٔ واقعی: 2021-05-24T00:00:00.256Z تا 2026-05-22T20:59:59.132Z
- timestamp میلی‌ثانیه UTC؛ Bid و Ask و حجم هر سمت جداگانه؛ Point=0.001 / Digits=3
- Hash ریشهٔ Manifest: 62e7fe78593504a6c785826b692890f88bc9bcf6e6f9354565caa9e531defbf8
- تمام ده آرشیو دریافت و استخراج شدند؛ هر 174 فایل با Manifest از نظر row count، byte size و SHA-256 مستقل تطبیق داده شد. مجموع ردیف‌ها دقیقاً برابر 286,823,542 است. فایل خام پس از پردازش حذف نشد.

## نگهداری و دسترسی

فایل‌های خام Parquet، ده آرشیو اصلی، manifests، خروجی‌های OHLC و گزارش‌های Probe در محیط کاری فعلی نگهداری می‌شوند و ده آرشیو اصلی به‌صورت فایل‌های جداگانه قابل تحویل‌اند. آپلود به Library خصوصی به‌علت محدودیت روزانهٔ بارگذاری فایل رد شد؛ بنابراین ادعای آپلود موفق در Library نداریم.

برای شفافیت: در اجرای اولیه، ده GitHub Actions artifact با مهلت نگهداری 90روزه در مخزن عمومی ساخته شد. فایل خام به Git source tree یا commit اضافه نشده است، اما artifactهای مخزن عمومی خصوصی نیستند و تا پایان مهلتشان ممکن است برای خوانندگان مخزن قابل دسترسی باشند. پس از دریافت همهٔ ده بخش و نگهداری محلی، هر دو Workflow موقت از شاخهٔ اصلی حذف شدند تا artifact جدیدی ساخته نشود. ابزار موجود امکان حذف مستقیم artifactهای قبلی را نداشت؛ تاریخ انقضای ثبت‌شده برای آن‌ها 2027-03-23 است.

## تبدیل Tick به OHLC

کندل‌ها فقط از Tickهای مشاهده‌شده ساخته شدند. Bid و Ask OHLC جدا هستند؛ spread برابر Ask-Bid در آخرین Tick همان کندل است. هیچ synthetic bar، interpolation، gap-fill یا resampling به کار نرفت.

| TF | Bars | SHA-256 CSV |
|---|---:|---|
| M5 | 354,790 | ed25e04ec0e58ab08028564d83e72b1c5af26720b3a126deb824b9b1b4ff44d8 |
| M15 | 118,272 | 6b33f21ac2ed8636eb4064c0eeb33dbc6e154c80ed1bcbdd061ba956f608c086 |
| H1 | 29,586 | dae1f291652ccf793ec18ae253a8087bdc07ae41015f1913f295f10745d4e148 |
| H4 | 8,002 | 4071c421fe774d8e4c43291a1188cc6f2f3178f20ec34d07aca821e019c4531c |
| D1 | 1,555 | c74750213007393edd5fa63d2516bfbe3dbb3c05557fab545fd40aceeee32fa0 |
| MN1 | 61 | 0cdff661b582290f6c775c697a0b8fceec38e5f6ef233e402a79e5e6e5eea0c6 |

### اصلاح رگرسیون MN1

روی پارتیشن واقعی مهٔ 2021 مشخص شد یک ماه تقویمی که از چند Batch داده عبور می‌کند، گاهی پیش از مشاهدهٔ ماه بعد Emit می‌شد. منطق pending bucket اصلاح شد تا ماه فقط پس از مشاهدهٔ Bucket بعدی بسته شود. تست رگرسیون روی 1,156,740 Tick واقعی، با Batch size برابر 250,000، دقیقاً یک کندل MN1 با timestamp برابر 1619827200000 تولید کرد:

REAL_MAY_2021_MN1_BATCH_BOUNDARY_PASS ticks=1156740 bars=1

این تغییر فقط در ابزار Python تبدیل داده است؛ هیچ کد C++ تولیدی یا MQL5 تغییر نکرد.

## Build و تست پایه

- GCC 14.2 Release build: PASS
- ew_target_coverage_probe و ElliottWaveCore ساخته شدند
- CTest: 3/3 PASS — ew_legacy_real_market_tests, ew_registry_abi_real_market_tests, ew_alternate_count_model_tests
- ABI 0x00020008 بدون تغییر
- source_reference: 16/16 فایل در مقایسه با بستهٔ v0.2.135 بایت‌به‌بایت یکسان
- Windows/MSVC و MetaEditor در این محیط اجرا نشدند.

## C++ Probe — روش‌ها و پنجره‌ها

Preset پروژه استفاده شد. در خروجی‌های CONFIG، maxSubTests=0، maxAnchors=0 و maxCandidatesPerLeg=0 بود؛ محدودیت مصنوعی برای حذف Candidateها اعمال نشد. فقط اجرای دارای success=engineRuns، searchComplete=engineRuns و incomplete=0 برابر COMPLETE ثبت شد.

| TF / Window | Method | Result | Waves / Validated / Provisional / In-progress |
|---|---|---|---|
| M5 / 1Y | LEGACY | COMPLETE | 188 / 33 / 155 / 1 |
| M5 / 1Y | RANGE_FRACTION | COMPLETE (log) | 88 / 15 / 73 / 1 |
| M5 / 1Y | ATR, SMC, MDF | INCOMPLETE_TIMEOUT (10s controlled) | no completed result |
| M15 / FULL | LEGACY | COMPLETE | 145 / 59 / 86 / 1 |
| M15 / FULL | RANGE_FRACTION | COMPLETE | 68 / 3 / 65 / 1 |
| M15 / FULL | ATR, SMC, MDF | INCOMPLETE_TIMEOUT (10–20s controlled) | no completed result |
| H1 / FULL | LEGACY | COMPLETE | 134 / 24 / 110 / 1 |
| H1 / FULL | RANGE_FRACTION | COMPLETE | 57 / 2 / 55 / 1 |
| H1 / FULL | ATR, SMC, MDF | INCOMPLETE_TIMEOUT (20–30s controlled) | no completed result |
| H4 / FULL | LEGACY | COMPLETE | 110 / 7 / 103 / 1 |
| H4 / FULL | RANGE_FRACTION | COMPLETE | 50 / 0 / 50 / 1 |
| H4 / FULL | SMC | COMPLETE | 12 / 0 / 12 / 1 |
| H4 / FULL | ATR, MDF | INCOMPLETE_TIMEOUT (10–30s controlled) | no completed result |
| D1 / FULL | LEGACY | COMPLETE | 54 / 2 / 52 / 1 |
| D1 / FULL | RANGE_FRACTION | COMPLETE | 42 / 0 / 42 / 1 |
| D1 / FULL | ATR | COMPLETE | 10 / 0 / 10 / 0 |
| D1 / FULL | SMC | COMPLETE | 10 / 0 / 10 / 1 |
| D1 / FULL | MDF | COMPLETE | 90 / 29 / 61 / 1 |
| MN1 / FULL | LEGACY | COMPLETE | 8 / 0 / 8 / 1 (60 bars in Probe window) |

### مهم‌ترین یافته: M15 Rolling یک‌ساله

- LEGACY، ده Snapshot با گام 30 روز: 10/10 Search کامل؛ زمان کل 30.912 ثانیه؛ سه Snapshot با Target؛ مجموع 12 Target record؛ سه Snapshot با Trade geometry معتبر.
- 2025-10-20: چهار Target (همه projection)، Trade معتبر در حالت Pending BUY limit؛ Entry 3638.6011، Stop 3240.9637، TP1 4910.4029، RR1=3.1984.
- 2025-11-19: چهار Target، سه actual-price accepted؛ Trade معتبر BUY limit در حالت active/entry reached؛ Entry 4019.5073، Stop 3881.5392، TP1 4390.5387، RR1=2.6893.
- 2026-05-18: چهار Target، یک actual-price accepted؛ Trade معتبر BUY stop در حالت active/entry reached؛ Entry 4557.6751، Stop 4493.3570، TP1 4833.7991، RR1=4.2931.
- RANGE_FRACTION روی همان ده Snapshot: 10/10 کامل در 0.663 ثانیه، ولی صفر Target و صفر Trade.

این‌ها historical replay روی feed عمومی‌اند؛ نه سیگنال کنونی، نه broker parity، نه آزمون سودآوری. اختلاف دو روش یک مورد برای بررسی Count lineage و Target selection است، نه مدرک برتری یکی.

### موانع و محدودیت‌ها

- M5/1Y/LEGACY تک Snapshot یک Trade candidate داشت ولی tradeValid=0؛ Entry قبلاً عبور کرده بود و Setup دیرهنگام/غیرقابل‌اقدام بود.
- M15/FULL/LEGACY در endpoint پنج‌ساله Target/Trade نداشت؛ یکی از موانع صریح، تکمیل‌نشدن validation ساختار قبلی D1/G2 بود.
- D1/MDF در final snapshot تعداد 29 ساختار validated داشت، اما Target/Trade تولید نکرد.
- M5 شش-Snapshot Rolling از سقف 240 ثانیهٔ محیط عبور کرد؛ هیچ Snapshot کامل ثبت نشد. این مورد RUNNER_TIMEOUT_NO_RESULT است، نه PASS و نه رد ساختاری.
- روش‌های ATR/SMC/MDF در M5/M15/H1/H4 طبق پنجره‌ها و مهلت‌های جدول، صریحاً INCOMPLETE_TIMEOUT هستند. timeout را با نتیجهٔ ناقص یا PASS جایگزین نکردیم.

## گام فنی بعدی

تمرکز بعدی باید روی تفاوت Count lineage و Target coverage در M15 LEGACY در مقابل RANGE_FRACTION، سپس profile دقیق هزینهٔ ATR/SMC/MDF در M5/M15/H1/H4 باشد. هیچ timeout را با Candidate cap یا خاموش‌کردن validation دور نمی‌زنیم.

این feed یک منبع عمومی مستقل است و به‌هیچ‌وجه Parity با تاریخچهٔ بروکر کاربر محسوب نمی‌شود.


## تکمیل بررسی اختلاف Count Lineage در M15 — Snapshot مورخ 2025-11-19

مقایسه از همان Snapshot، همان پنجره و همان داده انجام شد:

| شاخص | LEGACY | RANGE_FRACTION |
|---|---:|---:|
| Waves | 219 | 72 |
| Completed | 218 | 71 |
| Structural Validated | 25 | 3 |
| Provisional | 194 | 69 |
| In-progress | 1 | 1 |
| Target records | 4 | 0 |
| rootVerificationStatus | ATTEMPT_RESULT_SELECTED | ATTEMPT_RESULT_NOT_SELECTED |
| TradeValid | 1 | 0 |

در LEGACY، Root منتخب شامل زنجیرهٔ G1:A/B/C و G2:W1/W2/W3/W4 تأییدشده بود؛ G2:W5 و بعدی‌های G3 هنوز unresolved بودند. Setup تاریخی از W2 به W3 در یک توالی صعودی آمده بود و Trade geometry آن BUY LIMIT با Entry=4019.50728623، Stop=3881.53915390، TP1=4390.53866439 و RR1=2.68925419140 بود. وضعیت ثبت‌شده active / entry reached است.

در RANGE_FRACTION، Root انتخاب نشد. ساختار بالایی G1:A و G1:D تأیید شده بود، اما G1:B و G1:C با CANDIDATE_UNRESOLVED باقی مانده بودند؛ بنابراین target/trade gate به شکل قابل توضیحی باز نشد. این مشاهده، به‌تنهایی اثبات نمی‌کند LEGACY شمارش درست‌تری دارد. باید pivot lineage، degree mapping و سازگاری قواعد هر شمارش با ساختار بالادستی مستقل بازبینی شود.

**نتیجهٔ موقت:** اختلاف Target Coverage با تفاوت Root selection و اعتبارسنجی زنجیرهٔ بالادستی هم‌راستاست؛ آن را به‌عنوان finding برای بازبینی الگوریتم نگه می‌داریم، نه defect قطعی یا برتری روش.
