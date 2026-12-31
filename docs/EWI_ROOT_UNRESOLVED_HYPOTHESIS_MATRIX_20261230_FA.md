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


## بازبینی اولویت پس از تکمیل G6:W1 — ۳۱ دسامبر ۲۰۲۶

این بخش، ترتیب قدیمی انتهای ماتریس را با شواهد تکمیلی G6 و ممیزی مجدد swing-density اصلاح می‌کند؛ هیچ Root slot یا پذیرشی تغییر نکرده است.

### G6:W1 — فرضیهٔ Leading Diagonal بررسی محدود شد
Trace مستقل کانال Diagonal Entry نشان داد پنج Diagonal Offer برای G6:W1 ساخته شده‌اند. هر پنج در precheck عمومی `LegsConsistent` روی leg پنجم رد شدند. دو توالی Pivot یکتا داشتند؛ در هر دو، Low واقعی bar 52544 از حد پایین مجاز Wave5 پایین‌تر بود. بنابراین علت رد این پنج مورد روشن است؛ اما این نتیجه exhaustive دربارهٔ تمام فضای جست‌وجو نیست. جزئیات و Hashها در `docs/EWI_G6_W1_ALTERNATE_TRACE_RESULTS_20261231_FA.md` و `research_artifacts/G6_W1_DIAGONAL_PATH_DIAGNOSTICS_RESULTS_20261231.txt` ثبت شده‌اند. G6:W1 برای این دو توالی به trace بیشتر نیاز ندارد.

### بازطبقه‌بندی ارزش ادامهٔ کار
- **G3:A:** جزء داخلی دوم 18 کندلی و در هر سه Scale فقط دو Swing دارد؛ تمام شش Mode attempt بدون Candidate خام تمام شده‌اند. جزء اول 6 کندلی و SHORT است. اجرای دوبارهٔ همان replay بدون Pivot تأییدشدهٔ جدید، ارزش تشخیصی اضافه ندارد.
- **G3:C:** جزء اول 6 کندلی و SHORT است؛ دو جزء دیگر معتبرند. با Pivotهای فعلی و endpoint ثابت، پایین‌آوردن حداقل طول مجاز نیست.
- **G5:B:** اجزای دوم و سوم به‌ترتیب 89 و 18 کندلی‌اند، اما در هر سه Scale هر دو فقط دو Swing دارند؛ تمام Mode attemptهای مجاز بدون Candidate خام تمام شده‌اند. این وضعیت از جنس Policy rejection نیست. تکرار همان replay/threshold ممنوع؛ فقط با Swing/Pivot تأییدشدهٔ جدید یا فرضیهٔ ساختاری مستقل در همان endpoint ارزش بازگشت دارد.
- **G5:A:** دو تفسیر کامل در endpoint=51840 بررسی شده‌اند؛ Leading Diagonal در اجزای 1–4 و Corrective-3 در child میانی Candidate معتبر ندارند. Candidateهای کوتاه‌تر تا 51741 کل Root leg را نمی‌پوشانند. هیچ جایگزینی از endpoint کوتاه‌تر پذیرفته نشود.
- **G5:C:** چهار Swing/سه leg در بازهٔ فعلی دارد، در حالی که نقش Correction:C فقط motive five را می‌پذیرد. تا وقتی Pivot تأییدشدهٔ اضافه در همین بازه/endpoint پیدا نشود، جست‌وجوی تکراری با همان ورودی بی‌فایده است.
- **G3:E:** تنها موردی است که تمام سه child آن در Candidate چهارنقطه‌ای معتبرند، اما parent با `POLICY_REVIEW` و `patternBit=0` unresolved می‌ماند. نسبت‌های ثبت‌شده `ratio2=0.726885` و `ratio3=0.8851` هستند. این مورد اکنون بالاترین اولویت تشخیصی است: باید تعریف/ورودی‌های محاسبهٔ نسبت، Variant2/A3-only، eligibility گزینهٔ nested Triangle برای E، و تمام classificationهای مجاز در همان endpoint بررسی شوند. هیچ threshold (از جمله Flat retracement=0.90)، policy یا pattern permission تغییر نکند. اگر با قواعد موجود به یک Pattern مجاز نمی‌رسد، باید unresolved بماند.

