# الحاق دفتر کار — v0.2.134 و دادهٔ بلندمدت Dukascopy — 2026-12-23

## تغییرات کد و آزمون‌ها
- v0.2.134 به‌صورت بستهٔ کامل بر پایهٔ سورس v0.2.132 ساخته شد و اصلاح برچسب‌های Wave Fibonacci نسخهٔ v0.2.133 را حفظ می‌کند.
- C++ یک گزینهٔ داخلی SEWConfig.enableTradeAdvisor با پیش‌فرض true دریافت کرد. فقط در حالت صریح analysis-only، CEWElliottAnalysisEngine محاسبهٔ Trade Advisor را انجام نمی‌دهد؛ Search، Validation، Target Builder، Registry و Reversal Zones تحلیلی حفظ می‌شوند.
- Probe flag --market-structure-only اضافه شد؛ BID-only feed را بدون ساخت Ask/spread پردازش می‌کند و tradeMode=SUPPRESSED_BID_ONLY را گزارش می‌دهد. ورودی quote-aware M5/M15 فاقد spread همچنان رد می‌شود.
- Probe اکنون M5/M15/H1/H4/D1/MN1 با minutes=5/15/60/240/1440/43200 را می‌پذیرد.
- Regression روی 1600 کندل واقعی MT5 Broker: M15 دارای 746 Pivot/91 Wave/2 validated/89 provisional/1 in-progress؛ M5 دارای 756 Pivot/132 Wave/4 validated/128 provisional/1 in-progress. هر دو Search/Validation کامل، Target صفر و Trade suppressed داشتند. این تست، market-structure-only را روی دادهٔ بروکر کنترل می‌کند و نتیجهٔ Dukascopy نیست.
- یک regression روی Fixture واقعی D1 Dukascopy در CTest تضمین می‌کند خاموش‌کردن Trade Advisor خروجی ساختار و Target را حفظ می‌کند.
- Clean GCC 14.2 Release build و build هدف ew_target_coverage_probe: PASS؛ CTest 3/3 PASS؛ Python validator/slicer py_compile PASS؛ MQL static scan 28 files/0 issues؛ C ABI 0x00020008؛ source_reference 16/16 byte-identical.
- Windows/MSVC build و MetaEditor compile این بسته اجرا نشده‌اند. برای v0.2.134 DLL جدید لازم است، چون سورس داخلی C++ تغییر کرده است. Indicator نیز به‌دلیل Wave Fibonacci update باید در MetaEditor کامپایل شود. EA source unchanged.
- بستهٔ کامل v0.2.134: 159 entries، ZIP integrity PASS، 847,808 bytes، SHA-256 ae1152c78ad2e1a29f40df340481e4b9adf95e9952448effe278e5fd0b3cdaee.
- Delivery v0.2.134: 10 entries، outer+nested project ZIP integrity PASS، 946,338 bytes، SHA-256 8f99f4bb48a011143ad217eef27d6f9e360f07df78821e2aac53ff4242ef5f8d.
- Evidence v0.2.134: 16 entries، ZIP integrity PASS، 84,590 bytes، SHA-256 3a4024a48eb5c946ae9528b2bf92af8ee817d80d2924a891a201f3b08c3094d2.

## چارت v0.2.132 و رفع فیبوناچی
- همهٔ 15 چارت پوشهٔ elliottwaveanalyzer_charts_2612231308 بررسی شدند؛ 14 پنل روشن Search COMPLETE داشتند، پنل M5 خاموش بود و از آن نتیجه گرفته نشد. هیچ trade-ready setup دیده نشد؛ H3/H2 فقط W1 in-progress و منتظر W2 بود.
- سه علامت دستی H6/H1/M1 برای ردیابی فرضیهٔ Alternate/Impulse ثبت شد؛ هیچ قانون ردشدن از روی تصویر حدس زده نشد.
- بازبینی سورس روشن کرد Target Fib labels در DrawTargets و Wave Fib labels در ShortFib/DrawWaves دو مسیر مستقل‌اند. v0.2.133 Wave Fib label path را اصلاح کرد تا degree/RET-EXT/nearest ratio/observed end price را جدا نشان دهد. محاسبات/قواعد تغییر نکرده‌اند.
- گزارش چارت: docs/INDICATOR_CHART_REVIEW_20261223_1308_FA.md. گزارش Wave Fib: docs/WAVE_FIBONACCI_LABELS_V0.2.133_20261223_FA.md.

