# ریشه‌یابی اثر پنجرهٔ تحلیل بر Pivot، Degree و Root — ۲۵ دسامبر ۲۰۲۶

## جمع‌بندی

نظر کاربر که «مشکل اصلی از پنجره است» با بررسی سورس v0.2.139 و CSVهای پنج Lookback پشتیبانی شد. مکانیزم اصلی شناسایی‌شده، **وابستگی آستانهٔ Swing بالادستی به دامنهٔ کل تاریخچهٔ ورودی** است؛ نه صرفاً امتیازدهی یا انتخاب Root پس از تولید Candidateها.

این یافته با truncation قدیمی پنجرهٔ اخیر (legacy 800-bar/root-search compatibility) فرق دارد. مسیر truncation برای Production در v0.2.139 غیرفعال است؛ اما پارامترهای کالیبراسیون Swing همچنان از کل ورودی محاسبه می‌شوند و با تغییر ابتدای تاریخچه تغییر می‌کنند.

## شواهد مستقیم از سورس رسمی v0.2.139

فایل `src/ew_analysis_engine.cpp`:

- خطوط 3391–3401: `averageRange_` و `averageLogRange_` با پیمایش تمام `count` کندل ورودی محاسبه می‌شوند.
- خطوط 3403–3422: `highest` و `lowest` از ابتدای ورودی (`topSearchFrom=0` در Production) تا `evaluationLastBar_` محاسبه و `windowRange = log(highest)-log(lowest)` تعیین می‌شود.
- خط 3459: `floorThresholdTop = config_.minSwingBars * averageLogRange_`.
- خطوط 3643–3646 و مسیر موازی در 3900–3901: آستانهٔ بالادستی هر Scale این‌گونه ساخته می‌شود:
  `threshold = max(config_.topSens * scaleFactor * windowRange, floorThresholdTop)`.

مقادیر پیش‌فرض در `include/ew_v17014/ew_types.hpp`:
- `topSens = 0.12`
- `minSwingBars = 2.5`

بنابراین با تغییر طول پنجره، هم دامنهٔ کل log-price (`windowRange`) و هم متوسط دامنهٔ کندل‌ها (`averageLogRange`) تغییر می‌کند. این تغییر در ابتدای زنجیرهٔ تشخیص Swing رخ می‌دهد؛ پس می‌تواند Pivotهای بالادستی، تقسیم‌بندی Degree، Anchorهای قابل بررسی و سپس Parent/Child lineage را تغییر دهد. دست‌کاری امتیاز Recency یا Bias پس از این مرحله، Pivotهای متفاوت تولیدشده را یکسان نمی‌کند.

## اندازه‌گیری از پنج Lookback هم‌پایان

ورودی‌ها XAUUSD M15 و یک Snapshot ثابت با انتهای 2026-05-18 بودند. Candidate captureها همان بخش بازار را با زمان/قیمت یکسان ثبت می‌کنند:
- شروع: 2026-01-28 23:30 UTC، قیمت 5596.805
- پایان: 2026-02-02 06:30 UTC، قیمت 4401.038
- طول بخش: 212 کندل M15

مقدار Root threshold ثبت‌شده در Candidate membership:

| Lookback | threshold ثبت‌شده | نسبت به 1Y | Candidateهای همان بخش | Degree 0 / Degree 1 | Confirmed / Provisional |
|---|---:|---:|---:|---:|---:|
| 1Y | 0.05451037 | 1.00x | 65 | 65 / 0 | 24 / 41 |
| 2Y | 0.08951177 | 1.64x | 64 | 62 / 2 | 23 / 41 |
| 3Y | 0.11287100 | 2.07x | 46 | 43 / 3 | 13 / 33 |
| 4Y | 0.12430405 | 2.28x | 34 | 31 / 3 | 8 / 26 |
| 5Y | 0.12430405 | 2.28x | 53 | 50 / 3 | 14 / 39 |

Threshold ثبت‌شده بین پنجرهٔ یک‌ساله و چهارساله بیش از 2.28 برابر شده است. هم‌زمان، برای همان 212 کندل انتهایی، تعداد Candidateها، تخصیص Degree و وضعیت Validation تفاوت دارد. این تطبیق شاهد مستقیمی است که صرفاً مقایسهٔ Root score کافی نیست؛ Candidate universe و سلسله‌مراتب از مرحلهٔ Swing threshold تحت تأثیر Lookback هستند.

## تفکیک دو مسئلهٔ Window