### ترتیب اجرایی اصلاح‌شده
1. **G3:E classification audit** در همان endpoint 46871–47237: trace read-only برای نسبت‌های خام، Variant، گزینهٔ nested Triangle، PatternBitهای مجاز و علت دقیق POLICY_REVIEW؛ ابتدا Source/trace موجود بررسی شود و فقط کمبود گزارش‌گیری instrumentation شود.
2. پس از تعیین وضعیت G3:E، **G5:B** فقط در صورت کشف Pivot/Swing تأییدشدهٔ تازه یا candidate جایگزین مشخص در همان endpoint بازبینی شود؛ replay یکسان تکرار نشود.
3. G3:A/C، G5:A/C و G6:W1 با شواهد فعلی در حالت «نیازمند شواهد ورودی/فرضیهٔ تازه» باقی بمانند؛ هیچ‌یک با تغییر حداقل طول یا نقش مجاز به PASS تبدیل نشوند.

معیار Root Acceptance همچنان 20/20 completed legs معتبر، unresolved=0، lineage کامل و اجرای کامل بدون resource exhaustion است. وضعیت فعلی همچنان 13/20 و OPEN؛ Two-Context gate هنوز ممنوع/عقب‌افتاده است.


### تکمیل G3:E classification audit — ۳۱ دسامبر ۲۰۲۶

Focused replay با Source snapshot، داده و Full Pivot Ledger pinned تکمیل شد. G3:E در هر سه Scale، 34 Swing خام داشت. Request با `modeMask=6`، ABC و Triangle را فعال کرده بود؛ `modeAttempts=6`، `rawCandidateMatches=3` و `modeNoMatches=3`. سه match مربوط به ABC و سه no-match مربوط به Triangle mode هستند؛ هیچ raw nested-Triangle candidate در این replay پیدا نشد.

Winner با endpoint دقیق 47237 و pivots `46871,46980,47095,47237`، variant2، ratio2=0.726885 و ratio3=0.8851 است. A3 child معتبر و A5 motive child نامعتبر/بدون Candidate است؛ B و C نیز معتبرند. با variant2، طبقه‌بندی Flat فقط وقتی انجام می‌شود که ratio2 حداقل 0.90 باشد؛ Zigzag به variant1/A5 motive نیاز دارد. بنابراین PatternBit صفر و POLICY_REVIEW نتیجهٔ مستقیم classifier است؛ خود Triangle-E policy برابر ALLOW بوده است. پنج alternate record فقط دو توالی Pivot یکتا نشان می‌دهند؛ هیچ Triangle-kind retained alternate وجود ندارد.

نتیجه: فرضیهٔ classification برای Candidate مشاهده‌شده بسته شد. بدون کاهش Flat threshold یا تغییر policy، G3:E unresolved باقی می‌ماند مگر Candidate متفاوتی با endpoint دقیق و Pattern مجاز پیدا شود. Evidence: `research_artifacts/G3_E_CLASSIFICATION_RCA_20261231.txt`.


### نکتهٔ تکمیلی دربارهٔ سه Scale در G3:A و G5:B — ۳۱ دسامبر ۲۰۲۶

بازبینی فرمول Resolver و OHLC همان CSV نشان داد که برای G3:A child leg2 و دو child نامعتبر G5:B، سه scale index به سه threshold مؤثر متفاوت تبدیل نمی‌شوند. در هر سه interval، مقدار `minSwingBars × averageLogRange` برابر floor ثابت `0.004232427743` است و هر سه مقدار `subSens × multiplier × range` از آن کمترند. بنابراین threshold واقعی در هر سه Scale یکسان و rawSwingCount در هر سه فقط 2 است.

این نتیجه، علت یکسان‌بودن سه Swing vector را توضیح می‌دهد، اما به‌تنهایی اثبات نمی‌کند floor نادرست است و مجوز کاهش آن نیست. هیچ پارامتر یا Rule تغییر نکرده است. اگر counterfactual کالیبراسیون لازم شد، باید به‌صورت پژوهشی مستقل، با endpoint ثابت و گزارش کامل تغییر Candidate/per-leg اجرا شود؛ نه برای تبدیل اجباری Root به PASS. محاسبات در `research_artifacts/G5_B_SWING_FLOOR_DIAGNOSTICS_20261231.txt` ثبت شده‌اند.


