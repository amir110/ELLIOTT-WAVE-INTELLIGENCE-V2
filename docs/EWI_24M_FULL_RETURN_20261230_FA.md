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
- Root منتخب 20 leg کامل، 13 leg تأییدشده و 7 leg تأییدنشده دارد.
- کد انتخاب Root-refinement در `src/ew_analysis_engine.cpp` فقط وقتی خروجی تلاش مجدد را انتخاب می‌کند که تعداد legهای Validationشده بیشتر شود، یا تعداد برابر با نسبت بهتر باشد، یا نسبت Validation دقیقاً برابر باشد و امتیاز اصلاح‌شده از `best.score` بالاتر رود. در این Run هر دو Root شمارش 13/20 داشته‌اند، `rootRefinementImproved=0` و وضعیت `ATTEMPT_RESULT_NOT_SELECTED` است؛ بنابراین تلاش مجدد انتخاب نشده است، نه اینکه اجرای پردازش شکست خورده باشد.
- **محدودیت مهم شواهد:** `rootLegValidationBasis=ROOT_REFINEMENT_ATTEMPT` است؛ بنابراین `rootLegValidationDetail` و فهرست بعدی، هفت Leg حل‌نشدهٔ *تلاش مجدد* را نشان می‌دهند، نه لزوماً همان هفت Leg در Root منتخب. جزئیات هویت Legهای نامعتبر Root منتخب در Return فعلی چاپ نشده است؛ فقط شمار 7/20 ثبت شده. برای جلوگیری از انتساب اشتباه، هویت‌های G3/G5/G6 از این detail نباید به Root منتخب نسبت داده شوند.
- هفت مورد در **تلاش مجدد** عبارت‌اند از G3:A/C/E با `CANDIDATE_UNRESOLVED`؛ G5:A/B/C با `SHORT|NO_CANDIDATE|CANDIDATE_UNRESOLVED`؛ و G6:W1 با `CANDIDATE_UNRESOLVED`.
- در نتیجه Root اولیه حفظ شده، اما Count Lineage acceptance باز است. `searchComplete=1` و `incomplete=0` فقط تکمیل اجرای جست‌وجو را نشان می‌دهند و به معنی پذیرفته‌شدن همهٔ Legها نیست.
- `ENGINE_SUMMARY` عیناً: `D1: 2 in progress (Impulse) [20 completed]`.

## Target / Projection / Trade Geometry

این Probe با پرچم صریح `--market-structure-only` اجرا شده است، اما این گزینه فقط TradeAdvisor را غیرفعال می‌کند؛ کد `CEWTargetBuilder::Compute` همچنان در مسیر تحلیل فراخوانی می‌شود و Target Builder طبق کامنت سورس دست‌نخورده فعال می‌ماند.

- `targets=0`؛ Target Builder اجرا شده اما هیچ Target قابل‌تولیدی برنگردانده است.
- `targetSnapshots=0` و `targetRecords=0`.
- `tradeAvailableSnapshots=0` و `tradeValidSnapshots=0`.
- `tradeOutput=SUPPRESSED_ANALYSIS_ONLY`؛ TradeAdvisor عمداً اجرا نشده است.

**علت ساختاریِ قابل اثبات از خروجی منتخب:** تنها Wave در حال پیشرفتِ گزارش‌شده، `degree=0, group=6, label=2 (W2)` است و از `startBar=52614` آغاز می‌شود. Target Builder برای W2 به Wave1 همان گروه نیاز دارد و آن Wave باید در خروجی نهایی موجود، کامل و `structureValidated=true` باشد. در WAVEهای نهاییِ چاپ‌شده، G6:W2 در حال پیشرفت است و هیچ G6:W1 معتبر/قابل‌استفاده‌ای ثبت نشده است؛ بنابراین شرط W1 برای Projection تأمین نیست و Target Builder آن را رد می‌کند. این نتیجه به جزئیات تلاش Root-refinement وابسته نیست.

