# تحلیل Full Return بیست‌وچهارماهه پس از Patch 11 بازپایه‌گذاری‌شده — ۳۰ دسامبر ۲۰۲۶

## خلاصهٔ تصمیم

Full جدید از نظر اجرای ابزار، Build و تست‌ها کامل است؛ اما **Root / Count Lineage پذیرفته نشده است**. مزیت اصلی این Return آن است که جزئیات Root نگه‌داشته‌شده از تلاش Root-refinement جدا شده و شمارنده‌های تشخیصی دیگر سرریز منفی ندارند. بررسی سورس دقیق نشان می‌دهد هفت ردیف غیرمعتبر Root یک علت واحد ندارند: سه زیرموج مستقل unresolved در G3، سه ردیف G5 که ماسک مشترک Parent اصلاحی را به ارث برده‌اند، و یک W1 داخل الگوی بالادستیِ هنوز در حال تشکیل.

فایل ورودی این گزارش در ریشهٔ مخزن نگهداری می‌شود:
`EWI_24M_FULL_RETURN.zip`
Git blob SHA: `f7e25913fdc338df821185a378e79779e8c763b4`
آرشیو ۷ فایل دارد و CRC32 هر هفت Entry هنگام دریافت و استخراج تأیید شد. این SHA، Git blob SHA فایل است و نباید به‌عنوان SHA-256 خود ZIP معرفی شود.

## ۱. داده و صحت اجرای Full

- Dataset: `CarlosSilva1/xauusd-ticks`، revision `d14fc64dc3b0452732e60662d94b500a6bb3d534`، مجوز اعلام‌شده `CC-BY-4.0`.
- XAUUSD M15، تعداد `52,982` کندل، از `2024-02-18T23:00:00Z` تا Snapshot برابر `2026-05-18T00:00:00Z`.
- Warm-up از `2024-02-18T00:00:00Z` و شروع Analysis از `2024-05-18T00:00:00Z`.
- CSV SHA-256: `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`.
- تعداد شکاف‌های بیش از ۴۵ دقیقه: 579؛ بزرگ‌ترین شکاف: 263,700 ثانیه. Synthetic bars، interpolation، resampling و gap-fill همگی صفر.
- پیکربندی: LEGACY، `topSens=0.1`، `subSens=0.16`، `minSwingBars=2.5`، causal calibration برابر 90 روز، و سقف‌های `maxSubTests/maxAnchors/maxCandidatesPerLeg=0`.
- Snapshot: `success=1`، `validationComplete=1`، `searchComplete=1`، `status=OK`. پایان Probe: `success=1`، `searchComplete=1`، `incomplete=0`.
- Release configure/build موفق؛ CTest برابر `6/6 PASS`، شامل Legacy real-market، Registry ABI، Alternate Count، Analysis ABI، Sub Resolver chronology و Legacy causal calibration.

این PASSها، موفقیت فنی اجرای Probe را نشان می‌دهند؛ به‌تنهایی پذیرش ساختارهای Elliott یا Count Lineage نیستند.

## ۲. Root منتخب در برابر Root-refinement

وضعیت `rootVerificationStatus=ATTEMPT_RESULT_NOT_SELECTED` به معنی نبود Root منتخب نیست. مطابق منطق Source، ابتدا `best` انتخاب می‌شود و سپس تلاش Refinement انجام می‌شود؛ تلاش دوم فقط با بهبود معیار Validation یا با Validation برابر و امتیاز تعدیل‌شدهٔ بهتر جای Root قبلی را می‌گیرد.

**Root نگه‌داشته‌شده:**
- Completed legs: 20
- Validated: 13
- Candidate unresolved: 6
- Containing pattern in progress: 1
- Unvalidated کل: 7

جزئیات Root منتخب:
- G3:A، bars 43953–44189 — `CANDIDATE_UNRESOLVED`
- G3:C، bars 45993–46205 — `CANDIDATE_UNRESOLVED`
- G3:E، bars 46871–47237 — `CANDIDATE_UNRESOLVED`
- G5:A، bars 51101–51840 — `CANDIDATE_UNRESOLVED`
- G5:B، bars 51840–52026 — `CANDIDATE_UNRESOLVED`
- G5:C، bars 52026–52125 — `CANDIDATE_UNRESOLVED`
- G6:W1، bars 52125–52614 — `CONTAINING_PATTERN_IN_PROGRESS`

**تلاش Refinement که انتخاب نشد:**
- Completed legs: 20
- Validated: 13
- Candidate unresolved: 7
- `rootRefinementAttempts=1`، `rootRefinementImproved=0`.

فیلد legacy به نام `rootLegValidationDetail` هنوز جزئیات Attempt را نشان می‌دهد و `rootLegValidationBasis=ROOT_REFINEMENT_ATTEMPT` این موضوع را تصریح می‌کند. برای Root پذیرفته‌نشده/نگه‌داشته‌شده، فقط `selectedRootLegValidationDetail` مرجع صحیح است. فهرست unresolvedهای Attempt نباید به Root منتخب نسبت داده شود.

