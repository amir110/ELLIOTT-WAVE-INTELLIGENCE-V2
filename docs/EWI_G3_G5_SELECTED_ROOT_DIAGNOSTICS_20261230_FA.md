# گزارش تکمیلی Regression و تفکیک Root منتخب از Refinement — ۳۰ دسامبر ۲۰۲۶

## ۱. اصلاح ضروری در تفسیر Return بیست‌وچهارماهه

در Full Return ثبت‌شده در GitHub، مقدار زیر گزارش شده است:

`rootLegValidationBasis=ROOT_REFINEMENT_ATTEMPT`

بنابراین فیلد قدیمی `rootLegValidationDetail` مربوط به تلاش Refinement است که انتخاب نشده؛ این فهرست را نمی‌توان به هفت موج نامعتبر Root نگه‌داشته‌شده نسبت داد. در همان Return، فیلدهای مستقل `selectedRootLegValidationDetail` و `rootRefinementAttemptLegValidationDetail` هنوز وجود نداشتند. در نتیجه، Trace قبلی روی بازه‌های G3 و G5 برای بررسی رفتار Resolver مفید است، اما اثبات نمی‌کند این Parent labelها هویت هفت موج unresolved در Root منتخب همان Full هستند.

این تمایز از این گزارش به بعد صریح نگه داشته می‌شود.

## ۲. بررسی مسیر Source برای تشخیص مستقل دو جمعیت

در `CEWElliottAnalysisEngine::Run`:

- جزئیات Root منتخب از `selectedWaves` ساخته می‌شود و در `selectedRootLegValidationDetail` قرار می‌گیرد.
- جزئیات تلاش Refinement از Snapshot مستقل `rootVerificationWaves` ساخته می‌شود و در `rootRefinementAttemptLegValidationDetail` قرار می‌گیرد.
- فیلد قدیمی `rootLegValidationDetail` با مبنای گزارش‌شدهٔ `rootLegValidationBasis` سازگار می‌ماند؛ اگر Snapshot تلاش موجود باشد، این فیلد به همان تلاش اشاره می‌کند.
- Histogram هر دو جمعیت نیز جداگانه محاسبه و در Summary چاپ می‌شود.

در `CEWWaveOutputBuilder::AppendLeaf`، برای Countهای Impulse، Correction و ساختار پنج‌موجی، دادهٔ اعتبارسنجی هر جزء فقط وقتی به Wave خروجی منتقل می‌شود که `legValidationChecked` آن جزء فعال باشد. در نتیجه ماسک کلی Parent جای علت مستقل A/B/C را نمی‌گیرد.

## ۳. Regressionهای محدود

سه بخش مورد توافق در Foundation test پوشش داده شدند:

۱. **G3:E — مرز A3-only / Flat:** وقتی فقط A3 زیرساختار A را تأیید می‌کند و نسبت بازگشت B برابر `0.726885` است، Variant=2 به‌تنهایی Flat معتبر ایجاد نمی‌کند. خروجی همچنان `EW_PAT_CORRECTION` عمومی و `PolicyPatternBit=0` است. هیچ شرط ۹۰٪ سست نشده است.

۲. **G3:A و G3:C — علت‌های زیرموج:** در G3:A وجود Candidate اصلاحی والد همراه با `NO_CANDIDATE` در B حفظ می‌شود؛ این با نبود Candidate والد یکی نیست. در G3:C، زیرموج A با `SHORT` ثبت می‌شود، در حالی‌که B و C معتبر باقی می‌مانند.

۳. **G5 — خروجی A/B/C:** آزمون `AppendLeaf` سه علت مستقل `SHORT`، `NO_CANDIDATE` و `POLICY_REVIEW` را برای A/B/C نگه می‌دارد و ماسک مشترک Parent را به جای آن‌ها کپی نمی‌کند. این تست انتقال داده در سطح Wave output است؛ به‌تنهایی اجرای کامل Full 24M یا اثبات هویت G5 در Root منتخب نیست.

## ۴. آزمون Engine-level برای selected Root در برابر Refinement ردشده

برای پوشش لایه‌ای که تست `AppendLeaf` به‌تنهایی بررسی نمی‌کرد، Regression مستقلی در Foundation test اضافه شد. این بخش از Fixture آزمایشی ۲۴۰ کندلی deterministic با بودجهٔ Validation محدود استفاده می‌کند؛ دادهٔ آن مصنوعی است و نباید با HF یا بازار واقعی اشتباه گرفته شود.

در این Fixture، Engine وضعیت `ATTEMPT_RESULT_NOT_SELECTED` را تولید می‌کند. آزمون سپس بررسی می‌کند:

- `selectedRootLegValidationDetail` خالی نیست؛
- `rootRefinementAttemptLegValidationDetail` خالی نیست؛
- این دو Detail با هم تفاوت دارند؛
- `rootLegValidationDetail` با مبنای اعلام‌شدهٔ Refinement سازگار است؛
- Histogramهای منتخب و تلاش ردشده مستقل‌اند؛
- Summary هر دو فیلد را جداگانه صادر می‌کند.

در خروجی کنترل‌شدهٔ همین Fixture، Detail منتخب برای چند موج دارای `BUDGET` است، در حالی‌که Detail تلاش ردشده `BUDGET|NO_CANDIDATE` را نگه می‌دارد. این اختلاف نشان می‌دهد Engine دو جمعیت را با هم اشتباه نمی‌گیرد.

این Regression صحت جداسازی دو مسیر تشخیصی در Engine را ثابت می‌کند؛ اما چون Fixture مصنوعی و کوچک است، جای Full واقعی 24M را نمی‌گیرد و هویت هفت موج unresolved در Return قبلی را مشخص نمی‌کند.

## ۵. نتایج Build و تست

روی درخت پژوهشی بازسازی‌شدهٔ v0.2.139 با Patch chain ثبت‌شده و تغییرات تشخیصی per-leg:

- Build هدف `ew_v17014_foundation_tests`: PASS.
- اجرای `ew_v17014_foundation_tests`: PASS.
- CTest: **۶ از ۶ PASS**.
- Fixture مستقل واقعی XAUUSD D1 با ۸۲ کندل نیز در مجموعهٔ Foundation بارگذاری و بررسی شده است؛ این Fixture برای Regression جداسازی Root منتخب/Refinement استفاده نشده است.

