# حالت Market-Structure-Only و Probe برای BID-only — v0.2.134

## 1) مسئله و راه‌حل
دادهٔ Dukascopy OHLC در این دریافت سمت BID است و ستون spread/Ask ندارد. Probe قبلی برای جلوگیری از ساخت Ask مصنوعی، M5/M15 فاقد spread را در حالت Quote-aware رد می‌کرد. در v0.2.134 یک حالت مستقل --market-structure-only اضافه شد؛ این حالت فقط برای تحلیل ساختار/Target است و هرگز خروجی قابل معامله تولید نمی‌کند.

## 2) تغییرات سورس
- SEWConfig.enableTradeAdvisor یک گزینهٔ داخلی C++ با پیش‌فرض true است.
- CEWElliottAnalysisEngine::Analyze فقط در حالت عادی Advisor را اجرا می‌کند. در analysis-only، trade خالی، waveIndex=-1 و note صریح suppression ثبت می‌شود. Search، Pivot Ledger، Root/Count، Hierarchy، Structural Validation، Target Builder، Registry و Reversal Zones تحلیلی باقی می‌مانند.
- Probe flag --market-structure-only این تنظیم را صریحاً غیرفعال می‌کند؛ هیچ Ask یا spread ساخته نمی‌شود و output با SUPPRESSED_BID_ONLY نشان داده می‌شود. جمع‌بندی نیز Trade available/valid را صفر نگه می‌دارد.
- بدون flag، ورودی M5/M15 فاقد spread همچنان رد می‌شود؛ Quote-aware حالت پیش‌فرض باقی مانده است.
- Probe تایم‌فریم‌های M5/M15/H1/H4/D1/MN1 با دقیقه‌های 5/15/60/240/1440/43200 را می‌پذیرد.
- Regression واقعی جدید روی Fixture روزانهٔ Dukascopy ثابت می‌کند خاموش‌کردن Trade Advisor خروجی ساختار و Target را حفظ می‌کند و Trade در دسترس نمی‌شود.

## 3) اجرای BID-only regression روی دادهٔ واقعی MT5 Broker
برای کنترل CLI و مرزهای ایمنی، دو ورودی ۱۶۰۰ کندلی واقعی MT5 Broker XAUUSD اجرا شدند. این فایل‌ها هنوز spread داشتند، اما flag به‌صورت اجباری روشن بود تا suppression کاملاً آزموده شود.

| TF | Pivots | Waves | Validated | Provisional | In-progress | Search/Validation | Targets | Trade |
|---|---:|---:|---:|---:|---:|---|---:|---|
| M15 | 746 | 91 | 2 | 89 | 1 | COMPLETE | 0 | SUPPRESSED |
| M5 | 756 | 132 | 4 | 128 | 1 | COMPLETE | 0 | SUPPRESSED |

maxSubTests=0 بود؛ budget stops صفر. لاگ‌ها در بستهٔ Evidence موجودند. این دو Probe، رفتار analysis-only را با دادهٔ واقعی Broker regression می‌کنند و نتیجهٔ Dukascopy نیستند.

## 4) Dataset pipeline شش‌ساله
در مخزن، Workflow زیر ایجاد شده است: .github/workflows/download-xauusd-dukascopy-history.yml

دامنهٔ پیش‌فرض: 2021-01-01 شامل تا 2026-12-23 غیرشامل، UTC، BID، تایم‌فریم‌های M5/M15/H1/H4/D1/MN1. Workflow پس از دانلود، validator را اجرا می‌کند تا ترتیب timestamp، محدودهٔ تاریخ، OHLC و تعداد ردیف‌ها کنترل شود؛ سپس برای هر timeframe فایل metadata، manifest.json و SHA256SUMS.txt می‌سازد و مجموعهٔ تأییدشده را commit می‌کند.

اولین Action run به‌علت فعال‌بودن npm cache بدون وجود lockfile در مخزن پیش از دانلود متوقف شد. تنظیم cache حذف شد و اجرای اصلاح‌شده با شناسهٔ 51301683940 در مرحلهٔ Download قرار گرفت. در لحظهٔ ثبت این گزارش هنوز نتیجهٔ Validate/Commit نرسیده بود؛ بنابراین وجود dataset کامل در GitHub ادعا نمی‌شود. پس از اتمام، manifest/hash و تمام شش فایل باید کنترل شوند، سپس long-history Probe اجرا می‌شود.