نتیجهٔ پذیرش: مسیر Target/Projection **اجرا شده ولی خروجی آن صفر است**؛ به علت فقدان مبنای ساختاریِ تأییدشده، Target acceptance همچنان OPEN است. Trade Geometry/Advisor در این Run **NOT RUN** است، چون `--market-structure-only` آن را صریحاً غیرفعال کرده.

## ناهنجاری شمارنده‌های تشخیصی

در `validationSummary` چند مقدار شمارنده منفی دیده می‌شود؛ از جمله:

- `TOP_LEVEL_DISCOVERY requests=-430674298`
- `TOP_LEVEL_DISCOVERY terminalAccepts=-528049314`
- `SIDEWAYS_TRIANGLE_PROBE w4NonExtreme=-1845009296`
- `SIDEWAYS_TRIANGLE_PROBE w4Confirmed=-1845010801`

**RCA نوع داده تأیید شد.** در سورس موجود در Kit، فایل `include/ew_v17014/ew_analysis_engine.hpp` فیلدهای `validationPhaseRequests` و `validationPhaseTerminalAccepts` را به‌صورت `std::array<int,4>` و شمارنده‌های `sidewaysTriangleProbeRequests` و `sidewaysW4*` را به‌صورت `int` تعریف کرده است. `include/ew_v17014/ew_impulse_search.hpp` نیز شمارنده‌های W4 را از نوع `int` نگه می‌دارد. مسیر تجمیع در `src/ew_analysis_engine.cpp` از `++` و `+=` استفاده می‌کند. در همین مسیر، `terminalProbeRequestsByPhase` و `STerminalSignatureBatch::pending` نیز `int` هستند.

این فیلدها فقط برای شمارش/گزارش استفاده شده‌اند: جست‌وجو در کل سورس نشان می‌دهد این شمارنده‌های مشخص در شرط انتخاب Count یا Validation budget خوانده نمی‌شوند؛ کامنت صریح کد در بخش تجمیع نیز می‌گوید این شمارنده‌ها reporting-only هستند و در Validation budget یا candidate selection شرکت نمی‌کنند. بنابراین اعداد منفی، سرریز شمارنده‌های signed در telemetry هستند و شواهد موجود نشان نمی‌دهد این مقادیر انتخاب ساختار را تغییر داده باشند. با این حال signed overflow در C++ رفتار تعریف‌نشده دارد؛ اصلاح باید end-to-end و با نوع 64-bit unsigned در تمام مبدأها/میانجی‌ها/تجمیع‌ها انجام شود، نه فقط در قالب چاپ نهایی.

## وضعیت پذیرش

| گیت | وضعیت |
|---|---|
| دادهٔ واقعی 24M و SHA | PASS |
| CMake Release configure/build | PASS |
| CTest | PASS (6/6) |
| Snapshot / search execution | PASS |
| PROBE_COMPLETE | PASS |
| Root / Count Lineage acceptance | OPEN — original Root retained; 7/20 root legs unresolved; refinement not selected |
| Target / Projection | Executed; 0 targets because the sole in-progress W2 lacks a validated W1 basis; OPEN |
| Trade Geometry / TradeAdvisor | NOT RUN — explicitly suppressed by analysis-only mode |
| Counter telemetry integrity | RCA confirmed — signed `int` counters overflow; reporting-only fields |

## ادامهٔ کار

1. اصلاح telemetry با پهنای 64-bit unsigned به‌صورت end-to-end، بدون تغییر Search/Validation/Count selection و بدون افزودن هیچ cap.
2. ثبت جداگانهٔ جزئیات Root منتخب و Root-refinement؛ سپس تحلیل هفت Leg نامعتبر Root منتخب و علت‌هایشان به تفکیک Degree. هویت‌های فعلی G3/G5/G6 متعلق به تلاش مجددند، نه قطعاً Root نگه‌داشته‌شده.
3. پس از داشتن مبنای ساختاری تأییدشده برای Projection، اجرای جداگانهٔ TradeAdvisor با Quote context معتبر و Ask/Spread واقعی؛ هیچ Ask مصنوعی ساخته نشود.