G5:B parent-level clarification: the retained full-span candidate is Zigzag (variant1, patternBit=8), pivots 51840,51919,52008,52026, ratio2=0.629861 and ratio3=0.725918. Its first child validates; the next two do not. No retained alternate record was emitted for this exact parent B request. This is not exhaustive proof of no other geometry, but repeating the same replay is not justified. The effective floor dominates all three scales in the two failing children; any floor counterfactual is a separate research decision, not an acceptance change.


### نتیجهٔ آزمایش مستقل کف کالیبراسیون — ۳۱ دسامبر ۲۰۲۶

با موافقت کاربر، سه Focused COLD_REPLAY پژوهشی با مقدارهای minSwingBars برابر 2.5، 1.5 و 1.0 انجام شد. CSV واقعی، Full Pivot/Return Ledger، Parent pivotها، endpointها و سایر تنظیمات ثابت ماندند؛ فقط کف در Runner پژوهشی تغییر کرد. این آزمایش صرفاً counterfactual است و هیچ‌یک از نتایج به Production یا Root acceptance منتقل نمی‌شود.

| Slot | 2.5 | 1.5 | 1.0 | جمع‌بندی |
|---|---|---|---|---|
| G3:A / G3:C | حل‌نشده | حل‌نشده | حل‌نشده | تغییر وضعیت ندارد |
| G3:E | generic correction / POLICY_REVIEW | همان | همان | مسئلهٔ classification باقی است |
| G5:A | هر دو تفسیر ناقص | Leading Diagonal و corrective-3 هر دو با تمام childها معتبر | همان | خود A در این تنظیم پژوهشی کامل می‌شود، اما دو تفسیر رقیب باقی می‌مانند |
| G5:B | فقط child1 معتبر | child1 و child2 معتبر؛ child3 NO_CANDIDATE | همان | unresolved |
| G5:C | motive candidate کامل ندارد | motive-five candidate با childهای ناقص | همان | unresolved |
| G6:W1 | childهای ناقص | تغییر جزئی، بدون ساختار کامل | همان | unresolved |

در G5:A، هر دو ساختار تمام‌بازه‌ای با endpoint ثابت 51840 در کف‌های 1.5 و 1.0 تمام childها را معتبر کردند: Leading Diagonal با pivots 51101,51140,51226,51527,51565,51840 و corrective-3 Zigzag با pivots 51101,51527,51565,51840. هیچ‌یک بر دیگری برتری قطعی پیدا نکرد؛ هر دو به‌عنوان فرضیه باقی می‌مانند. Parent بزرگ‌تر G5 به علت B و C همچنان unresolved است.

در G5:B، کاهش کف فقط child2 را به حالت معتبر رساند؛ child3 همچنان NO_CANDIDATE باقی ماند. در G5:C، Candidate پنج‌موجی ظاهر شد ولی زیرموج‌های داخلی کامل نشدند. در G6:W1 نیز تغییرات داخلی برای رسیدن به ساختار کامل کافی نبودند.

در G3:E، Candidate منتخب و نسبت‌هایش در هر سه اجرا ثابت ماند: pivots 46871,46980,47095,47237، variant2، ratio2=0.726885، ratio3=0.885100، patternBit=0 و POLICY_REVIEW. هر سه child معتبرند. حالت Triangle و Pattern آن فعال و در هر سه Scale امتحان شد، اما هیچ raw Triangle candidate تولید نشد. پس مجوز Triangle در E علت رد Candidate حاضر نیست.

محاسبهٔ مستقل قیمت Pivotها تأیید کرد که با useLog=true نسبت B/A=0.726884755456 و C/A=0.885100494698 است؛ این اعداد با موتور تطبیق دارند. محاسبه با فاصلهٔ خطی نیز B/A=0.722069051167 و C/A=0.875902467296 می‌دهد. هر دو معیار B/A را زیر 0.90 قرار می‌دهند؛ بنابراین Candidate فعلی با این نسبت‌ها Flat نیست. هیچ threshold یا طبقه‌بندی تغییر نکرد.

