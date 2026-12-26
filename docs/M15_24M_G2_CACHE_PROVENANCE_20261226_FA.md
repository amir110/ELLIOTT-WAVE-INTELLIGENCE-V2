# منشأیابی Cache و تثبیت علت unresolved بودن Root در XAUUSD M15 — ۲۶ دسامبر ۲۰۲۶

**خط مبنا:** Release رسمی `v0.2.139`، ABI `0x00020009`  
**Snapshot:** `2026-05-18 00:00 UTC`

## دامنه و یکپارچگی

همان ورودی ۲۴ماههٔ مرحلهٔ قبل استفاده شد؛ داده یا Snapshot تغییر نکرد. Instrumentation فقط در کپی تشخیصی Source بوده و رفتار موتور را عوض نمی‌کند. خط `SNAPSHOT` در لاگ نهایی با اجرای قبلی G2 از نظر محتوا یکسان است.

- Dataset: `CarlosSilva1/xauusd-ticks`, revision `d14fc64dc3b0452732e60662d94b500a6bb3d534`, `CC-BY-4.0`.
- 47,104 کندل M15؛ SHA-256 فایل ورودی: `854a53f117da97c9c4a22f50a069b03c71c0597f0b2c26af5a93482932c99171`.
- UTC epoch milliseconds، Bid/Ask مستقل؛ gaps حفظ شده‌اند؛ هیچ synthetic/resampling/interpolation/gap-fill انجام نشده است.
- `topSens=0.1`, `subSens=0.16`, `minSwingBars=2.5`; سقف‌های Candidate/Anchor/Sub-test صفر.
- Full CMake build موفق؛ هدف Probe به‌صورت صریح Build شد؛ CTest برابر `5/5 PASS`.

## Cache و درخواست‌های فرزند

در مجموع 1,741 رخداد Cache ثبت شد: 1,401 HIT، 186 MISS و 154 STORE. `REGULAR_MAP` نام درست نقشهٔ عادی است؛ این نقشه فقط نتایج موفق را نگه نمی‌دارد و می‌تواند `NO_CANDIDATE` و `SHORT` نیز داشته باشد. `PROVISIONAL` نقشه‌ای مستقل است.

126 HIT در phase=1 به تفکیک عمق:
- 124 HIT در depth=1، همگی با Store phase=0 از نظر `cacheKeyHash` و Status برابر بودند. توزیع Status: 59 RESOLVED، 34 NO_CANDIDATE، 30 SHORT و 1 REJECTED/POLICY_DENIED.
- 2 HIT در depth=0، هر دو با Storeهای provisional ایجادشده در همان phase=1 تطبیق داشتند؛ هر دو `UNRESOLVED_CANDIDATE` بودند و نباید به‌عنوان استفادهٔ مجدد از Discovery شمرده شوند.
- برای 124 درخواست عمقی هیچ Store مفقود یا Hash/Status mismatch مشاهده نشد.

در عمق یک، A شامل 109 درخواست (56 Resolve، 27 Short، 26 No Candidate) و C شامل 15 درخواست (3 Resolve، 3 Short، 8 No Candidate، 1 Reject/Policy Denied) بود. Budget و Range stop صفر بود.

## سه درخواست مستقیم Root

سه درخواست `CORRECTION_A_MOTIVE5`، `CORRECTION_A_CORRECTIVE3` و `CORRECTION_C` در phase=1 هرکدام MISS تازه داشتند و سپس با status `-5` در `PROVISIONAL` ذخیره شدند. برای هرکدام Validation start برابر 1 و Candidate unresolved برابر 1 بود؛ Deltaهای outer request برای Budget/Short/Range/NoCandidate صفر بود. درون این درخواست‌ها، Child requestهای عمقی نتایج قبلی Discovery را از Cache دریافت کردند.

## قرارداد کلید Cache

C++ در `ResolveCacheKey` و MQL5 v1.70.14 در `SubResolves()` از ابعاد مؤثر درخواست شامل interval، قیمت ابتدا/انتها، mode، validation depth، direction، diagonal flags، no-triangle، forbid-complete، allowed pattern mask، preserve-policy و interval-local Pivot fingerprint استفاده می‌کنند. `parentPattern`، child label/leg و fractal-degree helper عمداً جزو کلید نیستند؛ این با قرارداد مرجع MQL5 هم‌راستاست.

در این Snapshot شواهدی از Cache stale یا mismatch وجود ندارد. این PASS محدود به همین Snapshot است و برابری تمام مسیرهای Cache در همهٔ Contextها را اثبات نمی‌کند.

