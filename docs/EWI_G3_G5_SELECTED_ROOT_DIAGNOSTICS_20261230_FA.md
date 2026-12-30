# گزارش تکمیلی Regression و تفکیک Root منتخب از Refinement — ۳۰ دسامبر ۲۰۲۶

## ۱. اصلاح ضروری در تفسیر Return بیست‌وچهارماهه

در Full Return ثبت‌شده در GitHub، مقدار زیر گزارش شده است:

\`rootLegValidationBasis=ROOT_REFINEMENT_ATTEMPT\`

بنابراین فیلد قدیمی \`rootLegValidationDetail\` مربوط به تلاش Refinement است که انتخاب نشده؛ این فهرست را نمی‌توان به هفت موج نامعتبر Root نگه‌داشته‌شده نسبت داد. در همان Return، فیلدهای مستقل \`selectedRootLegValidationDetail\` و \`rootRefinementAttemptLegValidationDetail\` هنوز وجود نداشتند. در نتیجه، Trace قبلی روی بازه‌های G3 و G5 برای بررسی رفتار Resolver مفید است، اما اثبات نمی‌کند این Parent labelها هویت هفت موج unresolved در Root منتخب همان Full هستند.

این تمایز از این گزارش به بعد صریح نگه داشته می‌شود.

## ۲. بررسی مسیر Source برای تشخیص مستقل دو جمعیت

در \`CEWElliottAnalysisEngine::Run\`:

- جزئیات Root منتخب از \`selectedWaves\` ساخته می‌شود و در \`selectedRootLegValidationDetail\` قرار می‌گیرد.
- جزئیات تلاش Refinement از Snapshot مستقل \`rootVerificationWaves\` ساخته می‌شود و در \`rootRefinementAttemptLegValidationDetail\` قرار می‌گیرد.
- فیلد قدیمی \`rootLegValidationDetail\` با مبنای گزارش‌شدهٔ \`rootLegValidationBasis\` سازگار می‌ماند؛ اگر Snapshot تلاش موجود باشد، این فیلد به همان تلاش اشاره می‌کند.
- Histogram هر دو جمعیت نیز جداگانه محاسبه و در Summary چاپ می‌شود.

در \`CEWWaveOutputBuilder::AppendLeaf\`، برای Countهای Impulse، Correction و ساختار پنج‌موجی، دادهٔ اعتبارسنجی هر جزء فقط وقتی به Wave خروجی منتقل می‌شود که \`legValidationChecked\` آن جزء فعال باشد. در نتیجه ماسک کلی Parent جای علت مستقل A/B/C را نمی‌گیرد.

## ۳. Regressionهای محدود

سه بخش مورد توافق در Foundation test پوشش داده شدند:

۱. **G3:E — مرز A3-only / Flat:** وقتی فقط A3 زیرساختار A را تأیید می‌کند و نسبت بازگشت B برابر \`0.726885\` است، Variant=2 به‌تنهایی Flat معتبر ایجاد نمی‌کند. خروجی همچنان \`EW_PAT_CORRECTION\` عمومی و \`PolicyPatternBit=0\` است. هیچ شرط ۹۰٪ سست نشده است.

۲. **G3:A و G3:C — علت‌های زیرموج:** در G3:A وجود Candidate اصلاحی والد همراه با \`NO_CANDIDATE\` در B حفظ می‌شود؛ این با نبود Candidate والد یکی نیست. در G3:C، زیرموج A با \`SHORT\` ثبت می‌شود، در حالی‌که B و C معتبر باقی می‌مانند.

۳. **G5 — خروجی A/B/C:** آزمون \`AppendLeaf\` سه علت مستقل \`SHORT\`، \`NO_CANDIDATE\` و \`POLICY_REVIEW\` را برای A/B/C نگه می‌دارد و ماسک مشترک Parent را به جای آن‌ها کپی نمی‌کند. این تست انتقال داده در سطح Wave output است؛ به‌تنهایی اجرای کامل Full 24M یا اثبات هویت G5 در Root منتخب نیست.

## ۴. آزمون Engine-level برای selected Root در برابر Refinement ردشده

برای پوشش لایه‌ای که تست \`AppendLeaf\` به‌تنهایی بررسی نمی‌کرد، Regression مستقلی در Foundation test اضافه شد. این بخش از Fixture آزمایشی ۲۴۰ کندلی deterministic با بودجهٔ Validation محدود استفاده می‌کند؛ دادهٔ آن مصنوعی است و نباید با HF یا بازار واقعی اشتباه گرفته شود.

در این Fixture، Engine وضعیت \`ATTEMPT_RESULT_NOT_SELECTED\` را تولید می‌کند. آزمون سپس بررسی می‌کند:

- \`selectedRootLegValidationDetail\` خالی نیست؛
- \`rootRefinementAttemptLegValidationDetail\` خالی نیست؛
- این دو Detail با هم تفاوت دارند؛
- \`rootLegValidationDetail\` با مبنای اعلام‌شدهٔ Refinement سازگار است؛
- Histogramهای منتخب و تلاش ردشده مستقل‌اند؛
- Summary هر دو فیلد را جداگانه صادر می‌کند.

در خروجی کنترل‌شدهٔ همین Fixture، Detail منتخب برای چند موج دارای \`BUDGET\` است، در حالی‌که Detail تلاش ردشده \`BUDGET|NO_CANDIDATE\` را نگه می‌دارد. این اختلاف نشان می‌دهد Engine دو جمعیت را با هم اشتباه نمی‌گیرد.

این Regression صحت جداسازی دو مسیر تشخیصی در Engine را ثابت می‌کند؛ اما چون Fixture مصنوعی و کوچک است، جای Full واقعی 24M را نمی‌گیرد و هویت هفت موج unresolved در Return قبلی را مشخص نمی‌کند.

## ۵. نتایج Build و تست

روی درخت پژوهشی بازسازی‌شدهٔ v0.2.139 با Patch chain ثبت‌شده و تغییرات تشخیصی per-leg:

- Build هدف \`ew_v17014_foundation_tests\`: PASS.
- اجرای \`ew_v17014_foundation_tests\`: PASS.
- CTest: **۶ از ۶ PASS**.
- Fixture مستقل واقعی XAUUSD D1 با ۸۲ کندل نیز در مجموعهٔ Foundation بارگذاری و بررسی شده است؛ این Fixture برای Regression جداسازی Root منتخب/Refinement استفاده نشده است.

هیچ Full 24M، ماتریس Lookback، Parity، DLL، MetaEditor یا MT5 runtime دوباره اجرا نشد.

## ۶. محدودهٔ تغییر و پذیرش

- قواعد Elliott، آستانهٔ Flat، Validation acceptance، Root ranking، انتخاب Root، budgetها و ABI تغییر نکردند.
- تغییر per-leg فقط علت اعتبارسنجی A/B/C را برای Waveهای خروجی نگه می‌دارد.
- فیلدهای Root منتخب و Refinement هر دو diagnostics هستند و جمعیت‌های جدا را گزارش می‌کنند.
- Release رسمی \`v0.2.139\` و ABI \`0x00020009\` دست‌نخورده‌اند.
- Root / Count Lineage acceptance همچنان **OPEN** است.
- هویت unresolvedهای Root منتخب در Full 24M قبلی هنوز از آن Return قابل بازیابی نیست؛ آن Return قبل از چاپ فیلد مستقل Root منتخب ساخته شده بود. برای ادامه باید راهی محدود و قابل‌بازتولید برای خواندن/بازسازی همان Root منتخب پیدا شود؛ تکرار Full 24M بدون توجیه تازه انجام نمی‌شود.
- وضعیت G6 با \`CONTAINING_PATTERN_IN_PROGRESS\` جدا از failureهای Resolver حفظ می‌شود.

## ۷. مصنوعات بازتولید

- \`research_artifacts/EWI_CORRECTION_PER_LEG_DIAGNOSTICS_20261230.patch\` — تغییر ثبت per-leg در Correction و انتقال آن در \`AppendLeaf\`.
- \`research_artifacts/EWI_SELECTED_ROOT_DETAIL_REGRESSION_20261230.patch\` — آزمون Engine-level برای جدا بودن Detail منتخب و Refinement ردشده؛ پیش‌نیاز آن همان Source/Test baseline بازسازی‌شدهٔ post-Patch-11 و per-leg است.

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