هیچ Full 24M، ماتریس Lookback، Parity، DLL، MetaEditor یا MT5 runtime دوباره اجرا نشد.

## ۶. محدودهٔ تغییر و پذیرش

- قواعد Elliott، آستانهٔ Flat، Validation acceptance، Root ranking، انتخاب Root، budgetها و ABI تغییر نکردند.
- تغییر per-leg فقط علت اعتبارسنجی A/B/C را برای Waveهای خروجی نگه می‌دارد.
- فیلدهای Root منتخب و Refinement هر دو diagnostics هستند و جمعیت‌های جدا را گزارش می‌کنند.
- Release رسمی `v0.2.139` و ABI `0x00020009` دست‌نخورده‌اند.
- Root / Count Lineage acceptance همچنان **OPEN** است.
- هویت unresolvedهای Root منتخب در Full 24M قبلی هنوز از آن Return قابل بازیابی نیست؛ آن Return قبل از چاپ فیلد مستقل Root منتخب ساخته شده بود. برای ادامه باید راهی محدود و قابل‌بازتولید برای خواندن/بازسازی همان Root منتخب پیدا شود؛ تکرار Full 24M بدون توجیه تازه انجام نمی‌شود.
- وضعیت G6 با `CONTAINING_PATTERN_IN_PROGRESS` جدا از failureهای Resolver حفظ می‌شود.

## ۷. مصنوعات بازتولید

- `research_artifacts/EWI_CORRECTION_PER_LEG_DIAGNOSTICS_20261230.patch` — تغییر ثبت per-leg در Correction و انتقال آن در `AppendLeaf`.
- `research_artifacts/EWI_SELECTED_ROOT_DETAIL_REGRESSION_20261230.patch` — آزمون Engine-level برای جدا بودن Detail منتخب و Refinement ردشده؛ پیش‌نیاز آن همان Source/Test baseline بازسازی‌شدهٔ post-Patch-11 و per-leg است.

این دو Patch پژوهشی‌اند و Release محصول نیستند.


## ۸. تطبیق مستقل ۱۳ موج معتبر در Return قبلی

پس از بررسی بیشتر خود full_24m_probe.log، مجموعهٔ ۱۳ موج کامل و معتبر درجهٔ صفر در رکوردهای WAVE با ۱۳ موج معتبر rootValidation که مبنایش ROOT_REFINEMENT_ATTEMPT است، تطبیق داده شد. تفاوت نام‌گذاری موج‌های Impulse (W1 تا W5 در detail در برابر 1 تا 5 در WAVE) پیش از مقایسه نرمال شد.

نتیجه:
- Root منتخب: ۲۰ کامل، ۱۳ معتبر، ۷ نامعتبر.
- Refinement attempt detail: ۲۰ کامل، ۱۳ معتبر، ۷ نامعتبر.
- تعداد WAVEهای کامل و معتبر درجهٔ صفر: ۱۳.
- مجموعهٔ Segmentهای معتبر در هر دو خروجی، پس از نرمال‌سازی labelها، دقیقاً برابر است.

این یک تطبیق قطعی برای بخش ۱۳تایی معتبر است و شواهد قوی‌تری از سازگاری دو مجموعه می‌دهد. با این حال، چون هفت موج نامعتبر Root منتخب در WAVE خروجی منتشر نشده‌اند و فیلد مستقل detail در Return قدیمی وجود ندارد، این تطبیق به‌تنهایی هویت هفت unresolved را اثبات نمی‌کند. هفت Segment چاپ‌شده در Refinement attempt همچنان باید با برچسب «فهرست attempt / فرضیهٔ متناظر» نگه داشته شوند، نه حقیقت قطعی Root منتخب.

ابزار بازتولید:
- research_artifacts/verify_selected_root_validated_wave_reconciliation.py
- research_artifacts/SELECTED_ROOT_VALIDATED_WAVE_RECONCILIATION_20261230.txt

ورودی و SHA-256:
- full_24m_probe.log
- 6889d5c5899ff2e7ba1f80a1feab8a38b6a6dcd2daec5c2f3fd6440605037b95

فرمان:

    python verify_selected_root_validated_wave_reconciliation.py full_24m_probe.log


### کنترل پیوستگی زنجیرهٔ Refinement attempt

اسکریپت تطبیق گسترش یافت تا ترتیب گروه‌ها و پیوستگی barها را نیز کنترل کند. نتیجه PASS است: ۲۰ Segment تلاش Refinement بدون gap یا overlap از bar 27712 تا 52614 مرتب‌اند؛ ترتیب گروه‌ها با G1:A/B/C، G2:W1–W5، G3:A–E، G4:A/B/C، G5:A/B/C و G6:W1 سازگار است. موج درحال‌تشکیل G6:W2 نیز در WAVE از bar 52614 آغاز می‌شود و دقیقاً به انتهای G6:W1 attempt متصل است.

این کنترل، پیوستگی و سازگاری topology تلاش Refinement را نشان می‌دهد و به‌همراه تطبیق ۱۳ موج معتبر، فرض متناظر بودن زنجیره را قوی‌تر می‌کند. با این حال چون Full قدیمی جزئیات ۷ موج unresolved از selected Root را جداگانه ننوشته، این هنوز اثبات قطعی هویت آن هفت Segment در selected Root نیست.


## ۹. تأیید Pivot و Calibration برای تمام مرزهای زنجیره

اسکریپت مستقل روی CSV canonical بیست‌وچهارماههٔ HF و ۳٬۹۷۲ رکورد PIVOT_CALIBRATION در Full Return اجرا شد. از ۲۰ Segment ثبت‌شده در rootValidation، تعداد ۲۱ مرز یکتا استخراج شد.

