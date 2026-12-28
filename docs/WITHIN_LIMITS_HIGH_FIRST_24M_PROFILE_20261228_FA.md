# Profiling تازهٔ High-first روی ورودی واقعی 24M — ۲۸ دسامبر ۲۰۲۶

## هدف و روش
پس از Timeout اجرای 24M، همان Binary با High-first `WithinLimits` در یک Build تشخیصی جداگانه با GCC `-pg` پروفایل شد. فقط harness ابزار Probe به‌طور موقت یک handler برای `SIGUSR1` داشت تا خروج تمیز و نوشتن gmon ممکن شود؛ فایل اصلی `tools/ew_target_coverage_probe.cpp` پس از ساخت به نسخهٔ ذخیره‌شده بازگردانده شد و Hash فایل بازگردانده‌شده با نسخهٔ پشتیبان یکسان است. هیچ تغییر Production یا قانون Elliott در این مرحله اعمال نشد.

- ورودی: 52,982 کندل M15؛ SHA-256=`2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`.
- تنظیمات: LEGACY / 90D / Parent-scoped Child / minSwingBars=2.5 / تمام caps صفر / market-structure-only.
- Sample wall time: حدود 73.079s؛ خروج کنترل‌شده با SIGUSR1. gprof حدود 16.41s نمونهٔ CPU را گزارش کرد؛ درصدها فقط برای اولویت‌بندی hotspotها هستند و معیار زمان واقعی کل اجرا نیستند.
- Profile binary SHA-256=`0ef86801b1d2648919045632a7b7b4b0452bec642e1f1068cd3da55784db28bb`.
- `gmon.out` SHA-256=`481b5ff72f7b490f4b08998f4c8c872d8ebcbf5e4a2d9af35dc021060360516a`.
- gprof text SHA-256=`ef64ff99d6d0a171b7d7f3ac61270bedf48f745cd09cb97e289cb382d03f792a`.
- gprof report size=462,278 bytes. خلاصهٔ Flat Profile در evidence companion ثبت شده است.

## Hotspotهای غالب در Sample

| تابع | سهم Self | تعداد فراخوانی |
|---|---:|---:|
| `CEWImpulseSearch::ImpulseFromW1` | 8.47% | 4,382,302 |
| `CEWSubResolver::Resolve` | 8.29% | 707,576 |
| `CEWElliottAnalysisEngine::MergeSwingLedger` | 7.98% | 1,838,142 |
| `CEWPatternSearch::FindFiveLeg` | 6.40% | 1,033,613 |
| `CEWElliottAnalysisEngine::BuildSubSwings` | 5.79% | 1,838,142 |
| `CEWCountEvaluator::LegsConsistent` | 5.73% | 23,489,877 |
| `EWFib_Pick` | 3.53% | 102,801,631 |
| `CEWCountEvaluator::Quality` | 3.35% | 15,122,620 |
| `CEWImpulseSearch::FinishImpulse` | 2.68% | 27,781,293 |
| `ResolveCachePivotFingerprint` | 2.56% | 2,947,244 |
| `CEWRangeExtremaIndex::WithinLimits` | 1.65% | 68,760,741 |
| `EWFib_Dev` | 1.58% | 458,411,839 |
| `CEWPivotLedger::FindIndexTimeSide` | 1.52% | 70,805,666 |

## مشاهدهٔ مهم در Child cache و Merge
`BuildSubSwings` در Sample تعداد 1,838,142 بار فراخوانی شد، اما مسیر واقعی `EWBuildCausalLegacySwings` فقط 7,923 بار اجرا شد؛ یعنی تقریباً تمام درخواست‌ها از cache پاسخ گرفتند. بااین‌حال تابع در cache hit، `cached->second` را به‌صورت `std::vector` با مقدار برمی‌گرداند و پس از آن `MergeSwingLedger` نیز تقریباً به همان تعداد اجرا می‌شود. این مسیر یک هدف محتمل برای کاهش کپی/merge تکراری است، اما حذف Merge فقط وقتی مجاز خواهد بود که عدم نیاز به به‌روزرسانی Pivot Ledger در همهٔ حالت‌های تغییر revision، confirmation و calibration اثبات شود.

## تصمیم فنی بعدی
1. مسیر `BuildSubSwings -> MergeSwingLedger` و semantics تغییرات Pivot Ledger بررسی شود؛ ابتدا یک طراحی cache/merge idempotent با کلید و revision محدوده‌ای پیشنهاد شود، بدون skip کردن merge بر اساس فرض.
2. هم‌زمان `EWFib_Pick`/`EWFib_Dev` و شمار بالای فراخوانی‌های آن‌ها بررسی شود؛ هر تغییر عددی فقط با exact-output gate پذیرفته شود.
3. `ImpulseFromW1`، `FindFiveLeg` و `LegsConsistent` از نظر محاسبات تکراری و امکان reuse محلی بررسی شوند؛ هیچ candidate/anchor/degrees cap و هیچ pruning ساختاری جدید مجاز نیست.
4. تنها یک تغییر محدود در هر مرحله؛ Release build، CTest/Foundation و exact-output روی همان 12M پیش از اجرای مجدد 24M.

این Profile به‌تنهایی بهینه‌سازی یا پذیرش ساختاری محسوب نمی‌شود. نتیجهٔ High-first 24M همچنان `INCOMPLETE_TIMEOUT` است؛ Root/Count و Window acceptance باز هستند.