## ۳. تفسیر Source-level هفت ردیف غیرمعتبر Root

کدهای بازسازی‌شده با همان Base v0.2.139 و زنجیرهٔ Patchهای 01–11 بررسی شدند؛ این بررسی Source پژوهشی/تشخیصی است و Release رسمی را تغییر نمی‌دهد.

### G3 — سه زیرموج مجزا در Running Triangle

در خروجی WAVE، الگوی گروه G3 مقدار Pattern برابر 12 دارد؛ در enum Source، مقدار 12 برابر `EW_PAT_TRIANGLE_RUNNING` است. این ساختار پنج‌جزئی از مسیر Five-Leg validation عبور می‌کند.

در `CEWPatternValidator::FiveLegValid`، برای هر جزء نتیجهٔ Resolver جداگانه ذخیره می‌شود. `EW_SUB_UNRESOLVED_CANDIDATE (-5)` به ماسک `CANDIDATE_UNRESOLVED (r16)` تبدیل می‌شود. بنابراین G3:A، G3:C و G3:E سه زیرموج مستقل‌اند که Resolver برای آن‌ها نتیجهٔ قطعی ساختاری نداده است؛ G3:B و G3:D در Root به‌صورت معتبر ثبت شده‌اند.

ماسک r16 به‌تنهایی علت نهایی -5 را روشن نمی‌کند. این حالت می‌تواند از نتیجهٔ Candidate provisional/unresolved یا تبدیل statusهای خاص در لایهٔ Resolver/Policy ناشی شود. از این Return نمی‌توان نتیجه گرفت که هیچ Candidate وجود ندارد؛ شمارندهٔ `NO_CANDIDATE` در ردیف منتخب برای این سه مورد ثبت نشده است.

### تطبیق C مشترک با Lookbackهای تاریخی

G3:C در Return فعلی، 212 کندل M15 از `2026-01-28 23:30 UTC` تا `2026-02-02 06:30 UTC` را پوشش می‌دهد. این دقیقاً همان Segment مشترکی است که در RCA قبلی Count Lineage در پنجره‌های 3Y/4Y به‌صورت C از G1 و در 5Y به‌صورت C از G2 ثبت شده بود؛ در Full فعلی همان بازه به‌صورت G3:C ظاهر می‌شود.

این تطبیق نشان می‌دهد unresolved بودن همین حرکت بازار در چند Context تکرار شده، اما شمارهٔ Group و Parent بالادستی ثابت نیست. یکسان‌بودن Label=C به‌تنهایی اثبات نمی‌کند که Parent identity یا Degree یکسان مانده است. این شاهد باید در trace بعدی به‌عنوان Segment مشترک استفاده شود، نه اینکه Groupهای مختلف بدون تطبیق Parent/Child ادغام شوند. مرجع تاریخی: [RCA زنجیرهٔ Count و آزمایش Pivot Time Index](COUNT_LINEAGE_RCA_PIVOT_INDEX_20261225_FA.md).

### G5 — ماسک مشترک Parent اصلاحی، نه سه خطای مستقل اثبات‌شده

G5 سه‌جزئی A/B/C از مسیر `kind=2` عبور می‌کند. `ValidateCorrectionSubstructure` وضعیت کلی اصلاح را از آزمون A (مقایسهٔ فرضیه‌های motive-5/corrective-3) و درخواست‌های B و C می‌سازد. اگر ساختار اصلاحی در سطح Parent unresolved بماند، `CEWWaveOutputBuilder::AppendLeaf` برای `kind=2` ماسک Parent را به هر سه Wave A/B/C کپی می‌کند؛ برخلاف kind=1 و kind=3 که در صورت وجود نتیجهٔ per-leg، ماسک همان جزء را جایگزین می‌کنند.

در نتیجه سه ردیف G5 با r16 نشان‌دهندهٔ یک وضعیت unresolved در Parent اصلاحی هستند؛ از این سه ردیف نمی‌توان به‌تنهایی نتیجه گرفت که A و B و C هر سه مستقلاً شکست خورده‌اند. لازم است خروجی مستقیم درخواست‌های A5، A3، B و C و درخواست‌های بازگشتی هرکدام ثبت شود.

### G6:W1 — جزء تکمیل‌شده در الگوی بالادستیِ در حال تشکیل

گزارش WAVE، موج G6:W2 را در حال تشکیل نشان می‌دهد. در `CEWCountOfferer::Offer` وقتی Parent از نوع impulse/correction/five-leg در وضعیت `state=0` باشد، برای Parent ناتمام reason mask برابر `CONTAINING_PATTERN_IN_PROGRESS (r1024)` اعمال می‌شود. W1 خودش از نظر بازه یک جزء پایان‌یافته است، اما الگوی بزرگ‌تری که در آن قرار دارد هنوز کامل نیست. این علامت به‌تنهایی خطای Resolver یا نبود Candidate نیست؛ بااین‌حال برای پذیرش Root کامل، این وابستگی ناتمام باید جداگانه حل/تأیید شود.

