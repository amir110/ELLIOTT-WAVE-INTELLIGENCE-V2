# ماتریس فرضیه‌های محدود و per-leg برای هفت Slot باز Root — ۳۰ دسامبر ۲۰۲۶

## هدف و حدود

این سند فقط وضعیت شواهد موجود را برای هفت slot unresolved ثبت می‌کند و مشخص می‌کند چه فرضیه‌هایی قبلاً آزموده شده‌اند و کدام بخش هنوز آزمون مستقل لازم دارد. هیچ Full 24M، ماتریس Lookback، Build، یا تغییر Rule در این گام انجام نشده است.

منابع:
- Full Return log SHA-256: `6889d5c5899ff2e7ba1f80a1feab8a38b6a6dcd2daec5c2f3fd6440605037b95`
- Canonical HF M15 24M SHA-256: `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`
- Trace17 SHA-256: `49a2eda77bdbfd6d0679666208112a2d17210a70db224d9399fc4f6f51cc4269`
- Focused replayها COLD_REPLAY هستند؛ reasonهای آن‌ها عین Cache/ReasonMask تاریخی selected Root نیستند.

## ماتریس slotها

| Slot | Segment | Hypothesisهای مجاز | شواهد فعلی | خلأ مشخص |
|---:|---|---|---|---|
| 8 | G3:A 43953–44189 | corrective three (simple zigzag/flat) | Candidate چهارنقطه‌ای موجود؛ جزء داخلی اول SHORT، دوم NO_CANDIDATE، سوم معتبر. پنجرهٔ 6 کندلی اول زیر minParentBars=12 است؛ جزء 18 کندلی دوم در هر سه Scale تنها 2 Swing داشته و تمام Modeهای مجاز no-match داده‌اند. | در سطح فعلی شواهدی برای candidate child جایگزین با endpoint ثابت وجود ندارد. فقط اگر Pivot/Swing جایگزینِ تأییدشده در همین segment و در Scale مجاز کشف شود ارزش بررسی مجدد دارد؛ پایین‌آوردن min bars پاسخ قابل‌قبول نیست. |
| 10 | G3:C 45993–46205 | corrective three (simple zigzag/flat) | Candidate چهارنقطه‌ای موجود؛ جزء اول 6 کندلی SHORT؛ دو جزء بعدی معتبر. | بازهٔ نخست فقط 6 کندل است؛ Candidate جایگزین با pivot آغازین دیرتر، endpoint و پوشش کل C را از دست می‌دهد. به‌عنوان Root leg کامل PASS نمی‌شود. |
| 12 | G3:E 46871–47237 | corrective three؛ E علاوه بر آن می‌تواند nested triangle باشد، اگر option فعال باشد | هر سه child در Candidate چهارنقطه‌ای معتبرند؛ A3-only / Variant2، ratio2=0.726885، patternBit=0 و POLICY_REVIEW. | مشخص شود آیا Candidate دیگری با classification مجاز Zigzag/Flat/Triangle در همان endpoint وجود دارد. نسبت Flat 90% یا pattern policy بدون آزمون ساختاری مستقل تغییر نکند. |
| 16 | G5:A 51101–51840 | Correction A در حالت unclassified: motive five (Impulse/LeadingDiag) یا corrective three | Leading Diagonal کامل: components 1–4 در نقش‌های اجباری Candidate معتبر ندارند؛ component5 معتبر. Corrective-3 جایگزین در endpoint واقعی، child میانی 51527–51565 no-match. دو Candidate تا 51741 معتبرند اما کوتاه‌اند و endpoint را نمی‌پوشانند. | در حال حاضر hypothesis کاملِ child-valid برای endpoint=51840 نداریم. Candidate کوتاه‌تر یا ABC جایگزینِ نقش Wave3 قابل‌قبول نیست. تنها بررسی باقیمانده، آیا Root A candidate دیگری با همان endpoint و classification مجاز وجود دارد؛ نه تغییر mode permission. |
| 17 | G5:B 51840–52026 | corrective family؛ B می‌تواند انواع اصلاحی مجاز را بررسی کند | Candidate اصلاحی چهارنقطه‌ای وجود دارد؛ leg1 معتبر، leg2 (89 کندل) و leg3 (18 کندل) no-match؛ در هر سه Scale و تمام Mode attempts خام، no candidate برمی‌گردد. | تعیین شود آیا candidate اصلاحی جایگزین/ترکیبی با همان endpoint و الگوی مجاز دیگری وجود دارد. هیچ candidate با پایان زودتر، B کامل محسوب نشود. |
| 18 | G5:C 52026–52125 | Impulse یا Ending Diagonal | هر سه Scale چهار Swing دارند؛ فقط W1/W2/W3 ساخته می‌شود و W4/W5 ساخته نمی‌شود. C از Correction نقش motive دارد؛ ABC مجاز نیست. | فقط در صورت وجود Pivot تأییدشدهٔ اضافی در همین interval می‌توان جست‌وجوی motive را دوباره سنجید. با Pivotهای فعلی، ساختار پنج‌legی کامل قابل‌تشکیل نیست. |
| 19 | G6:W1 52125–52614 | Impulse یا Leading Diagonal (Wave1 در Parent Impulse) | Candidate Impulse شش‌نقطه‌ای موجود؛ child 1/2/3/5 no-match و child4 valid. Trace17 نشان می‌دهد internal W3 بعد از W1-extension هیچ W4 واجدشرایطی در ادامهٔ بازه ندارد. | Trace محدود فعلی ساختار Impulse را ردیابی کرده؛ جست‌وجوی مستقلِ Leading Diagonal به‌عنوان تفسیر جایگزین W1 هنوز در Evidence حاضر به‌طور صریح بسته نشده است. این تنها hypothesis جایگزین مهمی است که باید، در صورت ادامهٔ COLD_REPLAY، با mode/pattern و endpoint ثابت بررسی شود. |