## RCA حساسیت Count به Lookback

ماتریس قبلی 1Y تا 5Y با انتهای ثابت `2026-05-18 00:00 UTC` روی دادهٔ واقعی M15، هر پنج Search را کامل و با صفر Budget Stop اجرا کرده بود. نتایج ثبت‌شده:

- Anchor منتخب 1Y تا 5Y: `2025-05-29 01:15Z`، `2024-06-07 20:00Z`، `2025-10-20 19:45Z`، `2023-05-03 22:00Z`، `2021-08-08 22:45Z`.
- Bars/Pivots/Waves/Validation starts: 1Y=`23,179/8,914/167/507`؛ 2Y=`47,104/14,937/200/461`؛ 3Y=`70,830/6,674/84/149`؛ 4Y=`94,465/13,368/84/160`؛ 5Y=`117,821/23,112/145/324`.
- برای همان Segment مشترک 212 کندلی از `2026-01-28 23:30Z` تا `2026-02-02 06:30Z`، قیمت `5596.805→4401.038`: threshold با Lookback تغییر کرده بود: 1Y=`0.05451037`، 2Y=`0.08951177`، 3Y=`0.11287100`، 4Y/5Y=`0.12430405`. Candidate count همان Segment: `65, 64, 46, 34, 53`. Degree0/Degree1: `65/0`، `62/2`، `43/3`، `31/3`، `50/3`.
- همین Segment در 3Y/4Y به‌صورت G1/C و در 5Y به‌صورت G2/C ظاهر شده است. این تفاوت صرفاً Root score نیست؛ Candidate universe و Degree/Parent-Child lineage عوض شده‌اند.
- RCA دوساله جداست: Impulse والد از `2024-06-07` تا `2026-01-28`؛ W5/W1≈293.7% در برابر Fib 261.8% با انحراف ≈12.17% خارج تلورانس؛ ABC بعدی provisional و C≈37.3% طول A.

Source رسمی فعلی این وابستگی را تأیید می‌کند: `averageLogRange_` روی کل ورودی محاسبه می‌شود، `windowRange` از Top search window به‌دست می‌آید، و threshold با `max(topSens * scaleFactor * windowRange, minSwingBars * averageLogRange_)` ساخته می‌شود. بنابراین طول/دامنهٔ Context در upstream Pivot/Swing و فضای Candidate اثر می‌گذارد؛ اصلاح صرف Root ranking این تغییر را رفع نمی‌کند.

گزارش شاخهٔ causal ABI `0x0002000A` قبلاً مسیر rolling/casual را توضیح داده، ولی Source/Patch آن شاخه هنوز بازیابی نشده؛ این گزارش ادعای Build مجدد آن Branch را ندارد.

## وضعیت و تصمیم

- Cache RCA: عدم مشاهدهٔ stale/mismatch در این Snapshot.
- Count Lineage: OPEN؛ علت upstream قوی، Lookback-sensitive calibration است.
- Root: `ATTEMPT_RESULT_NOT_SELECTED`؛ `tradeAvailable=0` و `tradeValid=0`. هیچ Provisional مجوز معامله نگرفت.
- گام بعد: بازیابی Source دقیق causal branch یا ایجاد Branch پژوهشی مستقل و versioned از Source رسمی، با آزمون A/B و انتهای ثابت روی Pivot fingerprint و Candidate identity.
- Release رسمی `v0.2.139`، ABI `0x00020009`، ZIP SHA-256=`bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2` بدون تغییر.

### Hash شواهد محلی
- Probe log: `90f648291ec80f27f8e72611d69f495396b4b5c0c364ee6f3344f18e5c0c8791`.
- Cache CSV: `a88ba0117cc7c7d5ad023cf63893fe91388bb6fe2250b08d6229554103c601ab`.
- Recursive CSV: `c066ecc6625895404f6b9fee9446672dd174569825dee8bab6af41aec3f69911`.
- Corrected summary JSON: `2c4240cfc2f43e514ca15708fee079b85c868dfac900d8df93beac3c906ff3d2`.
- Full build: `b17a7de9f48088492342bb6cd7d94aae11d0ee9d92a69ef89f058b8a3152c0a3`; explicit Probe target build: `836daa0dba7f216fca93d8d158f18723cb6cf0fcd0b7155a72378857312d815e`; CTest: `8dbf98aac0f43a93dbd60edad3202c72e6fd9c52605b8b0cd9e3d48e941838cd`.
- Diagnostic source SHA-256: `d55aec614ffa073e33321437a9b7ac5f97d35418b876ae676e07ed31739a92c6`.
