# کالیبراسیون علّی LEGACY برای Top و Child — ۲۷ دسامبر ۲۰۲۶

## مبنا و ثبت منبع
- Base: رسمی v0.2.139؛ ZIP SHA-256: `bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2`.
- ABI رسمی `0x00020009`، MQL5 و Release ZIP بدون تغییر.
- Branch: `research/causal-legacy-child-20261227`.
- Patch: `CAUSAL_LEGACY_CHILD_20261227.patch.gz`؛ SHA-256 `0ae300804294795e8c866e92d7282bce6e898fcd79f15b458570620e9d5db2b8`; size 17,535 bytes.
- Patch Git blob SHA-1 روی GitHub و فایل محلی هر دو `93ff8f5261f0fc45ab7360c88fb3f90ae93d3f37` هستند؛ انتقال باینری تطبیق داده شد.
- Patch روی استخراج تازه از Base رسمی با `patch --dry-run -p1` برای هر ۱۴ فایل موفق بود.

## پیاده‌سازی
- پروفایل O(N) و trailing 90-day causal برای LEGACY؛ اطلاعات هر bar فقط از همان زمان و گذشته استفاده می‌کند.
- پروفایل آماری مشترک Top/Child؛ حساسیت هر درجه/مسیر جداست.
- Metadata هر Pivot شامل profile ID، بازهٔ پنجره، range، averageLogRange، threshold/floor، sampleBars، completeWindow، causalAtConfirmation و lookaheadBars است و فقط در Confirmed Pivot فریز می‌شود.
- Preview/Unconfirmed و Pivotهایی که تأییدشان پس از evalEnd است Metadata نهایی نمی‌گیرند.
- Child range اکنون Parent-scoped است: پنجرهٔ trailing فرزند از مرز آغاز Parent عبور نمی‌کند و تا زمان تأیید Pivot آغازین Parent، Child Pivot نهایی تولید نمی‌شود. علت این تغییر این بود که دامنهٔ کل بازار در پنجرهٔ ۹۰روزه برای Childهای کوچک threshold بیش‌ازحد بزرگ می‌ساخت و Pivot universe را به‌شدت کاهش می‌داد.
- گزینهٔ پژوهشی C++، opt-in و پیش‌فرض خاموش است؛ رفتار default نسخه رسمی حفظ شده است. ABI/MQL5 integration عمداً خارج از Patch است.
- Runner مسیرهای نسبی به ریشهٔ پروژه دارد؛ گزینه‌های `--causal-legacy-calibration-days 90` و `--min-swing-bars 2.5` را صریح می‌گیرد.

## Build و CTest
- GCC/CMake Build تمام شد.
- CTest: `6/6 PASS`: `ew_legacy_real_market_tests`, `ew_registry_abi_real_market_tests`, `ew_alternate_count_model_tests`, `ew_analysis_abi_tests`, `ew_sub_resolver_chronology_tests`, `ew_legacy_causal_calibration_tests`.
- Fixture تست علّی: ۸۲ کندل مشاهده‌شدهٔ واقعی XAUUSD/D1؛ پنجره ۲۰روزه صرفاً برای پوشش قرارداد روی Fixture کوتاه است و پذیرش بازار ۹۰روزه/چندماهه محسوب نمی‌شود.
- آزمون‌ها: no-lookahead، overlap-context stability، آمار مشترک Top/Child، Parent-scoped window، Parent-confirmation gate، metadata freeze، Preview metadata exclusion.
- Direct output: `PASS: causal LEGACY calibration contracts | realBars=82 | windowDays=20 | readyBar=17 | pivots=5 | engineLedgerPivots=4 | targetBar=42`.

## دادهٔ واقعی و پروتکل
- Hugging Face dataset: `CarlosSilva1/xauusd-ticks`, revision `d14fc64dc3b0452732e60662d94b500a6bb3d534`, license `CC-BY-4.0`.
- CSV source SHA-256: `6b33f21ac2ed8636eb4064c0eeb33dbc6e154c80ed1bcbdd061ba956f608c086`; 118,272 observed M15 OHLC rows derived from ticks.
- Fixed snapshot `2026-05-18T00:00:00Z`; no synthetic bars, resampling, interpolation or gap filling. Observed gaps are preserved.
- Market probe runs LEGACY with 90d calibration and minSwingBars=2.5; Anchor/Candidate/Sub-tests limits=0 (unlimited). Market structure only, TradeAdvisor explicitly suppressed.

## نتیجهٔ ۶ماهه (Child Parent-scoped + Parent confirmation gate)
- `COMPLETE`; 17,419 bars including 90d warm-up; slice SHA-256 `7aacf05de9c5d25e69e69f1de1b72283f27042e7f5c9200ab492d862dc03e70e`; runtime 34.659s.
- `success=1`, `searchComplete=1`, `validationComplete=1`, `incomplete=0`, `budgetStops=0`.
- 957 total pivots; 955 confirmed and all 955 have complete causal metadata. Threshold range `0.00457931204525`–`0.0353944589348`.
- 123 waves; 122 completed; 7 validated; 116 provisional; 1 in-progress.
- Root `ATTEMPT_RESULT_NOT_SELECTED`: 12 root legs attempted, 6 structurally validated, 6 unresolved. Root Count remains unaccepted.
- Targets=0. TradeAdvisor was disabled by design; no trading-quality conclusion is possible from this analysis-only run.
- Same 6M window baseline without causal: 1,322 pivots /142 waves /8 validated vs causal final 957 /123 /7. Parent-scoped repair removed the catastrophic under-detection of the earlier global-child-range variant, but did not solve Root selection.

## ۱۲ماهه و ۲۴ماهه
At the time this report was written, the final 12M run including Parent confirmation gate was still running. No 12M result may be inferred until the probe emits `PROBE_COMPLETE`. A previous pre-gate Parent-scoped 12M run timed out at 900s. A 24M global-child-range run also timed out at 900s; the final Parent-scoped 24M has not been run/accepted.

## پذیرش و محدودیت
Build/Test contract gate is green, but market Count acceptance remains OPEN: Root not selected in 6M; final 12M pending at report creation; 24M final not run. Root hysteresis under rolling causal calibration needs independent review. ATR/MDF/SMC are separate. No target, projection, trade geometry or Reward/Risk conclusion has been accepted. Official v0.2.139, ABI, package and user's previous MT5 gate remain untouched.


## Follow-up بعد از ثبت گزارش — اجرای نهایی ۱۲ماهه
- تکرار 12M با Patch نهایی و Child LEGACY cache، روی همان Slice با 29,429 ردیف و SHA-256 `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c` در 900.006s به `INCOMPLETE_TIMEOUT` رسید. هیچ Snapshot نهایی تولید نشد.
- بنابراین عبارت «در حال اجرا» در بخش تاریخی بالا فقط وضعیت زمان نگارش گزارش بوده و نتیجهٔ فعلی 12M همچنان ناقص است. 24M نهایی اجرا نشده است.
- گام بعد قبل از اجرای 24M، پروفایلینگ مسیر CHILD_HIERARCHY و رشد تعداد درخواست‌های بازگشتی/ساخت Swing است؛ بدون افزودن هیچ سقف پنهان به Anchor/Candidate/Sub-tests.
