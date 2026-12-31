# ممیزی نگهداری و بازتولید Kitهای پژوهشی — ۳۰ دسامبر ۲۰۲۶

## یافتهٔ ممیزی

درخت شاخهٔ اصلی مخزن amir110/ELLIOTT-WAVE-INTELLIGENCE-V2 و Releaseهای موجود بررسی شد.

### آنچه موجود است
- PROJECT_WORKLOG.md و گزارش‌های Full Return و Profile Kit.
- Patch تشخیصی Patch 11: research_artifacts/DIAGNOSTICS_ROOT_LINEAGE_WIDE_COUNTERS_20261230.patch.
- تعدادی Patch پژوهشی قبلی، از جمله Pivot Lookup، Resolver، Sideways Resolver و Legacy SubSwing cache.
- شواهد Runner و دادهٔ M15 بازسازی‌شده و metadata مرتبط.

### آنچه برای بازسازی دقیق کم است
- snapshot/آرشیو پایهٔ سورس v0.2.139 که Runner روی آن شروع کرده است.
- زنجیرهٔ کامل و مرتب Patchهای 01 تا 10 که دقیقاً در اجرای کاربر اعمال شده‌اند.
- نسخهٔ دقیق Runner و تمام Helperها/فایل‌های جانبی همان Kit به‌صورت یک مجموعهٔ ثابت و قابل‌بازیابی.
- manifest واحدی که hash هر ورودی و خروجی post-Patch-10 را به هم متصل کند.

Release موجود GitHub مربوط به دادهٔ خام HF است و جایگزین بستهٔ پایهٔ سورس یا Kit اجرایی نیست.

## اثر بر وضعیت فعلی

گزارش کاربر ثابت می‌کند Patch 11 روی درخت واقعی حاصل از Runner و Patchهای قبلی dry-run موفق نداشته است. اعتبارسنجی قبلی روی یک درخت بازسازی‌شدهٔ دیگر، سازگاری با درخت واقعی را اثبات نمی‌کند. بنابراین Kit قبلی برای ادامهٔ Full قابل قبول نیست و نباید از کاربر خواسته شود آن را دوباره اجرا کند.

## سیاست اجباری نگهداری از این پس

هر Kit اجرایی پیش از تحویل باید شامل این موارد باشد:

1. snapshot دقیق سورس پایه با شناسهٔ Release/commit و SHA-256.
2. همهٔ Patchها به ترتیب اجرا، همراه با Git blob SHA و SHA-256.
3. Runner، Helperها، فایل‌های تنظیمات و تمام dependencyهای محلی لازم.
4. manifest کامل فایل‌ها و hash مورد انتظار در هر مرحله.
5. دستورالعمل بازسازی مستقل از پوشهٔ محلی کاربر (REPRODUCE.md).
6. لاگ dry-run و apply برای هر Patch؛ اعمال باید با fuzz=0 تأیید شود.
7. نتیجهٔ Build، Foundation tests و CTest روی همان درخت نهایی.
8. ZIP نهایی با integrity check و SHA-256 ثبت‌شده.

فایل‌های متنی، Patchها، Runner و مستندات در مسیر versioned مخزن نگهداری شوند؛ آرشیوهای حجیم در GitHub Release immutable همان Kit قرار گیرند. هیچ فایل اجرایی نباید فقط در محیط موقت دستیار یا پوشهٔ محلی کاربر باقی بماند.

## شرط بازگشت به اجرا

تا وقتی snapshot دقیق post-Patch-10 بازیابی نشده و Patch 11 روی همان snapshot با fuzz=0، Build و تست‌ها را نگذرانده، Kit جدید تحویل نمی‌شود و اجرای Full مجدد از کاربر درخواست نخواهد شد.

این ممیزی نقص فرآیند نگهداری را ثبت می‌کند؛ ادعای بازیابی فایل‌های مفقود یا موفقیت Patch 11 نیست.


## بازیابی مصنوعات Kit قبلی — اصلاحیهٔ ۳۰ دسامبر ۲۰۲۶

