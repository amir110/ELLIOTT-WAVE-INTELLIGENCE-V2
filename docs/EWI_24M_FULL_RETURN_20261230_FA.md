# گزارش بازگشت اجرای Full 24M — ۳۰ دسامبر ۲۰۲۶

## نتیجهٔ کلی

فایل دریافتی کاربر: `EWI_24M_FULL_RETURN.zip`  
SHA-256 فایل دریافتی: `5335c4dac89d43dde2f8e9a1bf709acf595d4b4d7e9f5baf3b9c79a519fb48ed`

- ZIP integrity: PASS.
- سه Hash درج‌شده در `FULL_RETURN_SHA256SUMS.txt` برای `full_24m_probe.log`، `ctest_release.log` و `build_release.log` با محاسبهٔ مستقل SHA-256 مطابقت دارند.
- CMake Release configure: PASS.
- Release build: PASS؛ کتابخانهٔ `ElliottWaveCore`، تست‌ها و `ew_target_coverage_probe` ساخته شده‌اند.
- CTest: `100% tests passed, 0 tests failed out of 6`.
- Probe انتهای لاگ را با `PROBE_COMPLETE snapshotsPerMethod=1 methods=1 engineRuns=1 success=1 searchComplete=1 incomplete=0` ثبت کرده است.
- بنابراین اجرای Full به انتهای Probe رسیده و از نظر اجرای ابزار موفق است؛ این وضعیت به‌تنهایی به معنای پذیرش ساختار Root/Count یا Target/Trade نیست.

## دادهٔ واقعی و بازه

بر اساس `XAUUSD_M15_24M.meta.json`:

- منبع: `CarlosSilva1/xauusd-ticks`، revision `d14fc64dc3b0452732e60662d94b500a6bb3d534`، مجوز اعلام‌شده CC-BY-4.0.
- Slice تحلیل: 52,982 کندل M15؛ شروع تحلیل `2024-05-18T00:00:00Z` و Snapshot `2026-05-18T00:00:00Z`.
- Warm-up از `2024-02-18T00:00:00Z` است.
- SHA-256 CSV: `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`.
- 579 فاصلهٔ زمانی بیش از 45 دقیقه، بیشینهٔ gap برابر 263,700 ثانیه.
- synthetic bars، interpolation، resampling و gap-fill همگی صفرند.

## خروجی ساختار و Validation

از خط `SNAPSHOT`:

- `status=OK`، `success=1`، `validationComplete=1` و `searchComplete=1`.
- 3,982 Pivot.
- 259 Wave: تعداد 258 completed، تعداد 25 validated، تعداد 234 provisional و یک in-progress؛ alternates=0.
- نسبت validated به کل Waveها 9.65% است؛ این نسبت صرفاً آمار همین Snapshot است و معیار کیفیت مستقل محسوب نمی‌شود.
- `PIVOT_CALIBRATION_SUMMARY`: تعداد 3,972 causal-confirmed pivots و 3,972 complete-profile pivots، با calibrationDays=90.

### Root / Count Lineage

- `rootVerificationStatus=ATTEMPT_RESULT_NOT_SELECTED`.
- گزارش Root می‌گوید 20 leg کامل و 13 leg تأییدشده‌اند؛ 7 leg تأییدنشده مانده‌اند.
- Legهای تأییدنشده:
  - G3:A، G3:C و G3:E با `CANDIDATE_UNRESOLVED`.
  - G5:A، G5:B و G5:C با `SHORT|NO_CANDIDATE|CANDIDATE_UNRESOLVED`.
  - G6:W1 با `CANDIDATE_UNRESOLVED`.
- در نتیجه Root منتخب/تأییدشده هنوز حاصل نشده است. `searchComplete=1` و `incomplete=0` به معنی پذیرفته‌شدن همهٔ legها نیست؛ این دو فیلد فقط وضعیت تکمیل اجرای جست‌وجو را گزارش می‌کنند.
- `ENGINE_SUMMARY` عیناً: `D1: 2 in progress (Impulse) [20 completed]`.