## محدودیت این سند

این سند صرفاً Return ZIP و لاگ‌های ارائه‌شده را ثبت می‌کند. در این مرحله هیچ سورس Production، ABI، Release رسمی v0.2.139 یا Kit محلی کاربر تغییر نکرده است؛ هیچ اجرای مجددی نیز درخواست یا انجام نشده است.

## 2026-12-30 — Patch تشخیصی شمارنده‌های 64بیتی و تفکیک Root منتخب/تلاش مجدد

Patch پژوهشی واحد:
- Path: `research_artifacts/DIAGNOSTICS_ROOT_LINEAGE_WIDE_COUNTERS_20261230.patch`
- Git blob SHA: `d027088e06bf47bb4774243fda83412c5b40078b`
- Local SHA-256: `8de73ffbb33f08e8d9a35d22bccb8f9b6b7c7a9d8dbe09e1f4988e88f014ec07`

تغییرات:
1. شمارنده‌های تجمعی diagnostics در Validation phase، Request Origin، Sideways/W4، Terminal signature و `subResolveRequests` به `std::uint64_t` تغییر کردند. Budgetها، indexها، phaseها، عمق‌ها و شروط تصمیم‌گیری همچنان int باقی مانده‌اند.
2. مسیرهای واسط نیز wide شدند: terminal-signature map counts، pending batches، phase request batches و formatter/aggregatorها؛ بنابراین فقط نوع فیلد خروجی تغییر نکرده و overflow در مرحلهٔ تجمیع دوباره ایجاد نمی‌شود.
3. چهار فیلد تشخیصی جدید، جزئیات Root نگه‌داشته‌شده را از Root-refinement attempt جدا می‌کنند. وضعیت `attempt_returned_no_result` نیز از `not_run` مستقل است.
4. Regression test با مقادیر بزرگ‌تر از `INT_MAX`، validation request/terminal accept/origin، subResolveRequests، terminal overflow و W4 diagnostics را کنترل می‌کند.

اعتبارسنجی:
- Release build اهداف `ElliottWaveCore`، `ew_target_coverage_probe` و test targets: PASS.
- CTest: 6/6 PASS.
- اجرای `ew_v17014_foundation_tests`: PASS؛ شامل wide-counter regression و Pivot direct-map cache collision/prune/reset tests.
- Patch با `patch --dry-run` و Apply روی baseline بازسازی‌شدهٔ زنجیرهٔ پژوهشی 10-Patch موفق شد؛ پنج فایل خروجی بایت‌به‌بایت با درخت کامپایل‌شده برابر بودند.

هیچ منطق جست‌وجو، Validation، انتخاب Count، Root-refinement threshold، budget، یا cap تغییر نکرد. شمارنده‌های عریض‌شده فقط telemetry/output هستند و در تصمیم‌های موتور مصرف نمی‌شوند.

محدودیت:
- این Patch روی Release/Production v0.2.139 اعمال نشده و هنوز در Kit محلی کاربر بسته‌بندی نشده است.
- Return فعلی، هویت 7 Leg نامعتبر Root منتخب را جداگانه ثبت نکرده؛ جزئیات قبلی G3/G5/G6 متعلق به refinement attempt است. اجرای بعدی با این Patch، هر دو لیست را جداگانه چاپ خواهد کرد.
- اجرای 24M مجدد هنوز انجام نشده و از کاربر نیز درخواست نشده است.

## Kit تشخیصی واحد — ۳۰ دسامبر ۲۰۲۶

بستهٔ پژوهشی واحد با Patch 11 آماده شد:
- `EWI_24M_PROFILE_KIT_ROOT_DIAGNOSTICS_20261230.zip`
- SHA-256: `1c9ee8939f103d67c69d89f93738f134e92439f17aebf6cc4ee68f6a9dd847a8`
- ZIP integrity: PASS؛ 21 entries؛ Manifest داخلی 15/15 فایل PASS.
- Patch 11 در `patches/11_DIAGNOSTICS_ROOT_LINEAGE_WIDE_COUNTERS_20261230.patch`، Git Blob SHA=`d027088e06bf47bb4774243fda83412c5b40078b`. Runner بعد از Patch 10 آن را با Hash و `patch --dry-run --fuzz=0` کنترل و سپس Apply می‌کند.