در ادامهٔ ممیزی مشخص شد که Kit قبلی در Library همین گفتگو قابل بازیابی بوده است؛ بنابراین درخواست سورس‌های پنج‌گانه از کاربر لازم نبود. از همان ZIP، Base v0.2.139 و زنجیرهٔ کامل 01–10 استخراج و بازسازی شد. Patch 11 اصلی روی درخت واقعی شکست را بازتولید کرد و نسخهٔ rebased با fuzz=0، Build و تست‌ها را گذراند. گزارش دقیق در `docs/EWI_24M_PATCH11_REBASE_20261230_FA.md` و Patch اصلاح‌شده در `research_artifacts/DIAGNOSTICS_ROOT_LINEAGE_WIDE_COUNTERS_REBASED_20261230.patch` ثبت شده‌اند.

این اصلاحیه ادعای کامل بودن آرشیو Kit در GitHub را نمی‌کند: ZIP کامل و Base binary همچنان در GitHub Release مخزن نگهداری نشده‌اند؛ Kit اصلاح‌شده در همین گفتگو تحویل شده و متن Patch و مستندات در GitHub ثبت شده‌اند. الزام نگهداری مستقل Base/Runner/Helperها در GitHub همچنان باز است و باید در مسیر artifact/release حل شود.


## نگهداری Return جدید Full 24M — اصلاحیهٔ ۳۰ دسامبر ۲۰۲۶

فایل Return تازه اکنون مستقیماً در ریشهٔ مخزن main نگهداری می‌شود:
- مسیر: `EWI_24M_FULL_RETURN.zip`
- Git blob SHA: `f7e25913fdc338df821185a378e79779e8c763b4`
- آرشیو شامل ۷ فایل است؛ CRC32 تمام Entryها هنگام دریافت تأیید شد.
- تحلیل فنی و نتیجهٔ Root منتخب در `docs/EWI_24M_FULL_RETURN_PATCH11_REBASED_ANALYSIS_20261230_FA.md` ثبت شده است.

این فایل یک فایل versioned در شاخهٔ main است و هنوز Release asset مستقل/immutable نیست. بستهٔ کامل Kit اصلاح‌شده و Base source binary نیز همچنان در GitHub Release ذخیره نشده‌اند؛ نقص نگهداری مستقل آن‌ها باز می‌ماند و باید پیش از تحویل Kit اجرایی بعدی برطرف شود. فایل Return جدید با فایل قدیمی هم‌نام Library یکی نیست و برای تحلیل فعلی فقط نسخهٔ GitHub با Blob SHA فوق مرجع است.


## نگهداری Trace محدود Root Lineage — ۳۰ دسامبر ۲۰۲۶

Patch تشخیصی محدود در مخزن ثبت شد:
- `research_artifacts/ROOT_LINEAGE_TARGETED_TRACE_20261230.patch.gz.base64`
- Git blob SHA فایل Base64: `d10801e28d5c78efa38757078ff516af3dc2a47d`
- SHA-256 Patch بازشده: `9b6e3cc0eca3d5a6132276e24c39ac2a2f4c8dfd10628ecfccc81e983656a4c1`
- گزارش پیاده‌سازی و مرزهای آزمون: `docs/EWI_ROOT_LINEAGE_TARGETED_TRACE_20261230_FA.md`.

این Patch تنها درخت Source پژوهشی دقیق post-Patch-11 را تغییر می‌دهد و Product Release را تغییر نمی‌دهد. آن را نمی‌توان روی سورس خام v0.2.139 بدون زنجیرهٔ Patchهای قبلی اعمال کرد.

**شکاف نگهداری هنوز بسته نشده است:** Base source ZIP، Patch chain کامل، Runner/Helperهای نسخه‌بندی‌شده و Kit کامل هنوز به‌صورت Release asset immutable مستقل در GitHub قرار نگرفته‌اند. قرارگرفتن یک Patch فشرده در شاخهٔ main، جایگزین ذخیرهٔ این مصنوعات کامل نیست. پیش از تحویل Kit اجرایی بعدی، این شکاف باید در GitHub Release/مسیر آرشیو مستقل حل شود.