1. **Legacy recent-window truncation:** مسیر قدیمی Source behavior که Search را به یک پنجرهٔ اخیر محدود می‌کرد. این مسیر در Production v0.2.139 کنار گذاشته شده و فقط در Diagnostics/Parity صریح باقی است.
2. **History-dependent threshold calibration:** مسیر جاری که تمام تاریخچهٔ داده‌شده را می‌بیند، اما از High/Low و average range کل همان تاریخچه برای تنظیم Swing threshold استفاده می‌کند. این مورد همچنان موجب حساسیت به طول ورودی است و یافتهٔ اصلی این RCA محسوب می‌شود.

## چرا آزمایش‌های قبلی پاسخ ندادند؟

آبلیشن Recency، High-Price Bias و نرمال‌سازی امتیاز Root در Lookbackهای تکمیل‌شده Root را عوض نکردند. این‌ها عمدتاً معیارهای بعد از کشف Swing/Chain هستند. وقتی خود threshold و مجموعهٔ Swingهای ورودی به Root search با پنجره تغییر می‌کند، حذف bias نهایی راه‌حل بنیادی نیست.

آزمایش ratio-first در 1Y توانست Root جایگزین را انتخاب کند، اما Root فعلی پس از Root Verification به 9/9 موج تکمیل‌شدهٔ Validated رسید؛ در نتیجه مدرکی برای تغییر سیاست Root ranking به‌دست نیامد. فعلاً ranking policy دست‌نخورده باقی می‌ماند.

## مسیر اصلاح پیشنهادی برای پژوهش (هنوز ادغام نشده)

### 1) جداسازی سه مفهوم Window
- **Data/context window:** تاریخچهٔ لازم برای کشف کامل ساختارها و تأیید Pivotها؛ نباید به‌طور قراردادی با افق معامله یکی باشد.
- **Calibration window:** بازهٔ مستقل و صریح برای محاسبهٔ volatility/range موردنیاز thresholdها؛ باید نسبت به تغییر بی‌دلیل Lookback پایدار باشد.
- **Evaluation/active window:** بازه‌ای که ساختار جاری، Projection و Trade eligibility در آن سنجیده می‌شود.

### 2) ماتریس کنترل‌شده
با انتهای ثابت و همان داده/تنظیمات، پنجره‌های 6M، 9M، 12M، 18M، 24M، 36M، 48M و 60M اجرا شوند. برای هرکدام ثبت شود:
- `windowRange` و `averageLogRange`؛
- آستانهٔ Top در هر Scale؛
- تعداد و شناسه/زمان Pivotهای مشترک در ناحیهٔ هم‌پوشان؛
- Anchor و Root identity؛
- Degree و Parent/Child membership؛
- تعداد Confirmed/Provisional/Unresolved؛
- وضعیت کامل Search/Validation و منابع مصرف‌شده.

### 3) Counterfactualهای کالیبراسیون
در کپی پژوهشی و بدون تغییر Release، حداقل سه سیاست مقایسه شوند:
- threshold با دامنه/volatility یک پنجرهٔ مرجع ثابت؛
- threshold مبتنی بر volatility محلی/rolling با طول ثابت زمانی؛
- threshold چندمقیاسی که Calibration را به Degree/Scale مربوط کند، نه به کل دامنهٔ چندساله.

هیچ‌کدام از این سیاست‌ها پیشاپیش درست فرض نمی‌شوند. معیار پذیرش، پایداری Pivotهای مشترک و Count در بخش هم‌پوشان، عدم از دست دادن ساختار Elliott معتبر، عدم ایجاد look-ahead، و حفظ Trade gate است.

### 4) رفتار مرزها
هر ساختاری که پیش از ابتدای Data/Context window آغاز شده و شواهد شروع آن در دسترس نیست باید به‌صراحت `LEFT_BOUNDARY_INCOMPLETE` یا وضعیت متناظر دریافت کند؛ نباید با ساختار ناقص به‌عنوان Parent تأییدشده رفتار شود. در عین حال Context باید در صورت نیاز به‌صورت تطبیقی به عقب گسترش یابد؛ یک عدد ثابت arbitrary برای warm-up جایگزین بررسی ساختار نمی‌شود.

## تصمیم فعلی

- Root rank، قوانین Elliott، Validation و Trade eligibility تغییر نمی‌کنند.
- هیچ کدی در Release v0.2.139 یا ZIP رسمی تغییر نکرده است.
- این RCA علت upstream را از «Root score» به «window-dependent Swing threshold» منتقل می‌کند.
- گام بعدی، اجرای ماتریس Lookback/Calibration و Counterfactualهای کنترل‌شده در کپی پژوهشی است. تنها پس از اثبات پایداری ساختاری و حفظ کامل خروجی‌ها، دربارهٔ اصلاح Production تصمیم گرفته می‌شود.