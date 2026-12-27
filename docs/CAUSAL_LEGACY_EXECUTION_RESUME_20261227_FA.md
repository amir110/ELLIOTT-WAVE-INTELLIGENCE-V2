# ادامهٔ اجرای کالیبراسیون علّی LEGACY — ۲۷ دسامبر ۲۰۲۶

## بازیابی و اجرای قابل‌ردیابی
- شاخهٔ پژوهش: `research/causal-legacy-child-20261227`.
- Patch اصلی: `CAUSAL_LEGACY_CHILD_20261227.patch.gz`، اندازهٔ 17,535 bytes، SHA-256 `0ae300804294795e8c866e92d7282bce6e898fcd79f15b458570620e9d5db2b8`، Git blob SHA-1 `93ff8f5261f0fc45ab7360c88fb3f90ae93d3f37`.
- Patch به محیط اجرای پژوهش بازیابی شد؛ `gzip -t` موفق؛ `patch --dry-run -p1` و اعمال واقعی هر ۱۴ فایل موفق.
- مبنا همان بستهٔ رسمی v0.2.139 با SHA-256 `bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2` است. سورس Release و ABI رسمی تغییر نکرده‌اند.
- GCC 14.2 / CMake Release Build همهٔ targetهای پیش‌فرض موفق؛ هدف `ew_target_coverage_probe` جداگانه نیز Build شد.
- CTest: `6/6 PASS` شامل `ew_legacy_causal_calibration_tests`.
- Workflow موقت فقط برای انتقال Patch ایجاد شد، Artifact دریافت شد و فایل Workflow از شاخهٔ main حذف شد.

## ورودی واقعی
- Evidence v0.2.136 شامل CSV کامل M15 ساخته‌شده از Tickهای مشاهده‌شده بود و بازیابی شد.
- Hugging Face: `CarlosSilva1/xauusd-ticks`, revision `d14fc64dc3b0452732e60662d94b500a6bb3d534`, CC-BY-4.0.
- CSV: 118,272 دادهٔ M15 + header؛ SHA-256 `6b33f21ac2ed8636eb4064c0eeb33dbc6e154c80ed1bcbdd061ba956f608c086`، دقیقاً مطابق گزارش منبع.
- Snapshot مشترک: `2026-05-18T00:00:00Z`; پنجرهٔ Calibration علّی 90 روز؛ minSwingBars=2.5؛ LEGACY؛ Market-structure-only؛ TradeAdvisor خاموش.
- هیچ کندل مصنوعی، resampling، interpolation یا gap-fill انجام نشده است؛ گپ‌های واقعی حفظ می‌شوند.

## نتایج و وضعیت فعلی
- 6M قبلاً با Parent-scoped child range و Parent-confirmation gate کامل شده بود: 17,419 bars، 957 pivots، 123 waves، 7 validated؛ Root هنوز `ATTEMPT_RESULT_NOT_SELECTED` است. این نتیجه پذیرش Count نیست.
- اجرای 12M اکنون دوباره روی همان CSV و کد Patch نهایی آغاز شده است. Slice شامل 29,429 bar از `2025-02-17T00:00:00Z` (90 روز warm-up قبل از شروع 12M) تا Snapshot مشترک است؛ SHA-256 slice: `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`.
- در زمان ثبت این گزارش، Probe 12M هنوز در حال اجراست؛ هنوز `PROBE_COMPLETE` و Snapshot نهایی دریافت نشده، پس نتیجه‌ای برای 12M اعلام نمی‌شود.
- 24M هنوز آغاز نشده و پس از پایان/ثبت 12M اجرا خواهد شد. Timeout قبلی 900s مربوط به اجرای پیشین است؛ نتیجهٔ آن پذیرش محسوب نمی‌شود.

## پذیرش
- کالیبراسیون علّی و قراردادهای واحد: Build/CTest PASS.
- بازار: OPEN؛ 6M Root انتخاب نشده، 12M در حال اجرا، 24M اجرا نشده.
- Target/Projection/Trade Geometry و Reward/Risk از این Market-structure-only probe نتیجه‌گیری نمی‌شوند.
- Release رسمی v0.2.139، ABI 0x00020009، فایل‌های MQL5 و گیت MT5 تأییدشده دست‌نخورده باقی مانده‌اند.


## تفسیر دقیق وضعیت Root و تفکیک شمارنده‌ها — ۲۷ دسامبر ۲۰۲۶

بازبینی مستقیم `src/ew_analysis_engine.cpp` در محدودهٔ انتخاب Root و Refinement (حدود خطوط 4,120–4,240) یک ابهام مهم را روشن کرد:
- `ATTEMPT_RESULT_NOT_SELECTED` به معنی «هیچ Root اولیه‌ای انتخاب نشده» نیست. در این مسیر، `best` از جست‌وجوی Root قبلاً انتخاب شده است؛ سپس یک فراخوانی دوم `RunChainForAnchor` برای Root refinement اجرا می‌شود.
- این وضعیت یعنی فراخوانی دوم یک نتیجه برگردانده، اما نتیجهٔ Refinement نه تعداد/نسبت Legهای اعتبارسنجی‌شده را بهتر کرده و نه در صورت برابر بودن Validation از امتیاز Root انتخاب‌شده بالاتر رفته است؛ بنابراین Refinement جای Root قبلی را نگرفته است.
- `rootRefinementCompletedLegs/rootRefinementValidatedLegs` به زنجیرهٔ تلاشِ اصلاحی مربوط‌اند؛ `selectedRootCompletedLegs/selectedRootValidatedLegs` شمارنده‌های Root باقی‌مانده در خروجی را توصیف می‌کنند. این دو دسته نباید با هم اشتباه گرفته شوند.
- گزارش‌های 6M قبلی وضعیت refinement را ثبت کرده‌اند؛ در Probeهای بعدی باید هر دو دستهٔ شمارنده در خروجی نهایی جداگانه بررسی شوند. Root/Context Stability تا وقتی تمام Legهای Root باقی‌مانده تأیید نشده و Fingerprint معتبر و پایدار نیست، پذیرفته نمی‌شود.