## تکمیل نگهداری Patchهای Correction per-leg و Regression تفکیک Root — ۳۰ دسامبر ۲۰۲۶

دو Patch پژوهشی اکنون در شاخهٔ main ذخیره شده‌اند:
- `research_artifacts/EWI_CORRECTION_PER_LEG_DIAGNOSTICS_20261230.patch`: ثبت مستقل علت اعتبارسنجی A/B/C در Correction و انتقال آن به Wave خروجی.
- `research_artifacts/EWI_SELECTED_ROOT_DETAIL_REGRESSION_20261230.patch`: آزمون Engine-level برای جلوگیری از خلط Root منتخب با تلاش Refinement ردشده.

گزارش و نتایج: `docs/EWI_G3_G5_SELECTED_ROOT_DIAGNOSTICS_20261230_FA.md` و `research_artifacts/G3_G5_SELECTED_ROOT_DIAGNOSTICS_RESULTS_20261230.txt`.

این ذخیره‌سازی شکاف نگهداری کامل Kit را نمی‌بندد: Base Source ZIP، زنجیرهٔ کامل Patchها، Runner/Helperها و Kit اجرایی immutable همچنان باید به‌عنوان Artifact قابل‌بازیابی در GitHub Release نگهداری شوند.


## ابزار تطبیق WAVEهای معتبر Root — ۳۰ دسامبر ۲۰۲۶

اسکریپت و خروجی تطبیق ۱۳ موج معتبر درجهٔ صفر با ۱۳ مورد معتبر refinement detail نیز در main ذخیره شدند:
- research_artifacts/verify_selected_root_validated_wave_reconciliation.py
- research_artifacts/SELECTED_ROOT_VALIDATED_WAVE_RECONCILIATION_20261230.txt

اسکریپت فقط بخش معتبر ۱۳تایی را تطبیق می‌دهد؛ هویت هفت unresolved در Root منتخب را اثبات نمی‌کند. SHA لاگ ورودی Full Return در گزارش تطبیق ثبت شده است.

 
## کنترل Pivotهای مرزی Root attempt — ۳۰ دسامبر ۲۰۲۶

ابزار و خروجی کنترل تطبیق مرزهای ۲۰ Segment با Pivot Ledger و CSV واقعی HF ثبت شدند:
- `research_artifacts/verify_root_attempt_pivot_boundaries_20261230.py`
- `research_artifacts/ROOT_ATTEMPT_PIVOT_BOUNDARY_VERIFICATION_20261230.txt`

نتیجه: ۲۱/۲۱ مرز، Pivot calibration یکتا با پنجرهٔ کامل، lookahead صفر، تأیید پس از extreme و قیمت برابر High/Low همان کندل هستند. این کنترل فقط اعتبار مرزهای زنجیرهٔ refinement attempt را تأیید می‌کند و هویت هفت unresolved در selected Root قدیمی را اثبات نمی‌کند.


## شواهد استخراج‌شدهٔ Focused Trace برای G5 — ۳۰ دسامبر ۲۰۲۶

قطعهٔ قابل‌بازبینی از G5 COLD_REPLAY در `research_artifacts/G5_FOCUSED_TRACE_EVIDENCE_20261230.txt` ثبت شده است. این Evidence excerpt شامل Parent status، Candidateهای A و B، درخواست بی‌نتیجهٔ C و نمونه‌های nested SHORT است؛ لاگ کامل replay با SHA-256 مشخص‌شده در گزارش حفظ و تفکیک شده است. این قطعه، جای Full Return/Cache history اصلی را نمی‌گیرد.


## شواهد Focused Trace برای G3 Running Triangle — ۳۰ دسامبر ۲۰۲۶