تست‌های Kit: Bash syntax، Python py_compile، Context repair 9/9، Hash utility، Runner config 8/8، data hash pin، Patch 11 contract 5/5، Manifest 15/15 و ZIP integrity همگی PASS.

Patch 11 روی درخت پژوهشی موجود 10-Patch با Reverse/Forward و fuzz=0 round-trip شد. Release build هسته و تست‌های پیش‌فرض PASS؛ هدف `ew_target_coverage_probe` جداگانه PASS؛ CTest=6/6 PASS؛ `ew_v17014_foundation_tests` جداگانه Build/Run و PASS.

**محدودیت بازسازی محلی:** فایل‌های cache محلی 06 تا 10 با Git Blob SHAهای pinned یکی نبودند (مثلاً Patch 06 محلی 1,041 bytes در برابر نسخهٔ pinned GitHub با 9,437 bytes). بنابراین بازسازی مستقل از ZIP پایه در این محیط روی Patch 06 متوقف شد و cache محلی برای اعتبارسنجی زنجیره استفاده نشد. Runner تحویلی Patchهای 06 تا 10 را از Commit ثابت `b804b9fd4eeff3fa8651cd24a397995f2c53c7ea` می‌گیرد و Hash دقیق را پیش از repair/apply کنترل می‌کند. لاگ اجرای قبلی کاربر، Apply موفق 10 Patch pinned را نشان می‌دهد. Build فعلی بر درخت پژوهشی موجود 10-Patch اجرا شده؛ اجرای end-to-end تازهٔ Runner در این محیط به‌علت نبود DNS outbound انجام نشده است.

Release رسمی v0.2.139 / ABI 0x00020009 و سورس Production تغییر نکرده‌اند. Full 24M جدید اجرا نشده است؛ هنوز برای اجرای مجدد از کاربر درخواست نشده.


## 2026-12-30 — تلاش مستقل بعدی در محیط ChatGPT

Runner مربوط به Kit تشخیصی با `--mode full` در محیط Linux این نشست اجرا شد. Hash فایل منبع v0.2.139، تست تعمیر Patch برابر 9/9 و کنترل pin داده PASS شدند. اجرای Runner در اولین دانلود `HF_XAUUSD_TICKS_part-01.zip` به علت خطای DNS یعنی `curl: (6) Could not resolve host: github.com` متوقف شد (Exit=6، حدود 27.75 ثانیه). در این محیط آرشیوهای داده cache نشده بودند و DNS برای GitHub در دسترس نبود.

بنابراین این تلاش پیش از دریافت داده، اعمال Patchهای 06–11، Build و اجرای Probe متوقف شده است؛ هیچ خروجی تازهٔ SNAPSHOT، ENGINE_SUMMARY یا PROBE_COMPLETE وجود ندارد. وضعیت صحیح `BLOCKED_ENVIRONMENT_DNS` است و نباید به‌عنوان timeout موتور یا رد ساختار تعبیر شود. هشدار Spreadsheet runtime در شروع پایتون علت توقف نبود؛ تست‌های ذکرشده پس از آن PASS شدند.

برای ادامه، کاربر می‌تواند همان Kit با Patch 11 را در WSL Ubuntu 24.04 که دسترسی شبکه دارد اجرا کند. نیازی به تکرار تست DLL/MetaEditor/MT5 یا parity نیست. پس از دریافت Full Return، Root منتخب و refinement attempt با شمارنده‌های 64بیتی جداگانه بررسی خواهند شد.


## 2026-12-30 — گزارش شکست Patch 11 در اجرای واقعی کاربر