نتیجهٔ کنترل:
- ۲۱ از ۲۱ مرز دقیقاً به یک Pivot calibration منطبق شدند.
- هر ۲۱ مورد `completeWindow=1` دارند.
- هر ۲۱ مورد `lookaheadBars=0` دارند.
- زمان تأیید هر ۲۱ Pivot بعد از زمان وقوع extreme است.
- قیمت هر ۲۱ Pivot دقیقاً با High/Low همان کندل CSV برابر است.
- سمت Pivotها در کل زنجیره به‌صورت HIGH/LOW متناوب است.
- هر ۲۱ مورد از یک profileId مشترک استفاده می‌کنند.

Hash ورودی‌ها:
- Full Return log: `6889d5c5899ff2e7ba1f80a1feab8a38b6a6dcd2daec5c2f3fd6440605037b95`
- HF M15 24M CSV: `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`

اسکریپت و خروجی:
- `research_artifacts/verify_root_attempt_pivot_boundaries_20261230.py`
- `research_artifacts/ROOT_ATTEMPT_PIVOT_BOUNDARY_VERIFICATION_20261230.txt`

این نتیجه نشان می‌دهد مرزهای زنجیرهٔ refinement attempt به Pivotهای واقعی، تأییدشده و دارای calibration علّی متصل‌اند؛ شواهدی از مرز مصنوعی، پنجرهٔ ناقص یا lookahead در این ۲۱ نقطه دیده نشد. اما این کنترل به‌تنهایی هویت هفت unresolved این attempt را در Root منتخب قدیمی ثابت نمی‌کند.


## ۱۰. تفکیک دقیق علت‌های G5 در replay هدفمند

بر پایهٔ `focused_trace10.log` با ورودی همان CSV و Pivot Ledger، گروه G5 در COLD_REPLAY این خروجی مستقیم را داد:
- A: `CANDIDATE_UNRESOLVED`؛ در هر دو تفسیر Motive-5 و Corrective-3 کاندید وجود دارد، اما ساختار کامل A تأیید نمی‌شود.
- B: `CANDIDATE_UNRESOLVED`؛ کاندید اصلاحی ۴نقطه‌ای وجود دارد، ولی جزء داخلی دوم و سوم آن `NO_CANDIDATE` می‌شوند.
- C: `NO_CANDIDATE` مستقیم؛ درخواست روی کل بازهٔ 52026–52125 در هر سه scale ثبت شده است و Candidate خروجی ندارد.

جزئیات A:
- کاندید Motive-5 روی کل بازهٔ 51101–51840 شش نقطه دارد و `validationReasonMask=NO_CANDIDATE` می‌گیرد؛ در این Candidate، فیلدهای leg داخلی علامت‌گذاری نشده‌اند، پس نباید برای آن علت داخلی دقیق‌تری اختراع کرد.
- کاندید Corrective-3 روی همان بازه چهار نقطه دارد؛ Leg1 و Leg3 معتبرند و Leg2 در انتهای bar=51565 `NO_CANDIDATE` است.
- زیرساختار کوتاه‌تری که تا bar=51741 تمام می‌شود در Trace به‌صورت معتبر هم دیده می‌شود؛ اما چون انتهای A واقعی bar=51840 است، آن Candidate کوتاه‌تر به‌تنهایی کل Leg A را تأیید نمی‌کند.

جزئیات B:
- کاندید Corrective-3 روی 51840–52026 چهار نقطه دارد؛ Leg1 معتبر است و Leg2/Leg3 هر دو `NO_CANDIDATE` هستند.
- در replay، چهار نمونهٔ nested با status `SHORT` نیز در تلاش‌های فرعی داخل B ثبت شده‌اند (دو request برای ابتدای B و دو زیرموج دیگر). این SHORTها در سطح requestهای فرعی‌اند، نه جایگزین علت مستقیم B یعنی `CANDIDATE_UNRESOLVED`.

تعداد درخواست‌های ثبت‌شده در گروه G5: 640؛ از این تعداد 50 مسیر CACHE_MISS، تعداد 158 CACHE_HIT و 432 TERMINAL_ACCEPT بود. 12 ردیف status=-3 در raw log شامل تکرارهای ناشی از CACHE_HIT هستند. این شمارش مربوط به همین replay سرد است و نباید به توالی Cache یا شمارنده‌های Full اصلی تعمیم داده شود.

این شواهد، سه موج G5 را از نظر علت مستقیم از هم جدا می‌کند؛ اما به‌دلیل COLD_REPLAY و تمایز selected Root از refinement attempt، نباید این جزئیات را به‌عنوان ثبت عین همان Full/Cache history یا اثبات قطعی هویت هفت unresolved در selected Root قدیمی معرفی کرد.

Evidence excerpt:
- `research_artifacts/G5_FOCUSED_TRACE_EVIDENCE_20261230.txt`
- source log SHA-256: `9bd7c66463c63412e7d2b2558ed167718a8789cbe5f25847e88742f086316fa1`
- HF CSV SHA-256: `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`


## ۱۱. تفکیک دقیق علت‌های A/C/E در Running Triangle گروه G3

Focused COLD_REPLAY برای Parent مثلث G3 این خروجی را داد: A، C و E هر سه `CANDIDATE_UNRESOLVED`؛ B و D معتبرند. با این حال، دلیل سه مورد یکسان نیست:

**G3:A — bars 43953–44189**
- Candidate اصلاحی چهارنقطه‌ای وجود دارد؛ raw resolver status=1 است ولی final validation unresolved می‌ماند.
- جزء داخلی اول `SHORT` است؛ جزء دوم `NO_CANDIDATE`؛ جزء سوم معتبر.
- بنابراین این مورد نبود Candidate والد نیست؛ Candidate هست، ولی زیرساختار آن تأیید نمی‌شود.

**G3:C — bars 45993–46205**
- Candidate اصلاحی چهارنقطه‌ای وجود دارد؛ raw status=1.
- فقط جزء داخلی اول `SHORT` است و دو جزء دیگر معتبرند.
- علت این مورد را نباید به `NO_CANDIDATE` تعمیم داد.

**G3:E — bars 46871–47237**
- Candidate وجود دارد و هر سه جزء داخلی معتبرند.
- با این حال Variant=2 (شاخهٔ A3-only) و `ratio2=0.726885` است؛ `patternBit=0` و `POLICY_REVIEW` صادر می‌شود.
- بنابراین مشکل E اعتبار زیرساختار نیست؛ مرز Classification/Policy است. شرط Flat حفظ می‌شود و نباید به 72.69٪ کاهش داده شود.