قطعهٔ G3 از COLD_REPLAY در `research_artifacts/G3_FOCUSED_TRACE_EVIDENCE_20261230.txt` ثبت شده است. این Evidence شامل Parent status، Candidateهای مستقیم A/C/E، reasonهای nested و مرز Policy در E است. منبع کامل replay با SHA-256 ثبت‌شده در گزارش شناخته می‌شود؛ قطعهٔ استخراجی جایگزین Full Return نیست.


## بازیابی هفت slot نامعتبر Root منتخب از Full Return — ۳۰ دسامبر ۲۰۲۶

اسکریپت و خروجی بازسازی جایگاه‌ها و هندسهٔ هفت موج نامعتبر Root منتخب:
- `research_artifacts/verify_selected_root_unresolved_identity.py`
- `research_artifacts/SELECTED_ROOT_UNRESOLVED_IDENTITY_20261230.txt`

این بازسازی از indexهای WAVE، تطبیق ۱۳ موج معتبر، Prefix با ۲۷۶ Pivot اصلی Root و چهار فاصلهٔ متوالی بین Pivotهای 272–276 استفاده می‌کند. هندسه و slotها بازیابی می‌شوند؛ Reasonهای اختصاصی selected Root در Full قدیمی ثبت نشده و از attempt/COLD_REPLAY به آن نسبت داده نمی‌شوند.


## شواهد G6 W1 و ابزار Trace محدود — ۳۰ دسامبر ۲۰۲۶

دو مصنوع مربوط به Trace مستقل G6 ذخیره شدند:
- `research_artifacts/ROOT_LINEAGE_FOCUSED_G6_IMPULSE_TRACE_20261230.patch`
- `research_artifacts/G6_FOCUSED_TRACE_EVIDENCE_20261230.txt`

این Patch فقط ورودی تشخیصی را برای Impulse in-progress دو نقطه‌ای گسترش می‌دهد و Production/ABI/Release را تغییر نمی‌دهد. Evidence از COLD_REPLAY است و Full 24M یا Cache history اصلی را جایگزین نمی‌کند.


## ممیزی یکپارچه Parent / Anchor — ۳۰ دسامبر ۲۰۲۶

گزارش جمع‌بندی ساختار Root و مرزهای Anchor در `docs/EWI_ROOT_PARENT_ANCHOR_AUDIT_20261230_FA.md` ثبت شد. این گزارش به Evidenceهای G3/G5/G6 و Root slot/pivot verification ارجاع می‌دهد و صراحتاً COLD_REPLAY را از Full Return جدا می‌کند.


## Patchهای Diagonal per-leg و اصلاح Fixture Root detail — ۳۰ دسامبر ۲۰۲۶

- `research_artifacts/EWI_DIAGONAL_PER_LEG_DIAGNOSTICS_20261230.patch`: حفظ وضعیت هر یک از پنج زیرموج Diagonal بدون تغییر تصمیم اعتبارسنجی.
- `research_artifacts/EWI_SELECTED_ROOT_DETAIL_TEST_FIX_20261230.patch`: اصلاح فرض نادرست تستی که دو Snapshot را الزاماً متفاوت فرض می‌کرد.
- `research_artifacts/DIAGONAL_PER_LEG_AND_RESOLVER_RESULTS_20261230.txt`: نتایج Foundation، CTest، و معنی دقیق شمارنده‌های Resolver.
- Evidence مربوط به G5 نیز با وضعیت پنج زیرموج Diagonal به‌روزرسانی شد.


## Resolver no-match diagnostics — ۳۰ دسامبر ۲۰۲۶

گزارش استخراج‌شده از Trace14 شامل span، raw Swing count در سه Scale، mode attempts و rejection counters در `research_artifacts/FOCUSED_TRACE14_RESOLVER_DIAGNOSTICS_20261230.txt` ذخیره شد. این نتیجه فقط رفتار COLD_REPLAY را توضیح می‌دهد و مبنای تغییر آستانه/قواعد نیست.