گزارش ارسالی کاربر نشان می‌دهد Patchهای 01 تا 10 با موفقیت اعمال شده‌اند؛ Patchهای 08 تا 10 پس از Context Repair و با صفر context mismatch پذیرفته شده‌اند. Hash Patch 11 نیز صحیح بوده، اما dry-run آن روی source tree واقعی پس از Patch 10 شکست خورده است: یک Hunk در `ew_types.hpp`، دو Hunk در `ew_analysis_engine.hpp` و یک Hunk در `ew_analysis_engine.cpp` تطبیق نداشته‌اند. هیچ پیام `PATCH_APPLIED 11` ثبت نشده و Runner پیش از Build/Probe متوقف شده است.

علت عملیاتی، عدم تطبیق context خود Patch 11 با درخت واقعی تولیدشده توسط زنجیرهٔ pinned و repairهای Runner است. آزمون round-trip قبلی روی یک assembled 10-Patch tree متفاوت، این سازگاری را اثبات نمی‌کرد؛ پس تأیید قبلی Patch 11 بیش از شواهد موجود بوده است. توضیح DNS برای این اجرای کاربر غلط است؛ دانلود و اعمال Patchهای 01 تا 10 در گزارش او موفق بوده‌اند.

وضعیت: `BLOCKED_PATCH11_CONTEXT`. هیچ Build، CTest، Probe یا تحلیل 24M جدیدی در این اجرا رخ نداده است. Kit فعلی برای Full قابل‌قبول نیست و نباید دوباره اجرا شود. گام بعدی، تهیه/بازسازی دقیق source tree پس از Patchهای 01–10، اصلاح Patch 11 بر همان مبنا، و اجرای dry-run/apply با fuzz=0 است. از کاربر اجرای مجدد درخواست نشود؛ فقط در صورت نیاز فایل‌های source مشخص پس از Patch 10 درخواست شوند. Release رسمی v0.2.139 / ABI 0x00020009 دست‌نخورده است.


## اصلاحیهٔ ۳۰ دسامبر ۲۰۲۶ — بازیابی Root منتخب از SNAPSHOT.rootValidation

بازخوانی مستقیم `full_24m_probe.log` داخل Full Return کاربر نشان می‌دهد فیلد `SNAPSHOT.rootValidation` جزئیات کامل Root منتخب را ثبت کرده است. در مقابل، `ENGINE_SUMMARY.rootLegValidationDetail` با `rootLegValidationBasis=ROOT_REFINEMENT_ATTEMPT` متعلق به تلاش refinement ردشده است و نباید با Root منتخب یکی گرفته شود.

Root منتخب: ۲۰ leg کامل، ۱۳ معتبر و ۷ unresolved. هویت هفت unresolved از فیلد SNAPSHOT قابل بازیابی است:

- G3:A، G3:C و G3:E — `CANDIDATE_UNRESOLVED`.
- G5:A، G5:B و G5:C — `SHORT | NO_CANDIDATE | CANDIDATE_UNRESOLVED`.
- G6:W1 — `CANDIDATE_UNRESOLVED`.

بنابراین جملهٔ قبلی این گزارش که هویت هفت leg نامعتبر Root منتخب جداگانه ثبت نشده، نادرست بود و با این اصلاحیه جایگزین می‌شود. برای تعیین هویت این هفت leg Full مجدد لازم نیست. شمارنده‌های ۳۲بیتی در validation summary قبلی overflow کرده‌اند؛ Patch 11 بازپایه‌گذاری‌شده فقط برای telemetry دقیق‌تر در اجرای تشخیصی آینده نگه داشته می‌شود.

Patch 11 اصلی روی درخت دقیق Base + Patchهای 01–10 بازیابی‌شده از Kit قبلی شکست آن گزارش کاربر را دقیقاً بازتولید کرد. نسخهٔ rebased با Git blob SHA `ffbbe468a662df85c48ceb1fe79c8c20f016d8a1` با `fuzz=0` اعمال شد؛ Release build، هدف Probe، Foundation tests و CTest=6/6 همگی PASS شدند. جزئیات در `docs/EWI_24M_PATCH11_REBASE_20261230_FA.md` ثبت شده است. Full 24M و Profile 120s تکرار نشده‌اند.
