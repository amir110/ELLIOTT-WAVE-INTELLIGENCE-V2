# نتیجهٔ Trace جایگزین‌های G6:W1 — ۳۱ دسامبر ۲۰۲۶

## هدف
بررسی اینکه آیا Resolver برای Root segment موسوم به G6:W1، در بازهٔ bar 52125 تا 52614، یک Leading Diagonal جایگزین را در `resolved.alternateCandidates` نگه داشته است یا خیر. این آزمون فقط reporting/diagnostic است و هیچ قاعده یا خروجی Production را تغییر نمی‌دهد.

## نتیجهٔ اجرایی
- Trace: `PASS_TRACE_COMPLETED`
- Winner count: 1
- Retained alternate rows: 2
- Leading Diagonal retained: 0
- Validated Leading Diagonal retained: 0

هر دو alternate نگهداری‌شده Impulse هستند و هر دو همان Pivot sequence را دارند:
`52125, 52210, 52239, 52397, 52544, 52614`.
تفاوت آن‌ها فقط scaleIndex=1 و scaleIndex=2 است؛ بنابراین دو هندسهٔ مستقل نیستند.

## وضعیت Winner و زیرموج‌ها
Winner یک Impulse شش‌نقطه‌ای است، اما `structureValidated=0` و reason=`NO_CANDIDATE`.
- Wave1 endpoint 52210: `NO_CANDIDATE`
- Wave2 endpoint 52239: `NO_CANDIDATE`
- Wave3 endpoint 52397: `NO_CANDIDATE`
- Wave4 endpoint 52544: معتبر
- Wave5 endpoint 52614: `NO_CANDIDATE`

## Policy
برای درخواست G6:W1 در Trace، `modeMask=1`, `patternMask=3`, `allowDiagonal=1` ثبت شده است. این یعنی policy مربوط به Impulse Wave1، Impulse و Leading Diagonal را مجاز می‌داند. نبود Leading Diagonal در دو alternate نگهداری‌شده، به‌تنهایی مشخص نمی‌کند که چنین candidateای اصلاً ساخته نشده، در اعتبارسنجی هندسی رد شده، یا در مرحلهٔ انتخاب/نگهداری کنار گذاشته شده است.

شمارنده‌های `IMPULSE_ENUM_STATS` صرفاً مسیر Impulse را توصیف می‌کنند؛ از آن‌ها نباید نبود کامل جست‌وجوی Diagonal را استنتاج کرد.

## مرز نتیجه
این خروجی فقط ثابت می‌کند که در `resolved.alternateCandidates` این replay، Leading Diagonal ثبت نشده است. **این نتیجه اثبات exhaustive نبودن Leading Diagonal در کل فضای جست‌وجو نیست.** همچنین هیچ تغییری در Root انتخاب‌شده، Count Lineage یا ساختار ایجاد نمی‌کند.

## Hashهای خروجی
- Trace log SHA-256: `ccd404cdb961ddcb2b6fac50c4635235e6398dbc72854f8b044a175a32c2ba87`
- Summary SHA-256: `922619aa2f6806b590982d0f49dbb9b2f842f29bc62f7aa190726c2a2d551e3b`

## گام بعدی
یک trace محدود دیگر، بدون تغییر semantics، باید مسیر واقعی تولید و اعتبارسنجی Diagonal را برای G6:W1 دنبال کند:
1. تعیین محل دقیق ورود candidateهای Diagonal به search/validator.
2. ثبت invocation، diagonalMode و Pivot bars هر candidate.
3. ثبت نتیجهٔ آزمون هندسی Diagonal و نتیجهٔ اعتبارسنجی پنج زیرموج.
4. مشخص‌کردن مرحله‌ای که candidate حذف می‌شود یا به Resolver alternate list نمی‌رسد.

تا قبل از این trace، هیچ تغییر threshold، policy، rule، pivot یا ساختار مجاز نیست.

## وضعیت کلی پروژه
Root هنوز 20 completed، 13 validated و 7 unresolved است. Count Lineage acceptance باز است. Two-context gate، Full 24M، Parity و MT5 gate در این مرحله اجرا نشده‌اند. Release رسمی v0.2.139 / ABI 0x00020009 بدون تغییر باقی مانده است.


## کشف تکمیلی در بررسی Source — ۳۱ دسامبر ۲۰۲۶

در بررسی مسیر instrumentation مشخص شد که Engine از قبل callback مستقلی به نام `diagonalEntryTrace` دارد. این callback در `ew_count_offer.cpp` درست پیش از فراخوانی `DiagonalValid()` برای هر Count با `kind==1 && diag==true` اجرا می‌شود و رکوردهای آن در فیلد جداگانهٔ `diagonalEntryTrace` نگهداری می‌شوند؛ این رکوردها عضو `traceLines` نیستند.

Runner فعلی `Trace/ew_focused_root_trace.cpp` فقط `r3.traceLines`، `r5.traceLines` و `r6.traceLines` را چاپ می‌کند و فیلد `r6.diagonalEntryTrace` را چاپ نمی‌کند. بنابراین نبودن رکورد `DIAGONAL_ENTRY` در فایل لاگ قبلی، **شاهدی بر اجرا نشدن Diagonal path نیست**؛ آن کانال در runner فعلی اصلاً صادر نشده است.

### اصلاح گام بعدی
اولین اصلاح باید صرفاً در ابزار Trace باشد: چاپ `r6.diagonalEntryTrace` و شمارندهٔ dropped آن، همراه با فیلتر/گروه‌بندی بازهٔ bars 52125–52614. سپس همان replay محدود یک بار اجرا شود. فقط اگر این کانال نشان دهد Diagonal candidate وارد `DiagonalValid()` شده، مرحلهٔ بعد بررسی نتیجهٔ هندسی و per-leg آن است. هیچ instrumentation جدید در Engine یا تغییر semantics فعلاً لازم نیست.