تعداد FOCUSED_ALTERNATE_COUNT از 272 در کف 2.5 به 400 در 1.5 و 569 در 1.0 افزایش یافت. تعداد بیشتر Candidate به معنی کیفیت بهتر نیست. 1.5 فقط به‌عنوان مقدار میانی برای ادامهٔ پژوهش قابل استفاده است، نه انتخاب Production.

شواهد:
- گزارش کامل محلی: EWI_CALIBRATION_FLOOR_COUNTERFACTUAL_20261231_FA.md
- خلاصهٔ پایدار در مخزن: docs/EWI_CALIBRATION_FLOOR_COUNTERFACTUAL_SUMMARY_20261231_FA.md
- نتایج: research_artifacts/CALIBRATION_FLOOR_COUNTERFACTUAL_RESULTS_20261231.txt
- Runner: research_artifacts/EWI_FOCUSED_ROOT_TRACE_COUNTERFACTUAL_20261231.cpp
- آرشیو سه log: SHA-256=34a2239feb10c63acc11a256c93552756dadfda29b2c323103430a48ed0485e8
- hash اجراها و ورودی‌ها در فایل Results و Worklog ثبت شده‌اند.

نتیجهٔ پذیرش: Root همچنان زیر 20/20 موج معتبر و Count Lineage OPEN است؛ هیچ slotی به‌خاطر counterfactual ارتقا پیدا نمی‌کند. نه CTest، نه Full 24M، نه Parity، نه MT5 و نه Release/ABI gate تکرار نشده‌اند. هیچ Production config، قانون Flat 0.90، Elliott rule یا Pattern permission تغییر نکرد.

### Source audit دربارهٔ معنای minSwingBars — ۳۱ دسامبر ۲۰۲۶

- Source audit فقط‌خواندنی روی ew_sub_resolver.cpp و ew_legacy_calibration.cpp انجام شد؛ هیچ فایل Source تغییر نکرد و هیچ Build/Test جدیدی اجرا نشد.
- در مسیر causal LEGACY، minSwingBars «حداقل تعداد کندل» نیست. با averageLogRange ضرب می‌شود و floorThreshold دامنهٔ حرکتی/برگشت Swing را می‌سازد. MetadataAt آستانهٔ مؤثر را max(sensitivity × rollingWindowRange, floorThreshold) محاسبه می‌کند؛ EWBuildCausalLegacySwings یک Swing را وقتی تأیید می‌کند که حرکت خلاف extreme به آن حد برسد و minimum bar-spacing اعمال نمی‌کند.
- Resolver قبل از ساخت فرزند، parentRange < 2 × floorThreshold را با RANGE_UNRESOLVED رد می‌کند. بنابراین کاهش minSwingBars علاوه بر کوچک‌کردن reversal threshold، دامنهٔ Parent لازم برای ورود به جست‌وجوی child را هم پایین می‌آورد.
- سه Scale در LEGACY از multipliers برابر 1.0، 0.65 و 0.4 استفاده می‌کنند؛ اگر floor بر هر سه مؤلفهٔ sensitivity غالب باشد، آستانه‌ها و Swing vectorها دقیقاً یکسان می‌شوند. یکسان بودن سه Scale در آن حالت expected behavior است، نه به‌تنهایی نقص الگوریتم.
- با averageLogRange آزمایش: floorهای 2.5/1.5/1.0 به‌ترتیب 0.0042324277430، 0.0025394566458 و 0.0016929710972 هستند؛ range gate برابر دو برابر آن‌هاست: 0.0084648554860، 0.0050789132916 و 0.0033859421944.
- Evidence: research_artifacts/CALIBRATION_FLOOR_MECHANISM_AUDIT_20261231.txt، SHA-256=71878b5db551a0b99879ce8fb170544e834162e2ae6527808f143b3c13e0e366.
- تصمیم: نام یا مقدار Production تغییر نمی‌کند. پیش از تصمیم سراسری باید false-positive، completeness و stability روی Rootهای مستقل سنجیده شود. مقدار 1.5 فقط research variant می‌ماند.