در هر سه مورد، raw resolver status=1 ولی final status=-5 ثبت شد؛ تفاوت فقط در مرحلهٔ نهایی علت unresolved است: ساختار داخلی ناقص برای A/C و عدم پذیرش Policy برای E.

این نتیجه از COLD_REPLAY است و توالی Cache یا جمع Reason mask را معادل Full اصلی نمی‌کند. با این حال، نوع علت‌ها در مسیر مستقیم Resolver تفکیک شده‌اند و با Regressionهای مورد توافق هم‌راستا هستند.

Evidence:
- `research_artifacts/G3_FOCUSED_TRACE_EVIDENCE_20261230.txt`
- source log SHA-256: `9bd7c66463c63412e7d2b2558ed167718a8789cbe5f25847e88742f086316fa1`
- HF CSV SHA-256: `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`


## ۱۲. بازیابی جایگاه و هندسهٔ هفت موج حل‌نشده در Root منتخب Full قدیمی

Full Return قبل از چاپ فیلد مستقل selectedRootLegValidationDetail تولید شده بود. با این حال، هویت جایگاه‌های حل‌نشده و هندسهٔ آن‌ها را می‌توان از خود خروجی منتخب بازسازی کرد؛ بدون نسبت‌دادن Reasonهای Refinement به Root منتخب.

روش:
- طبق Source، خروجی WAVE فقط برای موج‌های معتبر یا in-progress چاپ می‌شود و فیلد index همان موقعیت اصلی در vector منتخب است.
- در Full قدیمی، ۱۳ موج معتبر D0 در indexهای زیر چاپ شده‌اند: `0–7, 9, 11, 13–15`؛ موج in-progress گروه ۶، W2 در index=20 است.
- در نتیجه، هفت موقعیت غایب بین موج‌های کامل دقیقاً `8, 10, 12, 16, 17, 18, 19` هستند.
- ۱۳ ردیف معتبر detail مربوط به Refinement، نه فقط از نظر مجموعهٔ Segment بلکه در همان index، group، label، startBar و endBar با ۱۳ WAVE منتخب برابرند.
- هفت ردیف unresolved در detail مربوط به Refinement دقیقاً در همان هفت index غایب خروجی منتخب قرار می‌گیرند.

هندسهٔ سه موقعیت G3 مستقیماً از دو موج معتبر همسایه مشخص است:
- slot 8 / G3:A: bars `43953–44189`
- slot 10 / G3:C: bars `45993–46205`
- slot 12 / G3:E: bars `46871–47237`

چهار موقعیت پایانی نیز از دو سوی زنجیره و Root Pivot stream بازسازی شدند:
- WAVE معتبر G4:C در index=15 در bar=51101 تمام می‌شود.
- WAVE منتخب و in-progress گروه ۶، W2 در index=20 از bar=52614 شروع می‌شود.
- در Prefix اصلی ۲۷۶ Pivot تأییدشدهٔ Root، پنج Pivot متوالی با شناسه‌های 272 تا 276، دقیقاً مرزهای barهای 51101، 51840، 52026، 52125 و 52614 را تشکیل می‌دهند.
- این پنج Pivot از نظر زمان مرتب و از نظر High/Low متناوب‌اند؛ در Source، نخستین Merge مربوط به `ROOT_TOP` پیش از درخواست‌های Child انجام می‌شود و شناسهٔ Pivot هنگام درج اولیه تخصیص می‌یابد. بنابراین چهار فاصلهٔ متوالی بین این پنج نقطه، چهار slot غایب indexهای 16 تا 19 را پوشش می‌دهند.

نتیجهٔ بازسازی:
- `16`: بازهٔ `51101–51840`، هم‌تراز با G5:A در Refinement
- `17`: بازهٔ `51840–52026`، هم‌تراز با G5:B
- `18`: بازهٔ `52026–52125`، هم‌تراز با G5:C
- `19`: بازهٔ `52125–52614`، G6:W1؛ با W2 منتخب و in-progress در bar=52614 متصل است.

Anchor منتخب نیز از اولین WAVE خروجی به‌دست می‌آید: bar=27712 / epoch=1745302500. در Source، اولین Segment زنجیره از swing انتخاب‌شدهٔ Anchor آغاز می‌شود.

**محدودیت باقی‌مانده:** این کار هفت slot و هندسهٔ Segmentهای Root منتخب را از خروجی قدیمی بازیابی می‌کند؛ اما reasonMask اختصاصی خود selected Root در آن Return ثبت نشده است. بنابراین Reasonهای COLD_REPLAY و detail تلاش Refinement همچنان با برچسب منبع خود نگهداری می‌شوند و به selected Root منتقل نمی‌شوند. برچسب‌های G5:A/B/C با هم‌ترازی index و attempt detail پشتیبانی می‌شوند؛ ولی چون فیلد label موج نامعتبر در WAVE قدیمی چاپ نشده، آن‌ها را label هم‌تراز/بازسازی‌شده ثبت می‌کنیم، نه متن مستقیم WAVE.

ابزار بازتولید:
- `research_artifacts/verify_selected_root_unresolved_identity.py`
- `research_artifacts/SELECTED_ROOT_UNRESOLVED_IDENTITY_20261230.txt`

فرمان:
```bash
python verify_selected_root_unresolved_identity.py full_24m_probe.log XAUUSD_M15_24M.csv
```


## ۱۳. G6 — ردیابی مستقیم W1 در Parent ایمپالسِ درحال‌تشکیل

برای تکمیل خط Parent/Anchor، ورودی trace پژوهشی گسترش یافت تا Impulse در حالت in-progress با دو نقطه را نیز بپذیرد؛ این تغییر فقط در متد Trace تشخیصی و ابزار مستقل است و به Production/ABI یا الگوریتم تحلیل عمومی وارد نشده است.

