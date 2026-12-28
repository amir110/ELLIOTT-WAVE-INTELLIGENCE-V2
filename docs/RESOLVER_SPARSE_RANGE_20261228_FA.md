# Resolver sparse-range query optimization — ۲۸ دسامبر ۲۰۲۶

## تغییر
در `CEWSubResolver::Resolve`، محاسبهٔ MaxHigh و MinLow برای بازهٔ والد قبلاً با پیمایش تک‌تک کندل‌های `[startBar,endBar]` انجام می‌شد. این Patch همان بازهٔ inclusive را از `CEWRangeExtremaIndex` (Sparse Table مشترک Analyze) می‌خواند؛ اگر index آماده یا به‌اندازهٔ کافی بزرگ نباشد، مسیر اسکن خطی قبلی بدون تغییر اجرا می‌شود. هیچ threshold، قانون Elliott، Pivot، Candidate، Degree، Validation یا ترتیب جست‌وجو تغییر نکرده است.

## Build و تست
- زنجیرهٔ مبنا: v0.2.139 + شش Patch پذیرفته‌شده + High-first + revision-aware Child Merge cache؛ این Patch فقط تغییر Resolver را اضافه می‌کند.
- Release build: تمام targetهای پیکربندی‌شده 11/11 PASS؛ `ew_target_coverage_probe` و Foundation target نیز ساخته شدند.
- CTest: 6/6 PASS؛ Foundation: PASS؛ Patch dry-run روی baseline دارای revision-aware merge cache: PASS.
- Probe binary SHA-256=`8e8f13560b7639f86e859b4f9d1e24c351035f13f866ad6fcab4430b7c8bd8f0`.
- Patch SHA-256=`0a8d1fc9d5d42214170a4c240c09242132966f841da6ab4a6a364a59d1f151a3`.

## Replay تأییدی 12M
- همان ورودی 29,429 کندلی؛ SHA-256=`2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`.
- مدت اجرا=526.599s؛ Exit=0؛ `PROBE_COMPLETE`؛ Search/Validation کامل؛ `incomplete=0`.
- Raw log SHA-256=`6cb00546ede32027c5a5e14159a90ed62ee8c30bf26b67db6be77ed10da0062c`، 735,824 بایت/1,978 خط؛ دقیقاً byte-identical با baseline revision-aware merge cache.
- Engine payload=1,975 خط؛ SHA-256=`fa0d267910db49e90ff0d95858839a7f84d71c79e7c3d88e80e2cd32ff6ff49b`.
- زمان 526.599s از اجرای منفرد قبلی 504.150s بیشتر است؛ چون اجرای paired کنترل‌شده نداریم، نه regression قطعی و نه بهبود performance پذیرفته نمی‌شود. نتیجهٔ قابل اتکا در این مرحله exact-output preservation است.

## وضعیت 24M
- Replay روی همان 52,982 کندل canonical و Snapshot ثابت در حال اجراست؛ باینری فوق با hash بالا استفاده می‌شود.
- تا زمان این گزارش هنوز نتیجهٔ 24M صادر نشده است؛ هیچ پذیرش ساختاری از پیش ادعا نمی‌شود.

## تصمیم
Patch در مسیر پژوهشی حفظ می‌شود چون محاسبهٔ range را با index دقیق و fallback قبلی انجام می‌دهد و خروجی کامل 12M byte-identical است. Performance acceptance منوط به benchmark کنترل‌شده و نتیجهٔ 24M است. هیچ promotion به Production یا Release انجام نشده است.


## نتیجهٔ Replay دوازده‌ماههٔ کامل
- اجرای 24M با Probe binary SHA-256=`8e8f13560b7639f86e859b4f9d1e24c351035f13f866ad6fcab4430b7c8bd8f0` و ورودی canonical 52,982 کندلی انجام شد.
- مدت اجرا=900.164s؛ Exit=124؛ Timeout سقف 900 ثانیه؛ CPU در نمونه‌های انتهایی نزدیک 99.8% و بیشینهٔ RSS مشاهده‌شده حدود 140,416 KB.
- هیچ `SNAPSHOT`، `ENGINE_SUMMARY` یا `PROBE_COMPLETE` صادر نشد. لاگ خام 99 بایت/1 خط؛ SHA-256=`1511e276053892ddf4c9b8b218e546637cad6a84931d1bb7b7d9fcbe38e07df0`.
- وضعیت `INCOMPLETE_TIMEOUT` است، نه structural rejection. Range Index در 12M خروجی را حفظ کرد اما با این 24M replay هنوز پذیرش زمان/مقیاس را نگرفته است.
- اجرای عین همین Binary تکرار نشود؛ گام بعد Profile تازه روی همین نسخه، سپس انتخاب hotspot بعدی.