## Swing-sequence evidence و آخرین آزمون پژوهشی — ۳۰ دسامبر ۲۰۲۶

- `research_artifacts/FOCUSED_SWING_SEQUENCE_EVIDENCE_20261230.txt`: توالی دقیق Swingهای G6 W3/W5، G5:C و G5:A diagonal Wave3 به همراه محاسبات پنج پنجرهٔ impulse.
- `research_artifacts/RESEARCH_BUILD_TEST_RESULTS_TRACE16_20261230.txt`: آخرین Build، Foundation و CTest پس از ابزار trace16.


## Impulse Enumerator counters — Trace17 — ۳۰ دسامبر ۲۰۲۶

- `research_artifacts/EWI_IMPULSE_ENUMERATOR_COUNTERS_20261230.patch`: افزودن شمارنده‌های فقط-گزارشی W1 تا W5، rejectionها و FinishImpulse. Patch در تحقیق round-trip شد؛ dry-run/apply با fuzz=0 و تطبیق byte-identical هر سه فایل موفق بود.
- `research_artifacts/FOCUSED_IMPULSE_ENUMERATOR_DIAGNOSTICS_20261230.txt`: آمار دقیق سه Scale برای G5:A Diagonal Wave3، G6 W1 internal Wave3، G5:C و G6 internal Wave5.
- Trace17 SHA-256=`49a2eda77bdbfd6d0679666208112a2d17210a70db224d9399fc4f6f51cc4269`.
- تفسیر مقدماتی پنجره‌های متوالی در swing evidence و توضیح قبلی G6 W3 superseded شده‌اند؛ گزارش تشخیصی و Worklog باید فقط از آمار Enumerator مستقیم استفاده کنند.
- Build/Foundation/CTest بعد از instrumentation: PASS / PASS / 6-of-6 PASS. هیچ Production/ABI/Release تغییر نکرد.


## G6:W1 Diagonal path diagnostics — ۳۱ دسامبر ۲۰۲۶

- Patch پژوهشی: research_artifacts/G6_W1_DIAGONAL_PATH_DIAGNOSTICS_20261231.patch
- Patch SHA-256: 6a96966fedb23e5882f588961b9915887445ccf7f9617e4960eb373628bcb5b6
- Evidence summary: research_artifacts/G6_W1_DIAGONAL_PATH_DIAGNOSTICS_RESULTS_20261231.txt
- Detailed interpretation: docs/EWI_G6_W1_ALTERNATE_TRACE_RESULTS_20261231_FA.md
- Focused diagnostic log SHA-256: 848028c136ffab0706de2c212f102ff4568a11b1a638f42651ccdaca19ae9f3f

Patch روی baseline Source snapshot موجود در G6 W1 Trace Kit با dry-run fuzz=0 و byte-identical round-trip بررسی شد. این patch صرفاً خروجی تشخیصی را توسعه می‌دهد؛ Release رسمی v0.2.139 / ABI 0x00020009 و رفتار Production تغییر نکرده‌اند. Full 24M، Parity، MT5 و CTest در این مرحله اجرا نشده‌اند.


## G3:E Classification RCA — ۳۱ دسامبر ۲۰۲۶

- Evidence summary: research_artifacts/G3_E_CLASSIFICATION_RCA_20261231.txt
- Evidence SHA-256: 78394ce5375de34cc650893027045dc5a1c8a80fe12b8b887febb572305b1134
- Focused replay log SHA-256: ccd404cdb961ddcb2b6fac50c4635235e6398dbc72854f8b044a175a32c2ba87
- Inputs: canonical HF M15 CSV SHA-256 2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff؛ Full Return/Pivot Ledger SHA-256 6889d5c5899ff2e7ba1f80a1feab8a38b6a6dcd2daec5c2f3fd6440605037b95.
- Source snapshot came from EWI_G6_W1_ALT_TRACE_KIT_20261230.zip. Debug domain build and focused runner/replay passed; this was not a Full 24M run and no CTest/Parity/MT5/Release gate was repeated.
- Result: G3:E nested Triangle mode was enabled and attempted on three scales but had no raw candidate; ABC winner remains generic correction / POLICY_REVIEW because variant2 and ratio2=0.726885 is below Flat classification 0.90. No production behavior or Elliott rule changed.