Segment بازیابی‌شده:
- G6:W1، bars `52125–52614`، از Pivot LOW تا Pivot HIGH.
- درخواست مستقیم W1، Candidate از نوع Impulse با شش نقطه پیدا کرد؛ raw status=1، اما final status=-5 و Parent reason=`CANDIDATE_UNRESOLVED` است.
- Candidate منتخب داخلی نقاط `52125, 52210, 52239, 52397, 52544, 52614` را دارد.
- از پنج جزء داخلی این Impulse، اجزای 1، 2، 3 و 5 به `NO_CANDIDATE` می‌رسند؛ جزء 4 معتبر است. بنابراین علت unresolved شدن W1، نبود Candidate اصلی W1 نیست؛ Candidate وجود دارد، اما زیرساختار Impulse آن چهار جزء تأییدنشده دارد.
- W2 منتخب در Full Return جداگانه درحال‌تشکیل است: bars `52614–52944` و reason=`CONTAINING_PATTERN_IN_PROGRESS` (1024). وضعیت W2 نباید به شکست Resolver برای W1 تبدیل یا با آن ادغام شود.

روش و محدودیت:
- Replay روی همان HF M15 24M و Pivot Ledger؛ حالت `COLD_REPLAY`. تعداد 48 subrequest: هشت CACHE_MISS، 16 CACHE_HIT و 24 TERMINAL_ACCEPT. این توالی Cache فقط متعلق به همین Replay است.
- Trace log SHA-256=`b6f1ed904c745c20fb880c512b85bfb88055d2a386570083d82be830e2f7824d`.
- Build کتابخانهٔ پژوهشی و ابزار Trace موفق؛ Foundation target build و CTest=`6/6 PASS`.
- این اجرا Full 24M نیست. هیچ تغییر قاعدهٔ Elliott، Root selection، budget، ABI یا Release انجام نشده است.

مصنوعات:
- `research_artifacts/ROOT_LINEAGE_FOCUSED_G6_IMPULSE_TRACE_20261230.patch`
- `research_artifacts/G6_FOCUSED_TRACE_EVIDENCE_20261230.txt`


## ۱۴. تکمیل per-leg برای Diagonal و رفع Assertion بیش‌ازحدِ Fixture

در ادامهٔ G5:A مشخص شد Candidate شش‌نقطه‌ای آن یک Leading Diagonal است (kind=1, patternBit=2). مسیر `DiagonalValid` قبلاً وضعیت زیرموج‌ها را در خروجی per-leg ثبت نمی‌کرد. Patch تشخیصی جدید فقط arrays ثبت نتیجه را پر می‌کند و انتخاب Variant، Geometry، شرط‌های اعتبار، Score و پذیرش را تغییر نمی‌دهد.

نتیجهٔ Candidate Diagonal روی bars `51101–51840`:
- Leg1، bars `51101–51140`: `NO_CANDIDATE`
- Leg2، bars `51140–51226`: `NO_CANDIDATE`
- Leg3، bars `51226–51527`: `NO_CANDIDATE`
- Leg4، bars `51527–51565`: `NO_CANDIDATE`
- Leg5، bars `51565–51840`: معتبر

در هر یک از چهار زیرموج اول، جست‌وجوی مجاز سه Scale را امتحان کرد و در هر سه `modeNoMatches=3`, `rawCandidateMatches=0` بود؛ Policy/Kind/Endpoint rejection صفر بود. زیرموج پنجم در هر سه Scale Candidate داشت. این مورد نشان می‌دهد per-leg output قبلی برای Diagonal ناقص بوده؛ حالا علت هر پنج جزء مستقل در ساختار ثبت می‌شود.

### معنای دقیق SHORT و NO_CANDIDATE

Source Resolver ابتدا اگر `endBar-startBar < minParentBars` باشد، پیش از ساخت Swing و جست‌وجوی Mode، نتیجهٔ `SHORT` می‌دهد. مقدار پیکربندی Probe Full برابر ۱۲ کندل است.

در مقابل، `NO_CANDIDATE` پس از پایان همهٔ تلاش‌های Mode/Scale صادر می‌شود، وقتی هیچ Candidate خامی برنگشته باشد. در مواردی که در این گزارش به آن اشاره شده، شمارنده‌ها نشان می‌دهند `modeNoMatches=modeAttempts`، `rawCandidateMatches=0` و `policyRejected=kindRejected=endpointRejected=0`. بنابراین هیچ Candidateای پیدا نشده تا در Policy/Kind/Endpoint رد شود؛ برای این موارد «الگوی مجاز با Recognition فعلی پیدا نشده» تعبیر دقیق‌تری از «Candidate رد شد» است.

نمونه‌های طولانی‌تر از حداقل ۱۲ کندل:
- G3:A جزء داخلی دوم، 18 کندل: 6 تلاش، 6 عدم تطابق، بدون Candidate خام.
- G5:A در تفسیر Corrective-3، جزء دوم 38 کندل: 6 تلاش، 6 عدم تطابق؛ در Diagonal منتخب، چهار جزء اول با طول‌های 39، 86، 301 و 38 کندل هرکدام در سه Scale هیچ Match نداشتند.
- G5:B، جزء دوم 89 کندل: 6 تلاش/6 عدم تطابق؛ جزء سوم 18 کندل: 3 تلاش/3 عدم تطابق.
- G5:C کل بازه 99 کندل: 3 تلاش/3 عدم تطابق.
- G6:W1، اجزای داخلی 85، 29، 158 و 70 کندلی: هرکدام سه تلاش و سه عدم تطابق؛ زیرموج چهارم 147 کندلی Candidate معتبر داشت.

نمونه‌های کوتاه:
- G3:A جزء اول 6 کندل و G3:C جزء اول 6 کندل‌اند؛ هر دو قبل از جست‌وجو با `SHORT` متوقف می‌شوند. این‌ها را نباید NO_CANDIDATE نامید.

این تفکیک، محل توقف را روشن می‌کند ولی به‌تنهایی به معنی نیاز قطعی به تغییر Threshold یا قواعد نیست. هیچ Threshold یا Rule در این مرحله تغییر نکرد.

### اصلاح تست Root Detail