Validator در scripts/validate_dukascopy_ohlc.py metadata صریح BID-only/UTC می‌سازد. Slicer در scripts/slice_dukascopy_ohlc_utc.py برای پنجره‌های 1Y/2Y/3Y/5Y/6Y فقط ردیف‌های اصلی را verbatim برمی‌گزیند؛ هیچ synthetic bar، interpolation، gap-fill یا resampling ندارد. راهنمای اجرا: docs/DUKASCOPY_LONG_HISTORY_PROBE_GUIDE_FA.md.

## 5) حفاظت از مرز Feedها
- Dukascopy BID و MT5 Broker OHLC هرگز merge یا concatenate نمی‌شوند.
- Dukascopy برای Search/Validation/Root/MDF/Target study استفاده می‌شود.
- Ask/spread، RR اجرایی، Entry/Stop/TP قابل‌اجرا، EA order یا broker fill از BID-only نتیجه‌گیری نمی‌شود.
- برای parity دقیق و trade/order lifecycle فقط دادهٔ خام همان MT5 Broker با spread و timestamp سرور لازم است.
- در هر بازه، اگر MDF/analysis به timeout/resource limit برسد، وضعیت incomplete ثبت می‌شود؛ هیچ budget cap خاموش یا Elliott-rule weakening انجام نمی‌شود.

## 6) Build و Tests — v0.2.134
- GCC 14.2 Clean Release configure/build: PASS.
- ew_target_coverage_probe target: PASS.
- CTest: 3/3 PASS (ew_legacy_real_market_tests, ew_registry_abi_real_market_tests, ew_alternate_count_model_tests).
- Python validator/slicer py_compile: PASS.
- MQL delimiter/UTF-8 BOM scan: 28 files, zero issues.
- C ABI remains 0x00020008; C ABI record layout unchanged.
- source_reference/: 16/16 files byte-identical to v0.2.132.
- Closed three-profile Parity suite and Smoke test were not repeated.
- Windows/MSVC DLL build and MetaEditor compile were NOT RUN here. v0.2.132/0.2.133 compile confirmations do not transfer to v0.2.134. Because internal C++ engine source changed, a new Windows C++ DLL build is required; the Indicator from v0.2.133 also requires MetaEditor compile.

## 7) Chart review context
The latest user chart set elliottwaveanalyzer_charts_2612231308 was reviewed separately in docs/INDICATOR_CHART_REVIEW_20261223_1308_FA.md. Fourteen visible panels reported Search COMPLETE; M5 panel was OFF and was not inferred. No trade-ready Setup appeared. H3/H2 Wait-for-W2 behavior remains appropriate. User-marked H6 alternate, H1 impulse and M1 impulse hypotheses remain open for pivot/count trace; no screenshot-only rejection rule is guessed.

The package v0.2.134 includes the preceding v0.2.133 Wave-Fibonacci label fix: Wave labels show degree, RET/EXT, reference level and observed endpoint price; this price is not described as a forward projection.

## Additional real Dukascopy D1 fixture regression
The Probe CLI was also executed on the repository's existing real XAUUSD D1 Dukascopy fixture (82 observed candles). Result: Search COMPLETE, success=1, time basis UTC_EPOCH_SECONDS, no spread/Ask, Trade Advisor suppressed, aggregate tradeAvailable=0 and tradeValid=0. This verifies D1 timeframe parsing and UTC-seconds handling; it is not the six-year full-history result.


## Correction: Dukascopy data publication is withheld
The previously described automated downloader was removed from the public repository after reviewing the official Dukascopy Terms of Use. Those terms restrict automated collection without prior express written consent and limit the material to personal, non-commercial use; redistribution/transfer/publication is restricted without prior written consent. Accordingly:
- the GitHub Actions downloader workflow has been deleted from main;
- no raw Dukascopy CSV or public artifact is published;
- the dataset folder README and manifest.json are a WITHHELD/NOT_PUBLISHED notice only, not a data manifest;
- an already-running Action may finish its download/validation in an ephemeral runner, but its main-branch rebase will encounter the NOT_PUBLISHED manifest path and must not push the raw CSVs; final Action status is still to be checked;
- the validator/window slicer/matrix runner are local-file tools only and do not fetch data.
Official terms: https://www.dukascopy.com/swiss/english/legal-pages/terms-of-use/

For reusable multi-year broker-specific testing, the repository now includes `tools/Export-Broker-XAUUSD-M5-M15_5Y_v1.10.mq5`, which exports the user's own MT5 broker BID OHLC plus historical spread and timestamps without synthetic bars or gap filling. The user must run it locally and share the produced files through a private channel only if their broker's terms permit.
