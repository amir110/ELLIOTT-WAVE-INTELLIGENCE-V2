# بستهٔ Trace محدود G6:W1 — بررسی Candidate جایگزین Leading Diagonal

## هدف

این آزمون فقط یک سؤال را پاسخ می‌دهد: در درخواست اصلی Root برای G6:W1 در بازهٔ bars 52125–52614، آیا Resolver علاوه بر Candidate منتخب Impulse، یک Candidate جایگزین Leading Diagonal را نیز نگه داشته است؟ اگر نگه داشته، وضعیت ساختاری و per-leg آن چیست؟

این آزمون Full 24M نیست، Top-level discovery را دوباره اجرا نمی‌کند، ماتریس Lookback نیست و هیچ Rule/Threshold/Policy/Root ranking/ABI/Release را تغییر نمی‌دهد.

## ورودی‌های پین‌شده

- HF M15 24M CSV: Inputs/XAUUSD_M15_24M.csv
  - SHA-256: 2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff
  - 52,982 bars؛ دادهٔ واقعی HF، بدون synthetic/gap-fill.
- Full Return Pivot Ledger source: Inputs/full_24m_probe.log
  - SHA-256: 6889d5c5899ff2e7ba1f80a1feab8a38b6a6dcd2daec5c2f3fd6440605037b95
  - فقط برای بارگذاری Pivotهای تأییدشده و metadata کالیبراسیون استفاده می‌شود؛ خود Full دوباره اجرا نمی‌شود.

هر دو ورودی داخل همین ZIP هستند؛ دانلود شبکه‌ای در زمان آزمون لازم نیست.

## تغییر تشخیصی

patches/FOCUSED_ALTERNATE_CANDIDATE_TRACE_20261230.patch فقط در Trace پژوهشی، فهرست resolved.alternateCandidates موجود را چاپ می‌کند: kind, diag, patternBit, structureValidated, reasonMask, scaleIndex, modeIndex, metric، Pivot bars و per-leg flags.

Patch در Source/src/ew_analysis_engine.cpp همین بسته از قبل Apply شده است. Patch جداگانه نگهداری شده تا تغییر قابل‌ممیزی باشد. این خروجی هیچ داده‌ای را به cache، ranking یا selection تزریق نمی‌کند.

## پیش‌نیاز

- WSL Ubuntu 24.04 یا Linux x86-64
- CMake، GNU C++ compiler و Python 3
- فضای خالی برای Build پژوهشی

Source snapshot داخلی شامل زنجیرهٔ پژوهشی post-Patch-11، per-leg diagnostics، Trace17 Enumerator counters و تست Root-detail fixture است. آن را با Source خام v0.2.139 جایگزین نکنید؛ برای این Trace از پوشهٔ Source همین بسته استفاده کنید.

## اجرای آزمون

ZIP را در WSL استخراج کنید؛ نام/مسیر پیشنهادی بدون فاصله:

$HOME/ewi_g6_w1_alt_trace_kit

سپس:

```bash
cd "$HOME/ewi_g6_w1_alt_trace_kit"
chmod +x scripts/Run-G6-W1-Alternate-Trace.sh
./scripts/Run-G6-W1-Alternate-Trace.sh
```

اسکریپت:
1. SHA-256 هر دو ورودی را کنترل می‌کند؛
2. فقط target کتابخانهٔ ew_v17014_domain را در Release می‌سازد؛
3. ابزار Focused Trace موجود در بسته را به کتابخانه لینک می‌کند؛
4. همان درخواست‌های G3/G5/G6 را COLD_REPLAY می‌کند و خطوط candidateهای جایگزین را هم چاپ می‌کند؛
5. خروجی مشخص G6:W1 را تحلیل می‌کند.

Build و replay محدود هستند؛ Full 24M یا CTest کامل در این اسکریپت وجود ندارد. این بسته هیچ نیازی به DLL، MetaEditor، MT5 یا Parity ندارد.

## خروجی مورد انتظار

در Results/g6_w1_alternate_trace.log باید این گروه دیده شود:

TRACE_GROUP=G6_IN_PROGRESS_IMPULSE_W1

برای درخواست دقیق role=IMPULSE_1, startBar=52125, endBar=52614:
- یک FOCUSED_RESOLVED_COUNT برای Winner وجود خواهد داشت؛
- صفر یا چند FOCUSED_ALTERNATE_COUNT ممکن است وجود داشته باشد؛
- برای هر Alternate، diag=1 و patternBit=2 نشان‌دهندهٔ Leading Diagonal است؛
- structureValidated=1 و validationReasonMask=0 شرط معتبر بودن ساختار فرزند همان Alternate است؛
- اگر per-legها چاپ شده باشند، پنج جزء باید checked و validated باشند.

Results/g6_w1_alternate_summary.txt یکی از این یافته‌ها را ثبت می‌کند:
- VALIDATED_LEADING_DIAGONAL_ALTERNATE_RETAINED: یک Leading Diagonal معتبر در فهرست alternateهای نگه‌داشته‌شده پیدا شده؛ این خودکار Root را PASS نمی‌کند و باید در مرحلهٔ Root reselection/lineage ارزیابی شود.
- LEADING_DIAGONAL_ALTERNATE_RETAINED_BUT_UNRESOLVED: کاندید هست اما child validation آن کامل نیست.
- NO_LEADING_DIAGONAL_IN_RETAINED_ALTERNATES: هیچ Leading Diagonal در alternateهای retained چاپ نشده؛ این اثبات Exhaustive نبودن Candidate در کل جست‌وجو نیست، چون Resolver فقط alternateهای ساختاریِ نگه‌داشته‌شده (best/second per scale/mode) را صادر می‌کند.

## معیار فنی PASS/FAIL

- Technical PASS: Hash ورودی‌ها صحیح، Release library build موفق، ابزار اجرا شود، TRACE_GROUP=G6_IN_PROGRESS_IMPULSE_W1 و Winner درخواست دقیق 52125–52614 در خروجی حاضر باشند و Summary ساخته شود.
- Technical FAIL: Hash mismatch، CMake build/link fail، ورودی Pivot قابل‌خواندن نباشد، یا درخواست دقیق G6:W1 در log حاضر نباشد.
- Structural finding توسط اسکریپت به یکی از سه حالت بالا طبقه‌بندی می‌شود؛ نتیجهٔ structural finding با Technical PASS/FAIL یکی نیست.

فایل‌هایی که باید پس از اجرا برگردانده شوند:
- Results/g6_w1_alternate_trace.log
- Results/g6_w1_alternate_summary.txt
- Results/RESULTS.sha256

فقط همین آزمون مشخص را اجرا کنید؛ Full 24M، Profile 120s، ماتریس یا آزمون دیگری لازم نیست.