اجرای تازهٔ Foundation سه Assertion قدیمی را آشکار کرد که به‌اشتباه انتظار داشتند جزئیات Selected Root و Refinement Attempt حتماً متفاوت باشند و ReasonMaskهای از پیش hardcodeشده‌ای را مطالبه می‌کردند. خروجی واقعی Fixture مصنوعی 240 کندلی نشان داد هر دو Snapshot همان زنجیرهٔ شش‌موجی را دارند؛ پس یکسان بودن Detail و Histogram در این Fixture رفتار مجاز و درست است.

Assertionها اصلاح شدند تا وجود مستقل هر دو فیلد، سازگاری فیلد legacy با مبنای Refinement و حضور Reasonهای واقعی Snapshot را بررسی کنند، نه اینکه تفاوتِ اجباری بین دو جمعیت را تحمیل کنند. هیچ تغییر Engine یا رفتار محصول انجام نشد.

Patchها:
- `research_artifacts/EWI_DIAGONAL_PER_LEG_DIAGNOSTICS_20261230.patch`
- `research_artifacts/EWI_SELECTED_ROOT_DETAIL_TEST_FIX_20261230.patch`


### Swing-density cross-check برای NO_CANDIDATE

Trace14 علاوه بر وضعیت Resolver، تعداد Swingهای ساخته‌شده در هر سه Scale را ثبت می‌کند. در بسیاری از بازه‌های بلندتر از حداقل ۱۲ کندل، فقط دو Swing (ابتدا و انتها) در هر سه Scale وجود دارد؛ مانند G3:A leg2، G5:A diagonal legهای 1/2/4، G5:B legهای 2/3 و چند زیرموج G6:W1. این توضیح می‌دهد چرا Recognition عملاً توالی داخلی قابل‌بررسی در اختیار ندارد، با وجود اینکه طول زمانی Parent از حداقل بیشتر است.

دو مورد نشان می‌دهند «فقط دو Swing» توضیح همهٔ موارد نیست: G5:A diagonal leg3 با ۱۰ Swing در هر Scale و G6:W1 Wave3 با ۶ Swing نیز در Mode/Pattern محدود خود Candidate خام تولید نکرده‌اند. این‌ها به بررسی مستقل هندسه/قواعد Recognition نیاز دارند؛ فعلاً هیچ Threshold یا Rule تغییر نمی‌کند.

جدول کامل role، بازه، span، rawSwingCount سه Scale، modeAttempts و علت‌های rejection در `research_artifacts/FOCUSED_TRACE14_RESOLVER_DIAGNOSTICS_20261230.txt` آمده است.


## ۱۵. بررسی هندسهٔ Swing و قواعد Recognition برای NO_CANDIDATEهای ساختاری

برای جداکردن «Swing کافی نیست» از «Swing هست ولی قواعد ساختار Candidate نمی‌دهند»، سه درخواست کلیدی در سطح هر فراخوانی با `SUB_BUILD_REQUEST`، `CALL|seq` و نقاط همان فراخوانی بازبینی شد.

### G6:W1 / Wave3 داخلی

در بازهٔ 52239–52397، هر سه Scale دقیقاً شش Swing یکسان دارند. طول پنج حرکت به‌ترتیب:

- W1=176.850
- W2=62.630
- W3=57.010
- W4=38.360
- W5=85.750

بنابراین W3 از W1 و W5 کوتاه‌تر است و شرط رد صریح `FinishImpulse` را فعال می‌کند. همچنین W4 در 4678.845 به زیر انتهای W1 در 4722.825 آمده و هم‌پوشانی ایجاد کرده است. در این جایگاه، Policy فقط Impulse را مجاز می‌کند و Diagonal را نمی‌پذیرد؛ پس هر دو مانع در ساختار استاندارد مؤثرند.

### G5:A / Wave3 داخل Leading Diagonal

بازهٔ 51226–51527 در هر سه Scale ده Swing یکسان دارد. نقش این جزء، Wave3 کنشیِ یک Leading Diagonal است. مسیر `ValidateDiagonalSubstructure` برای این جزء، Mode/Pattern ایمپالس را اجباری می‌کند و هم‌پوشانی Diagonal تو‌در‌تو را مجاز نمی‌سازد.

پنج پنجرهٔ متوالی شش‌نقطه‌ای بررسی شدند؛ هر پنج پنجره W4 overlap دارند و پنجرهٔ سوم (پنجرهٔ شمارهٔ ۲) علاوه بر آن شرط کوتاه‌ترین بودن W3 را هم نقض می‌کند. این یافته، علت قوی و منطبق با Source برای ناتوانی پنجره‌های متوالی در ساختن ایمپالس است؛ اما هنوز تمام ترکیب‌های غیرمتوالی احتمالی در Enumerator را به‌صورت Exhaustive رد نکرده‌ایم. این مورد باز می‌ماند و هیچ Policy یا Threshold تغییر نمی‌کند.

### G5:C و G6:W1 / Wave5 داخلی

G5:C با چهار Swing در 52026–52125 و G6:W1 Wave5 با چهار Swing در 52544–52614، هر دو سه حرکت قیمت دارند. Policy در هر دو جایگاه، ساختار موتیو پنج‌تایی را می‌خواهد:

- G5 Correction:C فقط IMPULSE یا ENDING_DIAG را می‌پذیرد؛
- Impulse:Wave5 نیز IMPULSE یا ENDING_DIAG را می‌پذیرد.

ABC در این دو موقعیت مجاز نیست و چهار Pivot نیز برای ساخت پنج زیرموج کامل کافی نیست. بنابراین NO_CANDIDATE این دو درخواست با نقش ساختاری آن‌ها سازگار است؛ نباید با پذیرفتن یک اصلاح سه‌موجی به‌عنوان C یا Wave5 آن را رفع کرد.

شواهد Swing و محاسبات پنجره‌ها:
- `research_artifacts/FOCUSED_SWING_SEQUENCE_EVIDENCE_20261230.txt`

نتیجهٔ آخرین Build/Test پژوهشی پس از trace16:
- Build دو هدف domain و foundation: PASS
- Foundation executable: PASS
- CTest: **6/6 PASS**

لاگ‌های آزمون در `research_artifacts/RESEARCH_BUILD_TEST_RESULTS_TRACE16_20261230.txt` نگهداری شدند.