### معنی فیلد other=13

در `BuildRootLegValidationReasonHistogram` مقدار `other` برای mask صفر یا برخی reasonهای خاص/ناشناخته شمرده می‌شود. در این Snapshot تعداد آن 13 و برابر تعداد Root legهای Validated است؛ بنابراین نباید آن را 13 خطای ناشناخته تلقی کرد.

## ۴. شمارنده‌ها و Calibration

- `TOP_LEVEL_DISCOVERY requests=8,159,260,294`، `validationStarted=93,281,072`، `budgetStops=0`.
- `SELECTED_ROOT_VERIFICATION requests=35,540,578`، `validationStarted=565,169`، `budgetStops=0`.
- `CHILD_HIERARCHY requests=8,890,315`، `validationStarted=293,395`، `budgetStops=0`.
- شمارنده‌های جدید 64-bit مثبت/غیرمنفی‌اند؛ مقادیر منفی ناشی از overflow در گزارش قبلی تکرار نشده است.
- 3,972 Pivot تأییدشده، 3,972 کالیبراسیون علّی کامل و `lookaheadBars=0 با calibrationDays=90 ثبت شده است.

این نتیجه فقط کامل‌بودن Metadata کالیبراسیون را در همین Context ثابت می‌کند. تنها یک Snapshot اجرا شده و هیچ آزمون دوگسترشی Context با fingerprint ثابت در این Full وجود ندارد؛ پس پایداری Count نسبت به تغییر Lookback هنوز اثبات نشده است.

## ۵. Target و Trade

- `targets=0` و `targetRecords=0`: هیچ سطح هدفی از این Snapshot خارج نشده است؛ در نتیجه این اجرا Projection/Target acceptance را ثابت نمی‌کند.
- اجرا صریحاً `SUPPRESSED_ANALYSIS_ONLY` بوده و `TradeAdvisor` عمداً suppress شده است. `tradeAvailable=0`، `tradeValid=0` و Geometry نیز ارزیابی نشده است.
- بنابراین این Full نه PASS و نه FAIL برای Trade Geometry محسوب می‌شود؛ آن Gate اجرا نشده است.

## ۶. نتیجه و گام بعد

**نتیجهٔ پذیرش:** اجرای Full و C++ build/tests از نظر فنی PASS؛ Root/Count Lineage همچنان OPEN؛ Target/Projection بدون خروجی و Trade Geometry اجرا نشده است.

گام بعدی باید به یک trace محدود و هدفمند روی همین دو ساختار selected-root متمرکز باشد، نه اجرای دوبارهٔ ماتریس Lookback یا Full بدون علت:
1. برای G3 Running Triangle، درخواست‌های زیرساختاری A/C/E و زنجیرهٔ Resolver بازگشتی‌شان ثبت شوند.
2. برای G5 correction، نتایج مستقل A-motive5، A-corrective3، B و C به‌همراه status و وضعیت cache/policy ثبت شوند تا ماسک جمع‌شدهٔ Parent به علت مستقیم تفکیک شود.
3. برای G6، lineage موج W1 تا Parent impulse در حال تشکیل بررسی شود؛ این وضعیت با candidate-unresolved یکی گرفته نشود.
4. لاگ محدود trace باید Parent pattern، label/role، start/end bars، validation depth، policy status، cache/provisional-cache result، Resolver status و علت تبدیل status را ثبت کند. این کار فقط در Source پژوهشی و بدون تغییر قوانین Elliott، ranking، انتخاب Root، ABI یا Release انجام شود.
5. پس از روشن‌شدن lineage، گیت پایداری Count همچنان نیازمند Root کاملاً معتبر و دو گسترش متوالی Context با fingerprint یکسان و بدون Timeout/Resource exhaustion است.

تا قبل از این trace، هیچ‌یک از thresholdها، قواعد Elliott، ranking یا سیاست Root برای «رفع» r16 تغییر داده نشود. تکرار Parity/Smoke/MT5 gate تأییدشدهٔ v0.2.139 نیز لازم نیست.

## ۷. مرز آثار

- این تحلیل بر ZIP تازهٔ موجود در GitHub انجام شد؛ فایل قدیمی هم‌نام در Library، Return روز قبل است و مرجع این سند نیست.
- گزارش ZIP در ریشهٔ مخزن ذخیره است؛ Base source و Kit اصلاح‌شده در Library بازیابی شدند، اما هنوز به‌عنوان ZIP کامل در GitHub Release asset ثبت نشده‌اند.
- هیچ تغییری در سورس Production، ABI `0x00020009` یا Release رسمی `v0.2.139` ایجاد نشده است.
