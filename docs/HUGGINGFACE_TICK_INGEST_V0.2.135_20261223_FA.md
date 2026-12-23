# گزارش فنی v0.2.135 — آماده‌سازی ingestion دادهٔ Tick Hugging Face

تاریخ: 2026-12-23

## منبع منتخب
`CarlosSilva1/xauusd-ticks` — مجوز اعلام‌شده CC-BY-4.0، حدود 286,823,542 ردیف و 2.65GB، Tickهای UTC با دقت میلی‌ثانیه و Bid/Ask و حجم‌های مجزا. بازهٔ کارت دیتاست 2021-05-24 تا 2026-05-24 است؛ آخرین زمان قابل مشاهده در Dataset Viewer برابر 2026-05-22 20:59:58 UTC است و حد نهایی باید از همهٔ فایل‌های دانلودشده استخراج شود.

نمونهٔ Viewer شامل Bid=1883.345 و Ask=1883.722 است؛ بنابراین grid سه‌رقمی با Point=0.001 سازگار است. این مقدار فقط Point آغازین است و تا زمان اعتبارسنجی تمام Tickهای فایل پذیرفته نشده است.

نمونهٔ Parquet قابل دریافت: `year=2024/month=03/XAUUSD-2024-03-part0001.parquet`، 23.4MB. Hash اعلام‌شده در metadata صفحهٔ Hugging Face برابر `a541db97456c0451f474b647b7be9cab63b528ff0778deffe979e5a2b45e5451` است؛ این Hash در این نشست از فایل دانلودشده محاسبهٔ مجدد نشده است.

## پیاده‌سازی
- `convert_hf_xauusd_ticks_to_probe_ohlc.py`: خواندن batch-based Parquet، کنترل schema، UTC timestamp، ordering، null/non-finite values، Ask>=Bid، حجم، Point/Spread grid و ساخت M5/M15/H1/H4/D1/MN1 از Tickهای مشاهده‌شده.
- Bid/Ask OHLC و حجم دو طرف مجزا حفظ می‌شوند. ستون Spread دقیقاً اختلاف Ask-Bid در آخرین Tick همان کندل برحسب Point است. هیچ empty bar، interpolation، gap-fill یا synthetic bar تولید نمی‌شود.
- `run_hf_xauusd_probe_matrix.py`: ساخت windowها با کپی ردیف‌های موجود، اجرای Probe، log مستقل و وضعیت صریح COMPLETE/ENGINE_INCOMPLETE/INCOMPLETE_TIMEOUT؛ هیچ override سقف Search اعمال نمی‌شود.
- `build-windows.ps1` هدف `ew_target_coverage_probe` را نیز می‌سازد و وجود executable را کنترل می‌کند.

## آزمون‌های اجراشده
- GCC 14.2 Release build: PASS.
- ساخت صریح `ew_target_coverage_probe`: PASS.
- CTest: 3/3 PASS.
- `py_compile` و CLI `--help` دو اسکریپت: PASS.
- `source_reference/`: 16/16 فایل byte-identical با baseline v0.2.134.
- ABI برابر `0x00020008` باقی ماند؛ C++ production engine و MQL5 Indicator/EA تغییر نکردند.

این CTestها فقط fixture/contractهای موجود نسخهٔ v0.2.134 را تأیید می‌کنند و **آزمون Hugging Face محسوب نمی‌شوند**.

## محدودیت واقعی
دانلود Parquet از Hugging Face و اجرای واقعی Converter/Probe در container این نشست به‌دلیل عدم دسترسی مستقیم شبکه/DNS انجام نشد. در نتیجه Point validation روی تمام Tickها، شمارنده‌های واقعی converter، Target coverage و Trade geometry برای این دیتاست هنوز تولید نشده‌اند. Windows/MSVC و MetaEditor نیز اجرا نشده‌اند.

هیچ Parquet خام یا OHLC مشتق‌شده در GitHub عمومی یا بستهٔ تحویلی قرار نگرفته است. Feed مذکور دادهٔ مستقل پژوهشی است، نه تاریخچهٔ بروکر کاربر و نه مدرک Parity یا اجرای زنده.


## 2026-12-23 — نتیجهٔ واقعی HF Tick Source Validation
- GitHub Actions Run 51314562193 completed SUCCESS; exact workflow: .github/workflows/hf-xauusd-source-validation.yml.
- Entire pinned revision d14fc64dc3b0452732e60662d94b500a6bb3d534 downloaded and checked: 174 Parquet partitions, 286,823,542 Ticks, 2,652,343,193 bytes.
- Earliest Tick 2021-05-24T00:00:00.256Z; latest Tick 2026-05-22T20:59:59.132Z; timestamps are millisecond UTC.
- Point=0.001 / Digits=3 PASS on every Bid, Ask and observed spread. Maximum fractional Point error 9.313225746154785e-10 <= 1e-5; no rounding or repair.
- All required schema/time/order/null/finite/quote/volume checks PASS. Partition row and byte totals independently reconciled.
- Manifest root SHA-256: 3403ffe3ca8ecefa68eea17da3f9ac5df8759c69fb701f11fafd7fd707df38f7. Summary artifact id 17654153365; artifact ZIP SHA-256 f48abda834bff4cce824a5161bed32c562c79c0f900116f5ba5f2d7a8dc16661.
- Raw Parquet stayed in the ephemeral GitHub runner and was deleted. Artifact contains only aggregate JSON metadata and partition hashes; no price dataset or derived OHLC was published.
- Converter and C++ Probe are still NOT RUN on this data. No Target, Projection or Trade coverage is asserted yet. This feed is separate from the user's MT5 broker.
- This section supersedes the earlier v0.2.135 note saying the HF file had not yet been downloaded; that earlier note accurately described the pre-workflow state.