## ترتیب ادامهٔ کم‌هزینه

1. **G6:W1 — Leading Diagonal alternative:** چون policy موج 1 ایمپالس دو تفسیر Impulse و Leading Diagonal را مجاز می‌کند و Trace مستقیم قبلی عمدتاً Candidate ایمپالس را ثبت کرده است، ابتدا همین فرضیه با درخواست مستقیم و endpoint ثابت بررسی شود. این replay باید فقط همان interval و سه Scale را هدف گیرد؛ اگر نیازمند full candidate enumeration یا اجرای طولانی شد، این اجرا در محیط موقت شروع نشود و بستهٔ کامل تحویل کاربر شود.
2. **G5:B — alternate corrective candidate:** فقط اگر شواهد Source/trace نشان دهد یک ساختار corrective مجاز دیگر در همان endpoint می‌تواند از فیلترهای جاری عبور کند، یک replay محدود اجرا شود. هدف تغییر policy نیست.
3. **G3:E — alternate recognized correction:** بررسی شود آیا الگوی تشخیص‌داده‌شدهٔ دیگری در همان endpoint وجود دارد؛ 90% Flat threshold ثابت بماند.
4. G3:A/C، G5:A/C تا وقتی Pivot معتبر جدید یا candidate مشخصی در endpoint کامل ارائه نشده، با شواهد فعلی unresolved ثبت شوند؛ جست‌وجوهای تکراری با همان cache سرد و همان تنظیمات ارزش اضافه ندارند.

## معیار نتیجهٔ هر فرضیه

هر فرضیه فقط در صورت تمام‌شدن یک Candidate با endpoint دقیق Root leg، label و direction صحیح، Pattern مجاز، و همهٔ childهای `structureValidated=true` می‌تواند Root slot را به PASS تبدیل کند. Candidate کوتاه‌تر، Candidate در Mode نامجاز، provisional یا Policy Review نتیجهٔ PASS نیست.

## Gate کلی

تا وقتی هر 20 completed leg معتبر نشده‌اند، Root/Count Lineage **OPEN** و Two-Context Count fingerprint gate متوقف می‌ماند. Two-Context بعد از Root PASS انجام می‌شود؛ نه به‌عنوان راهی برای پنهان‌کردن unresolvedهای Context فعلی.