## ۱۵. بررسی هندسهٔ Swing و قواعد Recognition برای NO_CANDIDATEها

Trace14 نشان داد G6:W1 داخلی Wave3 و G5:A diagonal component3 با وجود Swingهای داخلی، Candidate خام تولید نکرده‌اند. برای تعیین مسیر واقعی جست‌وجو، شمارنده‌های فقط-خواندنی Impulse Enumerator اضافه و Trace17 اجرا شد. این شمارنده‌ها صرفاً گزارش می‌دهند و در تصمیم جست‌وجو دخالت ندارند.

### G5:A — Diagonal component Wave3

برای بازهٔ 51226–51527، هر سه Scale دقیقاً آمار یکسان دادند: 10 Swing، mode/pattern فقط IMPULSE، و allowDiagonal=0.
- در semantics شمارنده، `wave3Candidates=3` فقط W3هایی را می‌شمارد که شرط `v3 > v1` را پشت سر گذاشته‌اند؛ جداگانه دو endpoint در شرط عبور از W1 رد شده‌اند. پس در مرحلهٔ W3، دو رد و سه candidate پذیرفته‌شده برای ادامه وجود دارد.
- در ادامهٔ سه شاخهٔ W3 پذیرفته‌شده، یک تلاش W4 به‌علت overlap با W1 رد شده و هیچ W4 candidateی پذیرفته نشده است؛ دو شاخهٔ W3 دیگر نیز W4 واجدشرایطی در ادامهٔ Swingها تولید نکرده‌اند.
- W4 candidate مجاز=0؛ بنابراین W5 و FinishImpulse هرگز اجرا نشدند.

Counters در هر سه Scale: `wave1Starts=2`, `wave2Candidates=2`, `wave3Candidates=3`, `wave3NotBeyondWave1Rejects=2`, `wave4OverlapRejects=1`, `wave4Candidates=0`, `wave5Candidates=0`, `finishImpulseAttempts=0`.

این شمارنده‌ها مسیر واقعی Enumerator را exhaustively برای این درخواست/سه Scale توصیف می‌کنند. محاسبهٔ پنج پنجرهٔ متوالی که قبلاً در یادداشت مقدماتی آمده بود، جایگزین جست‌وجوی واقعی نبود و باید نادیده گرفته شود.

### G6:W1 — Wave3 داخلی

برای بازهٔ 52239–52397، هر سه Scale شش Swing یکسان و mode/pattern فقط IMPULSE با allowDiagonal=0 داشتند.
- یک پیشنهاد W3 از انتهای W1 عبور نکرد و رد شد.
- یک W3 candidate بعدی شرط عبور از W1 را پاس کرد؛ اما چون این نقطه در انتهای بازه است، W4 candidate بعدی وجود نداشت.
- بنابراین W4/W5 و FinishImpulse تشکیل نشدند.

Counters در هر سه Scale: `wave1Starts=1`, `wave2Candidates=1`, `wave3NotBeyondWave1Rejects=1`, `wave3Candidates=1`, `wave4Candidates=0`, `wave5Candidates=0`, `finishImpulseAttempts=0`.

اصلاح مهم: در مسیر مستقیم Enumerator، علت توقف را نباید W3-shortest یا W4-overlap معرفی کرد؛ W3-shortest/overlap در این درخواست شمارندهٔ ردکننده نبودند. توقف عملی بعد از عبور یک W3 candidate به علت نبود W4 candidate در ادامهٔ بازه است.

### G5:C و G6:W1 — Wave5 داخلی

هر دو بازه چهار Swing دارند: G5:C برابر 52026–52125، G6:W1 internal Wave5 برابر 52544–52614. هر سه Scale در هر درخواست یک W1، یک W2 candidate، یک W3 candidate و هیچ W4 یا W5 ثبت کردند. Policy این نقش‌ها motive-only است: IMPULSE یا ENDING_DIAGONAL مجاز است و ABC مجاز نیست. چهار Swing فقط سه leg می‌سازد؛ در نتیجه ساختار پنج‌legی motive قابل تکمیل نیست.

### Provenance / test

- Trace17 SHA-256: `49a2eda77bdbfd6d0679666208112a2d17210a70db224d9399fc4f6f51cc4269`.
- HF M15 24M CSV SHA-256: `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`.
- Build: domain و Foundation targets موفق؛ Foundation PASS؛ CTest: 6/6 PASS. Hash لاگ‌ها در `RESEARCH_BUILD_TEST_RESULTS_TRACE16_20261230.txt` نگهداری شده است.
- Patch و counter artifact: `research_artifacts/EWI_IMPULSE_ENUMERATOR_COUNTERS_20261230.patch` و `research_artifacts/FOCUSED_IMPULSE_ENUMERATOR_DIAGNOSTICS_20261230.txt`.

هیچ Rule، Threshold، Policy permission، Root ranking/selection، budget یا ABI تغییر نکرد. Full 24M و DLL/MetaEditor/MT5/Parity gate بسته‌شده دوباره اجرا نشد.

## ۱۶. نتیجهٔ تکمیلی Trace17 و اصلاح تفسیر مقدماتی

آمار کامل Enumerator در artifact مستقل ثبت شده است. Interpretations مقدماتی مبتنی بر پنجره‌های لغزان در G5:A و توضیح پیشین G6 W3 با شمارنده‌های مستقیم Search superseded شدند. از این پس فقط مسیر ثبت‌شده در Trace17 مبنای علت‌یابی این سه درخواست باشد.


## ۱۷. ممیزی نهایی per-leg برای G5:A و تفاوت Candidate با نقش مجاز

در Trace17، Candidate کامل A در بازهٔ Root یعنی `51101–51840` یک Leading Diagonal شش‌نقطه‌ای با Pivotهای `51101, 51140, 51226, 51527, 51565, 51840` است. خروجی per-leg برای همین Candidate:

