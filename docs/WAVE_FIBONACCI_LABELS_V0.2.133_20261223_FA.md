# اصلاح نمایش Fibonacci در Wave labels — v0.2.133

## مسئله
در چارت‌های v0.2.132، سطوح متعلق به Target objects قیمت دقیق و اطلاعات Degree/RET/EXT می‌گرفتند؛ اما برچسب‌های وابسته به خود Wave هنوز درصدهای کوتاه مانند `WC 23.6% retrace` را نمایش می‌دادند. ممیزی سورس نشان داد این دو مسیر مجزا هستند: `DrawTargets()` در برابر `ShortFib(EW_AnalysisWave)` که از `DrawWaves()` فراخوانی می‌شود.

## پیاده‌سازی
در v0.2.133 فقط تابع MQL5 `ShortFib()` و Tooltip موج به‌روزرسانی شد. اطلاعات استفاده‌شده همگی از رکورد C ABI موجود هستند:
- `degree`: درجهٔ موج؛
- `fib_type`: RET یا EXT؛
- `fib_level`: نزدیک‌ترین سطح Fibonacci انتخاب‌شده توسط C++؛
- `fib_ratio`: نسبت اندازه‌گیری‌شدهٔ واقعی؛
- `end_price`: قیمت Pivot انتهایی موج؛
- `EW_ANALYSIS_WAVE_F_FIB_MATCHED`: وضعیت انطباق با tolerance.
برچسب فشرده شامل Degree، RET/EXT، سطح مرجع و قیمت مشاهده‌شدهٔ انتهای موج است. در حالت unmatched، علامت approximate اضافه می‌شود و نسبت واقعی نیز درج می‌گردد. Tooltip نیز endpoint، نسبت واقعی، سطح انتخاب‌شده و وضعیت match را بیان می‌کند.

نمونه‌ها:
- `D1 RET 38.2% @3610.34`
- `~D2 EXT 161.8% @3740.12 (ratio 154.6%)`

قیمت بعد از `@` قیمت مشاهده‌شده در انتهای همان Wave است، نه یک هدف آینده یا سفارش. سطوح Target/Projection همچنان از مسیر مجزای Target Builder و `DrawTargets()` رسم می‌شوند.

## عدم تغییر قواعد
هیچ محاسبهٔ Fibonacci، tolerance، search، validation، root/count selection، Target Builder، actual-price acceptance، Trade Advisor، EA یا ABI تغییر نکرده است. فقط نمایش MQL5 اصلاح شده است. C ABI همچنان `0x00020008`.

## آزمون
- GCC Release build: PASS (C++ sourceها نسبت به v0.2.132 ثابت‌اند).
- CTest: 3/3 PASS.
- MQL lexical/delimiter/BOM scan: 28 فایل، بدون مشکل.
- `source_reference/`: 16 فایل باقی‌مانده و byte-identical.
- MetaEditor compile و نمایش زندهٔ این MQL5 تغییر در محیط حاضر قابل اجرا نیست؛ باید در MT5 کاربر کامپایل شود.

## پذیرش
این نسخه اصلاح سورس را دارد ولی نمایش نهایی برچسب‌ها تا کامپایل MetaEditor و اجرای ترمینال تأییدشده محسوب نمی‌شود. هیچ معامله‌ای از این تغییر ایجاد یا مجاز نشده است.