## Target / Projection / Trade Geometry

این Probe با پرچم صریح `--market-structure-only` اجرا شده است. خط INFO نیز می‌گوید TradeAdvisor عمداً سرکوب شده است.

- `targets=0`.
- `targetSnapshots=0` و `targetRecords=0`.
- `tradeAvailableSnapshots=0` و `tradeValidSnapshots=0`.
- `tradeOutput=SUPPRESSED_ANALYSIS_ONLY`.

بنابراین این اجرای موفق، Target/Projection/Trade Geometry را **اندازه‌گیری یا تأیید نکرده است**. نباید از صفر بودن Targets یا Trade outputs نتیجه گرفت که هدفی پیدا نشده یا Geometry نامعتبر است؛ این بخش طبق تنظیم اجرا نشده است.

## ناهنجاری شمارنده‌های تشخیصی

در `validationSummary` چند مقدار شمارنده منفی دیده می‌شود؛ از جمله:

- `TOP_LEVEL_DISCOVERY requests=-430674298`
- `TOP_LEVEL_DISCOVERY terminalAccepts=-528049314`
- `SIDEWAYS_TRIANGLE_PROBE w4NonExtreme=-1845009296`
- `SIDEWAYS_TRIANGLE_PROBE w4Confirmed=-1845010801`

چون این فیلدها ظاهراً تعداد رخداد/درخواست‌اند، منفی‌شدنشان به احتمال زیاد نشان‌دهندهٔ overflow شمارندهٔ signed با ظرفیت محدود (احتمالاً 32-bit) یا اشکال مشابه در instrumentation است. این هنوز از روی سورسِ نوع فیلدها اثبات نشده؛ پس فعلاً این counters برای استنتاج تعداد واقعی درخواست/قبولی قابل اتکا نیستند. هیچ شواهدی در این Return ثابت نمی‌کند که خود تصمیم‌های ساختاری به‌علت overflow تغییر کرده‌اند؛ باید نوع داده و محل افزایش این counters در سورس دقیقاً بررسی شود.

## وضعیت پذیرش

| گیت | وضعیت |
|---|---|
| دادهٔ واقعی 24M و SHA | PASS |
| CMake Release configure/build | PASS |
| CTest | PASS (6/6) |
| Snapshot / search execution | PASS |
| PROBE_COMPLETE | PASS |
| Root / Count Lineage acceptance | OPEN — Root result not selected; 7/20 root legs unresolved |
| Target / Projection / Trade Geometry | NOT RUN — explicitly suppressed |
| Counter telemetry integrity | OPEN — suspicious negative counters |

## ادامهٔ کار

1. نوع و محل افزایش شمارنده‌های منفی در سورس بررسی شود؛ تشخیص باید مشخص کند overflow فقط telemetry را خراب کرده یا در کنترل/تصمیم موتور هم مصرف شده است. اصلاح telemetry نباید قواعد کشف، Validation یا انتخاب Count را تغییر دهد.
2. هفت Root leg حل‌نشده و علت‌های `CANDIDATE_UNRESOLVED` / `SHORT` / `NO_CANDIDATE` به تفکیک بازه و Degree بررسی شوند؛ Root را به‌زور منتخب نکنیم و provisionalها Setup معاملاتی نسازند.
3. Target/Projection/Trade Geometry هنوز طبق این Run قابل ارزیابی نیست؛ اجرای مناسب آن باید TradeAdvisor را به‌صورت صریح فعال کند و زمینهٔ Ask/spread لازم را داشته باشد. خروجی این Probe مبنای ادعای پذیرش این بخش نیست.

## محدودیت این سند

این سند صرفاً Return ZIP و لاگ‌های ارائه‌شده را ثبت می‌کند. در این مرحله هیچ سورس Production، ABI، Release رسمی v0.2.139 یا Kit محلی کاربر تغییر نکرده است؛ هیچ اجرای مجددی نیز درخواست یا انجام نشده است.
