# گزارش جفت Replay دوازده‌ماههٔ Sideways Memo — ۲۸ دسامبر ۲۰۲۶

## خلاصهٔ تصمیم

Sideways Resolver Memo از نظر Build و قراردادهای واحدی PASS است و خروجی تحلیلی آن در Replay دوازده‌ماهه با نسخهٔ بدون Memo دقیقاً برابر شد. اما در یک جفت اجرای کنترل‌شده، Memo سریع‌تر نشد؛ اجرای Memo حدود 3.05% کندتر از baseline بود. بنابراین این Patch از نظر semantic correctness قابل قبول است، اما بهینه‌سازی Performance آن اثبات نشده و برای 24M یا Production پذیرفته نمی‌شود.

## ساخت و بازتولید

- مبنای Source: بستهٔ رسمی v0.2.139، ABI 0x00020009؛ SHA-256 بسته:
  bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2.
- زنجیرهٔ Memo: causal LEGACY → Child cache → profile optimizations → Triangle/VUnchecked → Sparse RMQ → Pivot Lookup Cache → Sideways Resolver Memo.
- زنجیرهٔ baseline از همان extraction و همان شش Patch اول ساخته شد؛ فقط Patch Sideways Memo برگردانده شد. هیچ Source دیگری بین دو درخت فرق نداشت.
- Patchها dry-run و apply شدند؛ GCC 14.2 / CMake Release Build موفق بود؛ CTest هر دو درخت 6/6 PASS؛ Foundation suite هر دو PASS.
- ew_target_coverage_probe و ew_v17014_foundation_tests جداگانه Build شدند.

## داده و تنظیمات مشترک

- XAUUSD M15، 29,429 کندل مشاهده‌شده؛ ورودی:
  XAUUSD_M15_HF_12M_WARMUP_TO_2026-05-18.csv
- SHA-256 ورودی:
  2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c.
- Warm-up از 2025-02-17 UTC، شروع Analysis از 2025-05-18 UTC، Snapshot ثابت 2026-05-18T00:00:00Z.
- Dataset Hugging Face: CarlosSilva1/xauusd-ticks، revision d14fc64dc3b0452732e60662d94b500a6bb3d534، license اعلام‌شده CC-BY-4.0، time basis برابر UTC epoch milliseconds.
- هیچ synthetic bar، resampling، interpolation یا gap-fill انجام نشد.
- تنظیمات: LEGACY، Calibration=90 روز، Parent-scoped Child، minSwingBars=2.5، preset MT5_XAUUSD_EXHAUSTIVE_CHART_PROFILE_v0.2.134.set، final-only و market-structure-only.
- maxSubTests=0، maxAnchors=0 و maxCandidatesPerLeg=0؛ هیچ سقف شمارشی پنهان یا کاهش دامنهٔ جست‌وجو اعمال نشد.

## نتیجهٔ اجرای Memo

- Exit=0؛ PROBE_COMPLETE؛ success=1؛ searchComplete=1؛ validationComplete=1؛ incomplete=0؛ budget stops=0.
- Runtime=481.677s.
- Snapshot: 1,955 Pivot؛ 217 Wave؛ 216 کامل؛ 19 Validated؛ 198 Provisional؛ یک In-progress.
- Root منتخب: 17 Leg کامل، 10 Validated و 7 unresolved.
- Legهای unresolved: G2 A/C/E؛ G4 A/B/C؛ G5 W1.
- Root refinement status=ATTEMPT_RESULT_NOT_SELECTED.
- Targets=0؛ TradeAdvisor صریحاً suppressed بود. این آزمایش فقط ساختاری است و Trade quality را نمی‌سنجد.

## نتیجهٔ اجرای baseline بدون Memo

- Exit=0؛ PROBE_COMPLETE؛ success=1؛ searchComplete=1؛ validationComplete=1؛ incomplete=0؛ budget stops=0.
- Runtime=467.441s.
- Snapshot و تمام ساختارها و شمارنده‌ها عین اجرای Memo بودند.

## مقایسهٔ کامل خروجی

- هر دو لاگ 735,774 بایت و 1,978 خط دارند و با byte comparison دقیقاً یکسان‌اند (cmp=IDENTICAL).
- SHA-256 هر دو فایل:
  7a42d176aa6ab9b596e3f570e9faf97839f046a91db3de1669b1157874b24289.
- خطوط Engine: 1,975 خط؛ SHA-256:
  fa0d267910db49e90ff0d95858839a7f84d71c79e7c3d88e80e2cd32ff6ff49b.
- بنابراین exact-output/semantic gate برای جفت جدید PASS است؛ Memo در این آزمون هیچ تفاوتی در ساختار، Validation یا diagnostics خروجی ایجاد نکرد.

### محدودیت مقایسه با benchmark تاریخی

گزارش قبلی Pivot Lookup Cache از Hash نرمال‌شدهٔ c025bfa40d21f1b51e1dc9bbff7570e763b7ed261bc02a827c3dfc00f917737e و 1,979 خط Engine یاد می‌کند. فایل کامل آن اجرای قدیمی پس از reset محیط قابل بازیابی نبود. دو اجرای تازه هر دو 1,975 خط Engine دارند و به‌صورت مستقیم با یکدیگر byte-identical هستند. Hash تاریخی بدون شواهد کامل جایگزین یا معادل نتیجهٔ جدید فرض نمی‌شود.

## Performance

- Memo: 481.677s
- Baseline: 467.441s
- تفاوت: Memo حدود 14.236s یا 3.045% کندتر بود.
- فقط یک جفت اجرا موجود است؛ بنابراین این عدد regression آماری قطعی را اثبات نمی‌کند، اما به‌هیچ‌وجه سود Performance را نیز اثبات نمی‌کند.
- تصمیم: PERFORMANCE GAIN NOT DEMONSTRATED — NOT ACCEPTED FOR 24M / PRODUCTION.

## تصمیم مهندسی و گام بعد

1. Patch Sideways Memo در main فقط برای provenance و امکان بازتولید نگهداری می‌شود؛ در زنجیرهٔ 24M بعدی استفاده نمی‌شود.
2. baseline شش-Patchی بدون Memo مبنای پروفایل بعدی است.
3. از baseline بدون Memo، profiling تازه و کوتاه انجام شود تا گلوگاه غالب پس از Pivot Lookup Cache و Sparse RMQ مشخص شود.
4. فقط بهینه‌سازی‌ای ادامه یابد که علت مشخص، Build/CTest موفق، خروجی دقیقاً برابر و سود Performance قابل‌اندازه‌گیری داشته باشد.
5. تا رفع گلوگاه، همان binary قبلی 24M که در 900s Timeout شد دوباره اجرا نشود.
6. Count/Root هنوز پذیرفته نیست: 7 Leg unresolved دارد. این replay مجوز Trade صادر نمی‌کند.

## فایل‌ها و شواهد مرتبط

- Worklog مرکزی: PROJECT_WORKLOG.md در main.
- گزارش جامع Window/Context: docs/PROJECT_WORKLOG_APPEND_20261228_WINDOW_CONTEXT_STABILITY_RESEARCH_FA.md.
- Patch memo: research_artifacts/SIDEWAYS_RESOLVER_LOCAL_MEMO_20261228.patch.
- Manifest machine-readable: evidence/SIDEWAYS_MEMO_12M_PAIRED_REPLAY_20261228.json.
- SHA خام لاگ‌های Memo و baseline یکسان است؛ فایل‌های کامل در Workspace اجرای این جلسه ذخیره شدند و مقدار SHA بالا شناسهٔ integrity آن‌هاست.
