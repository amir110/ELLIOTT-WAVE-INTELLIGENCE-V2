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


## تکمیل بررسی کانال Diagonal — ۳۱ دسامبر ۲۰۲۶

اصلاح توضیح قبلی: callback و vector مستقل در Engine وجود داشتند، اما `SEWFocusedValidationTraceResult` فیلد عمومی برای برگرداندن آن‌ها نداشت. بنابراین فقط افزودن print به Runner کافی نبود. در درخت پژوهشی، دو فیلد diagnostic-only به نتیجهٔ Focused Trace اضافه شد و در انتهای `TraceFocusedParent` از state داخلی Engine کپی شدند. این تغییر در ABI/Production قرار نگرفته است.

پس از Build هدف `ew_v17014_domain` با موفقیت و اجرای مجدد همان Focused Replay:
- `r6.diagonalEntryTrace` شامل 217 رکورد از کل سه گروه G3/G5/G6 بود؛ dropped=0.
- هیچ رکوردی به G6:W1 مربوط نبود: outer interval 52125–52614، exact bars 52125..52614 و حتی outer start/end markers هرکدام 0 match.
- در سه scale مربوط به G6:W1، Impulse Enumerator ثبت کرده است: wave4Candidates برابر 4، 6 و 6؛ wave4OverlapRejects=0؛ wave5Candidates=0؛ finishAccepted برابر 4، 6 و 6.
- در Source، `n4.diag = overlap` است و `DiagonalValid()` فقط برای Countهای kind=1 و diag=true فراخوانی می‌شود. پس DIAGONAL_ENTRY فقط زمانی ثبت می‌شود که یک Count دارای W4 overlap تا مرحلهٔ Offer برسد. نبود رکورد G6:W1 نشان می‌دهد هیچ Count دیagonal به Offer/DiagonalValid نرسیده؛ اما هنوز مشخص نمی‌کند آیا هیچ W4 overlap candidate شکل نگرفته یا مسیرهای overlap قبل از Offer به‌علت نداشتن W5 قابل‌قبول پایان یافته‌اند.

### گام بعدی محدود
یک شمارندهٔ صرفاً تشخیصی در Impulse Enumerator برای تعداد W4های overlapدارِ پذیرفته‌شده بعد از شرط‌های W4 و پیش از جست‌وجوی W5 اضافه شود؛ در کنار آن، تعداد W4 overlapهایی که به‌علت نبود/عدم پذیرش W5 به Offer نمی‌رسند تفکیک شود. فقط G6:W1 و سه Scale گزارش شوند. هیچ قانون یا تصمیم ساختاری تغییر نکند.


## علت دقیق رد پنج Diagonal Offer — ۳۱ دسامبر ۲۰۲۶

برای تفکیک precheck، diagnostic-only output به LegsConsistent اضافه شد تا شمارهٔ اولین زیرموج ناسازگار را برگرداند. Build در پیکربندی Debug برای هدف ew_v17014_domain موفق شد؛ Focused Replay با همان CSV و Full Pivot Ledger مجدداً اجرا شد.

پنج Diagonal Offer برای G6:W1 پیدا شد؛ هر پنج مورد: indicesValid=1، fixedEndOk=1، completeOk=1، legsConsistent=0، firstFailingLeg=5 و offerReturned=0.

دو توالی Pivot یکتا در پنج Offer دیده شد:
1. 52125,52288,52294,52397,52421,52614 (در Scaleهای 0،1،2)
2. 52125,52288,52294,52397,52524,52614 (در Scaleهای 1،2)

### بازبینی OHLC واقعی برای Wave5

CSV canonical واقعی XAUUSD M15 با SHA-256=2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff بررسی شد. Wave5 در هر دو توالی باید از Low پیوت W4 به High bar 52614 صعود کند؛ اما در میانهٔ این leg، bar 52544 (2026-05-11 05:45 UTC) دارای Low=4647.825 است که پایین‌تر از مبدأ Wave5 در هر دو توالی است.

| توالی | W5 start low | حد پایین مجاز LegsConsistent | Low واقعی در W5 |
|---|---:|---:|---:|
| W4=bar 52421 | 4675.648 | 4670.8481 | 4647.825 |
| W4=bar 52524 | 4670.125 | 4665.1102 | 4647.825 |

بنابراین در هر دو توالی، Low کندل 52544 به‌ترتیب 23.023 و 17.285 واحد از حد پایین مجاز عبور می‌کند. این نقض مربوط به leg شمارهٔ 5 است و با منطق فعلی کنترل محدودهٔ قیمت، ردشدن این دو Diagonal candidate را توضیح می‌دهد. این نتیجه نشانهٔ خطای LegsConsistent نیست؛ برای این توالی‌های خاص، ردشدن به‌دلیل دادهٔ OHLC واقعی با هندسهٔ فرضی W5 سازگار است.

### جمع‌بندی تشخیصی
- Diagonal path فعال بوده و پنج Diagonal candidate به Offer رسیده‌اند.
- هر پنج قبل از ورود به DiagonalValid در precheck عمومی LegsConsistent رد شده‌اند؛ دلیل مشترک، Wave5 و شکست محدودهٔ قیمتی آن است.
- بنابراین نبود Leading Diagonal در retained alternates برای این پنج candidate توضیح داده شد. هنوز ادعای exhaustive دربارهٔ تمام فضای جست‌وجو مطرح نیست و Count Lineage همچنان OPEN است.
- Patch فقط ابزار تشخیصی است: research_artifacts/G6_W1_DIAGONAL_PATH_DIAGNOSTICS_20261231.patch، SHA-256=6a96966fedb23e5882f588961b9915887445ccf7f9617e4960eb373628bcb5b6. Dry-run با fuzz=0 و byte-identical round-trip=PASS.
- لاگ تکمیلی: SHA-256=848028c136ffab0706de2c212f102ff4568a11b1a638f42651ccdaca19ae9f3f.
- Release/ABI و قوانین Elliott تغییر نکردند؛ CTest، Parity، MT5 و Full 24M اجرا نشده‌اند.
