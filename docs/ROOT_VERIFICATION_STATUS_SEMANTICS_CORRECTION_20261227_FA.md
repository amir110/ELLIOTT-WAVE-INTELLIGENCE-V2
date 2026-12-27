# تصحیح معنای Root verification و شمارنده‌های Refinement — ۲۷ دسامبر ۲۰۲۶

بازبینی مستقیم `src/ew_analysis_engine.cpp` نشان داد که `ATTEMPT_RESULT_NOT_SELECTED` نباید به معنی «نبودن Root منتخب اولیه» گزارش شود. در مسیر موتور، `best` از جست‌وجوی Root انتخاب شده و سپس یک فراخوانی دوم برای Root refinement انجام می‌شود. Status فوق یعنی نتیجهٔ فراخوانی دوم به دلیل بهتر نبودن Validation (یا امتیاز در حالت Validation برابر) جای Root قبلی را نگرفته است.

در تحلیل خروجی باید این شمارنده‌ها جدا بمانند:
- `rootRefinementCompletedLegs/rootRefinementValidatedLegs`: Legهای زنجیرهٔ تلاش اصلاحی.
- `selectedRootCompletedLegs/selectedRootValidatedLegs`: Legهای Root باقی‌مانده در خروجی نهایی.

پس گزارش «Root refinement انتخاب نشد» دقیق است؛ ولی گزارش «Root اولیه وجود ندارد» دقیق نیست. با این حال، Root/Context Stability فقط وقتی قابل پذیرش است که Legهای Root باقی‌مانده کامل اعتبارسنجی شوند و Fingerprint معتبر و پایدار باشد. گزارش اجرایی شاخهٔ پژوهشی نیز با این تفسیر اصلاح شد.