| جزء | بازه | نقش مجاز | نتیجهٔ درخواست مجاز |
|---|---:|---|---|
| 1 | 51101–51140 | Motive / Impulse | NO_CANDIDATE |
| 2 | 51140–51226 | Corrective | NO_CANDIDATE |
| 3 | 51226–51527 | Motive / Impulse | NO_CANDIDATE |
| 4 | 51527–51565 | Corrective | NO_CANDIDATE |
| 5 | 51565–51840 | Motive / Impulse | Candidate معتبر |

یک تمایز مهم در جزء سوم: برای همان بازهٔ `51226–51527` یک جست‌وجوی جداگانه با modeMask اصلاحی نیز Candidate سه‌موجی معتبر `51226, 51311, 51353, 51527` پیدا می‌کند. اما درخواست Leading Diagonal برای Wave3، جست‌وجوی موتیو/Impulse را می‌خواهد؛ Candidate اصلاحیِ همان بازه نمی‌تواند جانشین Wave3 پنج‌موجی شود. بنابراین «وجود یک Candidate در هر Mode» به معنای تأیید نقش ساختاری مشخص نیست.

جزء پنجم برعکس، Candidate ایمپالس شش‌نقطه‌ای معتبر در همان بازهٔ `51565–51840` دارد: `51565, 51601, 51619, 51741, 51785, 51840` و هر پنج جزء داخلی آن معتبرند.

دو Candidate کوتاه‌تر تا endpoint=`51741` نیز وجود دارند:
- Leading Diagonal شش‌نقطه‌ای که پنج جزء داخلی آن معتبرند؛
- Correction سه‌موجی چهار نقطه‌ای که سه جزء داخلی آن معتبرند.

اما پایان Root A در bar=`51840` است. این دو Candidate کوتاه‌تر انتهای Root را پوشش نمی‌دهند و نباید به‌عنوان تأیید کل Leg A پذیرفته شوند.

در endpoint اصلی `51840`، Candidate جایگزین Corrective-3 با Pivotهای `51101, 51527, 51565, 51840` نیز وجود دارد، اما جزء داخلی دوم آن (51527–51565) `NO_CANDIDATE` است. پس در COLD_REPLAY، هیچ‌یک از دو تفسیر کامل A در endpoint واقعی 51840 به‌طور کامل تأیید نشده است.

این بررسی، علت ساختاری بازماندن G5:A را در خود نقش‌ها و endpoint دقیق روشن می‌کند؛ هیچ قاعده یا اجازهٔ Pattern تغییر نمی‌کند. چون این نتیجه از COLD_REPLAY است، آن را به‌عنوان علت ثبت‌شدهٔ تاریخی selected Root معرفی نمی‌کنیم.

Evidence:
- `research_artifacts/G5_FOCUSED_TRACE_EVIDENCE_20261230.txt`


## ۱۸. RCA نهایی Classification برای G3:E — ۳۱ دسامبر ۲۰۲۶

Focused replay روی G3:E با همان CSV و Full Pivot Ledger، پس از Build مستقل Debug، دوباره بررسی شد. این اجرا فقط سه Parent هدف را replay کرد و Full 24M نبود.

### نتیجهٔ Resolver در G3:E
- Request: bars 46871–47237، role=`FIVE_LEG_10`، direction down.
- `modeMask=6` یعنی ABC و Triangle هر دو در جست‌وجو مجاز/فعال بودند؛ `patternMask=56` شامل Zigzag، Flat و Triangle است.
- در سه Scale، هر بار 34 Swing خام ساخته شد.
- آمار تجمیعی: `modeAttempts=6`, `modeNoMatches=3`, `rawCandidateMatches=3`, `policyRejected=0`, `kindRejected=0`, `endpointRejected=0`. سه raw match از ABC mode هستند و سه no-match از Triangle mode؛ هیچ Triangle candidate خامی در این سه Scale تولید نشد.
- Winner با endpoint دقیق 47237، Pivotهای `46871,46980,47095,47237`، `kind=2`, `variant=2`, `ratio2=0.726885`, `ratio3=0.8851`, `patternBit=0` است. هر سه child آن به‌صورت مستقل معتبرند، اما Parent هنوز `POLICY_REVIEW` دارد.
- پنج alternate record در دو Scale ثبت شد که فقط دو توالی Pivot یکتا را نشان می‌دهد؛ هر دو از نوع correction سه‌موجی‌اند و هیچ kind=3 Triangle alternate نگهداری نشده است. یک توالی جایگزین `46871,46877,46911,47237` نیز به‌دلیل SHORT/NO_CANDIDATE در دو child، provisional است.

### علت دقیق POLICY_REVIEW
در Source، `ValidateCorrectionSubstructure` وقتی A3 معتبر و A5 نامعتبر است، `variant=2` انتخاب می‌کند. سپس `ClassifyCorrection` برای variant2/0 فقط در صورت `ratio2>=0.90` آن را Flat طبقه‌بندی می‌کند؛ این Candidate با `ratio2=0.726885` زیر این مرز است. Zigzag نیز به variant1 و A5 motive interpretation نیاز دارد. بنابراین Candidate در طبقهٔ عمومی `EW_PAT_CORRECTION` می‌ماند و `PolicyPatternBit=0` می‌شود. `CEWSubResolver` برای PatternBit صفر، Candidate را unresolved و `POLICY_REVIEW` می‌کند.

نکتهٔ مهم: Policy خود Triangle E در این درخواست `ALLOW` است، نه REVIEW. چون `enableTriangles=true`، modeMask شامل Triangle بوده و آن mode در هر سه Scale تلاش شده، اما هیچ raw Triangle candidate نساخته است. پس این مورد «منع Triangle E توسط Policy» نیست؛ «عدم طبقه‌بندی Candidate ABC به Zigzag/Flat و نبود Triangle candidate در replay محدود» است.

### تصمیم
این نتیجه، وضعیت فعلی Candidate مشاهده‌شده را توضیح می‌دهد؛ اما اثبات exhaustive نبودن تمام فضای جست‌وجو نیست. هیچ threshold، از جمله Flat retracement=0.90، و هیچ Pattern permission تغییر نمی‌کند. G3:E تا یافتن Candidate متمایز با endpoint دقیق و Pattern مجاز unresolved می‌ماند.

Evidence: `research_artifacts/G3_E_CLASSIFICATION_RCA_20261231.txt`.