### کنترل گروه‌های مستقل و Pivotهای Top برای کف کالیبراسیون — ۳۱ دسامبر ۲۰۲۶

سه Parent کامل مستقل از unresolvedها (G1 Zigzag، G2 Impulse، G4 Running Flat) با کف‌های 2.5، 1.5 و 1.0 بررسی شدند. هر سه Parent و تمام 11 child مستقیم در هر سه مقدار معتبر ماندند. با این حال، fingerprint هندسه‌های Alternate بین مقدارها تغییر می‌کند؛ retention در 2.5→1.5 برای G1/G2/G4 برابر 87.7/72.1/67.0 درصد است. پس اعتبار Parent به معنی ثبات تمام Alternateها نیست.

بازسازی مستقل Top Swing با توابع causal LEGACY، baseline را 276/276 دقیقاً بازتولید کرد و در دو مقدار پایین‌تر نیز همان 276 Pivot را با زمان تأیید یکسان تولید کرد. هر 21 مرز Root ثابت ماند. در 47,104 کندل آماده، floor کالیبراسیون حتی یک بار بر topSens×windowRange غالب نشد؛ بنابراین در Snapshot فعلی minSwingBars عملاً بر Top pivot stream اثر ندارد و تغییرات مشاهده‌شده مربوط به Child resolver است.

در سه Parent مستقل، کاهش 2.5→1.5 هندسهٔ مستقل را 36.9% بالا برد؛ کاهش 1.5→1.0 فقط 5.7% هندسهٔ اضافه ولی 22.4% درخواست child بیشتر تولید کرد. این بازده نزولی، مقدار 1.5 را برای ادامهٔ پژوهش از 1.0 مناسب‌تر می‌کند، اما به‌دلیل تغییر fingerprintهای Alternate، هیچ کف جدیدی مجاز به Production promotion نیست. baseline رسمی 2.5 باقی می‌ماند.

شواهد در docs/EWI_INDEPENDENT_AND_TOPLEVEL_SENSITIVITY_20261231_FA.md و research_artifacts/INDEPENDENT_AND_TOPLEVEL_SENSITIVITY_RESULTS_20261231.txt ثبت شده‌اند. شش لاگ/دو Runner در آرشیو محلی مستقل قرار دارند و دو Runner نیز در main versioned شده‌اند. Root unresolved کلی هنوز 7 مورد دارد و Count Lineage باز است.


### کنترل‌های مستقل کف کالیبراسیون و مسیر تاریخی بعدی — ۳۱ دسامبر ۲۰۲۶

سه گروه کامل مستقل از slotهای unresolved (G1 Zigzag، G2 Impulse، G4 Running Flat) با کف‌های 2.5/1.5/1.0 بررسی شدند. هر سه Parent و تمام 11 child مستقیم در هر سه مقدار معتبر ماندند. بااین‌حال fingerprint Alternateهای داخلی تغییر می‌کند و مقدار 1.0 در برابر 1.5 فقط 5.7% هندسهٔ مستقل جدید با 22.4% child request بیشتر ایجاد کرده است. بنابراین 1.5 فقط research variant می‌ماند و 2.5 baseline رسمی است.

دنبالهٔ Top Pivot مستقل از نو بازسازی شد: 276/276 Pivot baseline در هر سه مقدار دقیقاً حفظ شدند و هر 21 مرز Root ثابت ماندند. در تمام 47,104 کندل آماده، floor بر topSens×windowRange غلبه نکرد؛ تغییر مشاهده‌شده مربوط به Child resolver است. این نتیجه فقط برای Snapshot فعلی معتبر است.

برای سنجش بین‌رژیمی، کیت دریافت XAUUSD M15 BID از API عمومی Dukascopy برای 2013–2024 آماده و در Worklog ثبت شد. تا زمان دریافت، کنترل کیفیت، و مقایسهٔ overlap سال 2024 با feed قبلی، هیچ تعمیمی دربارهٔ رفتار بلندمدت یا تغییر Production مجاز نیست. Root کلی همچنان 7 unresolved و Count Lineage OPEN است.