## G5:B / G3:A effective swing-floor diagnostics — ۳۱ دسامبر ۲۰۲۶

- Evidence: research_artifacts/G5_B_SWING_FLOOR_DIAGNOSTICS_20261231.txt
- Evidence SHA-256: 0994f80711fe703ca82f4142f01e7a01324750dd4103318c74bd828c17f26fae
- Focused replay log SHA-256: ccd404cdb961ddcb2b6fac50c4635235e6398dbc72854f8b044a175a32c2ba87
- Finding: causal floorThreshold dominates all three sensitivity multipliers for G3:A child leg2 and G5:B child legs2/3; their effective thresholds are identical and each scale emits two swings. This is diagnostic only; no floor/threshold change or Root promotion.


## Calibration-floor counterfactual — ۳۱ دسامبر ۲۰۲۶

خلاصه و ابزار اجرای مقایسهٔ پژوهشی کف کالیبراسیون در main ثبت شدند:
- docs/EWI_CALIBRATION_FLOOR_COUNTERFACTUAL_SUMMARY_20261231_FA.md
- research_artifacts/CALIBRATION_FLOOR_COUNTERFACTUAL_RESULTS_20261231.txt
- research_artifacts/EWI_FOCUSED_ROOT_TRACE_COUNTERFACTUAL_20261231.cpp

سه لاگ کامل در آرشیو مستقل CALIBRATION_FLOOR_COUNTERFACTUAL_TRACE_20261231.zip نگهداری شده‌اند؛ SHA-256=34a2239feb10c63acc11a256c93552756dadfda29b2c323103430a48ed0485e8. Runner source SHA-256=825fee44b236aa8b414301c57ccd38bbe0dbfe8a558d161988b05b1ff8c00269. لاگ‌ها: minSwingBars=2.5 SHA-256=1f3a699503ddeb2b25f1f3c37c16afa4a133f740994397db1c212968774f9fa8؛ مقدار 1.5 SHA-256=f04efa3a58b5077e47aa6b162e590747752bec253660cab04fd9a7281ef1ed5f؛ مقدار 1.0 SHA-256=e66ca2c4533632c0936a9640dc1f616c43d58fa6c7a9ddded1f04b93f2771c22.

این‌ها Focused COLD_REPLAY پژوهشی هستند، نه Full 24M. ورودی‌ها canonical XAUUSD M15 و Full Pivot/Return Ledger pinned باقی ماندند. Build Debug هدف ew_v17014_domain، کامپایل Runner و هر سه Replay موفق شدند. CTest، Full 24M، Parity، MT5، Release و ABI gate تکرار نشدند. هیچ رفتار Production یا تنظیمات Release تغییر نکرد.

## Calibration floor mechanism audit — ۳۱ دسامبر ۲۰۲۶

- Evidence: research_artifacts/CALIBRATION_FLOOR_MECHANISM_AUDIT_20261231.txt
- SHA-256: 71878b5db551a0b99879ce8fb170544e834162e2ae6527808f143b3c13e0e366
- Source read-through confirmed that minSwingBars scales a log-range reversal floor and the child resolver's 2x parent-range gate; it is not a literal minimum number of bars. Three scale multipliers collapse to the same effective threshold when that floor dominates.
- This is source audit only; no source changes, build, or tests were run. Production value and semantics remain unchanged.


## Independent Root and Top-level sensitivity — ۳۱ دسامبر ۲۰۲۶

