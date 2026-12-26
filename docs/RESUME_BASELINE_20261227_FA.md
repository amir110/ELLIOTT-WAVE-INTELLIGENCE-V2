# گزارش ادامهٔ کار و بازیابی خط مبنای رسمی — ۲۷ دسامبر ۲۰۲۶

## جمع‌بندی

کار از نقطهٔ توقف قبلی بررسی شد. ادعای آخرین پیام مبنی بر اینکه شاخهٔ تازهٔ پژوهشی با rolling causal calibration پیاده‌سازی شده و Build آن تا ۲۵ از ۳۶ مرحله پیش رفته، در Workspace فعلی یا GitHub قابل بازیابی نبود. در مخزن فقط گزارش‌های متنی قبلی وجود دارند؛ هیچ Patch/Source commit یا Build tree برای آن شاخه پیدا نشد. بنابراین آن ادعا را نباید کار تکمیل‌شده تلقی کرد.

## خط مبنای رسمی بازیابی‌شده

- بسته: `ElliottWave_MQL5_v1.70.14_CPP_Migration_v0.2.139.zip`
- ABI: `0x00020009`
- SHA-256 بسته: `bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2`
- مسیر استخراج: `resume_20261227/CPP_Migration_v1.70.14`
- سورس رسمی بدون تغییر باقی ماند.

## بررسی کد مربوط به RCA

در `src/ew_analysis_engine.cpp`:
- `averageLogRange_` از تمام کندل‌های ورودی Analyze محاسبه می‌شود.
- `windowRange` از محدودهٔ Top Search محاسبه می‌شود.
- کف آستانهٔ Top برابر `minSwingBars * averageLogRange_` است و آستانهٔ نهایی از بیشینهٔ آن و مؤلفهٔ `topSens * scaleFactor * windowRange` به‌دست می‌آید.
- `BuildSubSwings` در مسیر فعلی فقط برای ATR Cache دارد؛ مسیر LEGACY مستقیماً `BuildDegreeSwings` را با threshold درخواست ورودی اجرا می‌کند.

این یافته با RCA قبلی حساسیت Count به Lookback سازگار است و توضیح می‌دهد چرا تغییر صرف Root ranking کافی نیست.

## Build و آزمون خط مبنا

- CMake configure با GCC 14.2: موفق.
- Build اول در محیط اجرا به سقف زمان خورد؛ ادامهٔ incremental با parallel=2 موفق شد و همهٔ targetها تا 100% ساخته شدند.
- CTest: `5/5 PASS`:
  - `ew_legacy_real_market_tests`
  - `ew_registry_abi_real_market_tests`
  - `ew_alternate_count_model_tests`
  - `ew_analysis_abi_tests`
  - `ew_sub_resolver_chronology_tests`

این آزمون‌ها فقط خط مبنای رسمی را تأیید می‌کنند و پذیرش causal calibration محسوب نمی‌شوند.

## وضعیت و ادامهٔ دقیق

- شاخهٔ causal جدید: هنوز ایجاد/پیاده‌سازی/Build نشده؛ گزارش‌های قبلی، مشخصات طراحی و نتایج قبلی را حفظ می‌کنند اما جای سورس را نمی‌گیرند.
- گام بعد: پیاده‌سازی نسخه‌دار روی همین Source قابل‌ردیابی؛ rolling calibration باید برای هر bar فقط از داده‌های موجود تا همان bar استفاده کند، هم در Top و هم در Child LEGACY.
- Metadata باید هنگام تأیید Pivot فریز شود؛ Pivot موقت نباید metadata قطعی بگیرد.
- تست‌های مستقل لازم: no-lookahead، ثبات محاسبهٔ یک Pivot در Contextهای هم‌پوشان، مرز ناقص سمت چپ، و تطبیق Top/Child profile.
- بعد از قبولی این تست‌ها، مقایسهٔ واقعی 6M/12M/24M با Snapshot ثابت انجام می‌شود. ATR و MDF هنوز خارج از دامنهٔ این Patch هستند.
- هیچ Release رسمی، Candidate ZIP، ABI یا MQL5 فایل تغییری نکرده است. گیت MT5 تأییدشدهٔ کاربر تکرار نشده است.

## Hash شواهد

- CMake configure log: `1115818e54feb17e6f4964f1670d09bf24c4a61f9067d40b85c9e98e2661c7d2`
- Incremental build log: `cc55185e7f69fd4f108addc247ba049aaa2be8db4e098fbbf5b74f2c965db398`
- CTest log: `e6080f4d493c2d4efe2e212a344c55ce43e4ab0eb54c228240336eee89fe26f2`
- `ew_analysis_engine.cpp`: `a76026f6f29af0396a0e779ff555c21e26748323d494abded3ee313041258961`
- `ew_types.hpp`: `b63f5621e46988c3c0adf5820e2b9069d0253f60b3ec528ed588b29ebfedcb5a`