## دانلود Dukascopy شش‌ساله
- Workflow: .github/workflows/download-xauusd-dukascopy-history.yml. منبع: Dukascopy public BID via dukascopy-node 1.52.0؛ بازهٔ UTC از 2021-01-01 شامل تا 2026-12-23 غیرشامل؛ تایم‌فریم‌های M5/M15/H1/H4/D1/MN1.
- اولین Action run 51301683940 تمام 6 CSV را دانلود کرد و validator قدیمی اجرا شد؛ OHLC validation PASS. اما push non-fast-forward شد، چون main در طول دانلود به‌روزرسانی شده بود. Dataset هنوز در main commit نشده؛ اولین run در commit 9f72715 داخل runner شکست خورد و فایل‌ها به artifact منتقل نشدند.
- تعداد ردیف‌ها و SHA-256 در اجرای اول: M5=524,654 rows, 26,219,151 bytes, SHA 0211ebdcd4e3ed3f5f31694129a1f9406e8b504312dc6c391be8162655493ffb؛ M15=174,885 rows, 8,739,437 bytes, SHA 45ba05ac9b0f3fe7a34cfbcdaab5ca86e381726d509d1f03ee198297b7c75ac9؛ H1=52,019 rows, 2,599,646 bytes, SHA 330e8a78e3c9d51f6f5fda3407513ef0ec88c01d72d878cc3b356e71a0e2f84d؛ H4=13,019 rows, 650,561 bytes, SHA 1e9ae3997bcdfe5d32c49483bf29dad3ddaea206fa808edf21962e45cd776575؛ D1=2,178 rows, 108,820 bytes, SHA af52bfe51d64773c52135225a81f3e0717046f5468b5e3c8299d98b298368944؛ MN1=72 rows, 3,623 bytes, SHA 5365efc2d2919d93be0be810024048076618bfa91c9245f93c0487a2567125aa.
- بازهٔ واقعی CSVها: M5 2021-01-03T00:00Z تا 2026-12-22T23:55Z؛ M15 تا 2026-12-22T23:45Z؛ H1 تا 2026-12-22T23:00Z؛ H4 تا 20:00Z؛ D1 تا 2026-12-21؛ MN1 تا 2026-12-01. از حذف flat/weekend candles دادهٔ واقعی sparse است؛ هیچ gap-fill انجام نشده است.
- Validator نسخهٔ جدید اکنون برای هر تایم‌فریم .meta.txt می‌سازد و spread_available=false، ask_available=false و trade_mode=MARKET_STRUCTURE_ONLY را ثبت می‌کند. Workflow به‌روزرسانی شده تا قبل از push، git fetch/rebase روی آخرین main انجام دهد و در صورت race حداکثر سه بار تلاش کند.
- اجرای اصلاح‌شدهٔ دوم 51304929160 در صف GitHub Actions قرار گرفته است؛ هدفش تکرار دانلود با validator جدید و ثبت dataset+metadata+manifest/checksums روی main است. تا پایان run و بررسی فایل‌های remote، commit dataset ادعا نمی‌شود.
- پس از ثبت dataset، artifact TAR.GZ باید دریافت و materialize شود. سپس Probe مستقل روی پنجره‌های 1Y/2Y/3Y/5Y/6Y برای روش‌های LEGACY/RANGE/ATR/SMC/MDF اجرا شود؛ هیچ نتیجه‌ای برای روش/پنجره‌ای که اجرا نشده است ادعا نشود. MDF بزرگ اگر timeout شود صریحاً INCOMPLETE است.
- Dukascopy BID و MT5 Broker data هرگز merge نمی‌شوند. هیچ Ask/spread، RR executable، سفارش یا EA fill از BID-only feed استنتاج نمی‌شود.

## فایل‌های راهنما و اسکریپت
- docs/DUKASCOPY_LONG_HISTORY_PROBE_GUIDE_FA.md
- scripts/validate_dukascopy_ohlc.py
- scripts/slice_dukascopy_ohlc_utc.py
- docs/MARKET_STRUCTURE_ONLY_BID_FEED_V0.2.134_20261223_FA.md