- گزارش: docs/EWI_INDEPENDENT_AND_TOPLEVEL_SENSITIVITY_20261231_FA.md
- نتایج/Hashها: research_artifacts/INDEPENDENT_AND_TOPLEVEL_SENSITIVITY_RESULTS_20261231.txt
- Runner گروه‌های مستقل: research_artifacts/EWI_FOCUSED_ROOT_INDEPENDENT_SENSITIVITY_20261231.cpp
- Runner بازسازی Top: research_artifacts/EW_TOP_LEVEL_SWING_SENSITIVITY_20261231.cpp
- آرشیو محلی شش اجرا و دو Runner: EWI_INDEPENDENT_ROOT_SENSITIVITY_TRACE_20261231.zip؛ SHA-256=9441dd559074317be44aa7fd75f9de90a74a2f2d59515d9b6c025ed525f5dea3.
- Source SHAها: independent runner=f5180d21c632df1ecb36380de623369d307fe0ba1d3d0bd997a88a765874b1e0؛ top runner=2b56897f0d6807aac945aa8ea45c4e5c7ff1af60851e335c29f60e3d1a311aac.
- شش log SHAها در فایل Results ثبت شده‌اند. هر سه Parent مستقل و هر 11 child در هر سه کف valid ماندند. Top baseline 276/276 و 21 مرز Root در همهٔ مقدارها دقیقاً بازتولید شد.
- این مرحله focused است؛ Full Analysis/Full 24M، CTest، Parity، MT5، Release و ABI gate اجرا نشدند. هیچ Production behavior یا تنظیمات Release تغییر نکردند.


## Historical XAUUSD M15 data acquisition kit — ۳۱ دسامبر ۲۰۲۶

- Guide: docs/EWI_HISTORICAL_DATA_ACQUISITION_2013_2024_FA.md
- Resumable annual downloader: research_artifacts/Acquire_Dukascopy_XAUUSD_M15_2013_2024.sh
- Strict CSV validator/merger: research_artifacts/Validate_Dukascopy_XAUUSD_M15_2013_2024.py
- Local ZIP: DUKASCOPY_XAUUSD_M15_2013_2024_KIT.zip; SHA-256=2a4c5b9dab80cc6772ffcd3bcaaf5ba963641aff4a85e9d27b41758d5fea8763
- Bash SHA-256=46a40230cadc283b92dfef1cb7d437f028e5fd2099035da97df1910a9302f0e5
- Python SHA-256=a48c9bd9925a9ed520a092a7fe689bbeae89152d1e66fd05085ff86db5933bea
- Scripts were syntax-checked only. No historic data has yet been downloaded or quality-approved; the runtime could not resolve the Hugging Face host. The annual Dukascopy downloader is staged for execution in the user's WSL network environment if needed.


## Derived HF XAUUSD M15 Release asset — ۳۱ دسامبر ۲۰۲۶

- Existing raw archive release tag: hf-xauusd-ticks-2021-2026-v1; 10 original Parquet ZIP shards remain published.
- Rebuild workflow: .github/workflows/rebuild-hf-xauusd-m15-release.yml; run 52925419263 PASS.
- Derived M15 asset: HF_XAUUSD_M15_BID_ASK_2021-2026_v1.zip; size=6,303,831; SHA-256=d9d9352a76113c86a9dd41b216d67c2d9f4558573e0297ca50fcd66d3ce52346.
- Sidecar SHA file: HF_XAUUSD_M15_BID_ASK_2021-2026_v1.zip.SHA256SUMS.txt; SHA-256=b770eb564b45bc4efc7344a0397a1c4fbb91f691544bd70eb55f3a557c2038fb.
- M15 CSV inside asset: 118,272 bars; SHA-256=6b33f21ac2ed8636eb4064c0eeb33dbc6e154c80ed1bcbdd061ba956f608c086; no interpolation/synthetic/gap filling/resampling.
- Windows downloader: tools/data/Get-HF-XAUUSD-M15.ps1; Windows PowerShell 5.1 parser and end-to-end download/extract/hash check passed on Windows Server 2022 (workflow run 52925683252).
- Release URL: https://github.com/amir110/ELLIOTT-WAVE-INTELLIGENCE-V2/releases/tag/hf-xauusd-ticks-2021-2026-v1.
