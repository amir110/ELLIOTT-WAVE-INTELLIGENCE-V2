# ممیزی یکپارچه Parent / Anchor در Root منتخب — ۳۰ دسامبر ۲۰۲۶

## مبنای ممیزی

- Full Return اصلی: SHA-256 لاگ `6889d5c5899ff2e7ba1f80a1feab8a38b6a6dcd2daec5c2f3fd6440605037b95`.
- دادهٔ canonical: HF XAUUSD M15، 52,982 کندل، SHA-256 `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`.
- Release مرجع: `v0.2.139` / ABI `0x00020009`.
- هیچ Full 24M یا ماتریس Lookback دوباره اجرا نشده است. علت‌های زیرساختی G3/G5/G6 از Focused COLD_REPLAY هستند و نباید Cache history آن‌ها با Full اصلی یکی فرض شود.

## Anchor آغاز زنجیره

Anchor منتخب از اولین موج خروجی و مسیر `RunChainForAnchor` بازسازی شد:

- Bar: `27712`
- Pivot: HIGH
- Price: `3499.915`
- Extreme time: `2025-04-22T06:15:00Z`
- Confirmation time: `2025-04-22T13:30:00Z`

اولین Segment یعنی G1:A از همین Anchor آغاز می‌شود. ساختارهای Root بعدی به‌صورت زنجیرهٔ پیوسته‌ای از مرزهای Swing تأییدشده پیش می‌روند.

## Parent chain و وضعیت اعتبارسنجی

| Group | Parent / Pattern | اجزای کامل | معتبر در Full منتخب | وضعیت |
|---|---|---:|---:|---|
| G1 | Zigzag | A/B/C | 3/3 | تأییدشده |
| G2 | Impulse | 1/2/3/4/5 | 5/5 | تأییدشده |
| G3 | Running Triangle | A/B/C/D/E | 2/5 | A/C/E unresolved |
| G4 | Running Flat | A/B/C | 3/3 | تأییدشده |
| G5 | Correction | A/B/C | 0/3 | هر سه unresolved |
| G6 | Impulse | W1 کامل؛ W2 در حال تشکیل | 0/1 برای W1 | W1 unresolved؛ W2 in-progress |

جمع Root منتخب:
- Completed legs: **20**
- Validated legs: **13**
- Unvalidated legs: **7**

این دقیقاً با indexهای گمشدهٔ WAVE در بردار منتخب برابر است: `8, 10, 12, 16, 17, 18, 19`. ۱۳ index معتبر با ۱۳ WAVE منتشرشده، index-by-index تطبیق دارند.

## هندسهٔ Segmentهای Parent

| Group / Leg | Bar range | مرزهای Pivot |
|---|---:|---|
| Anchor / G1:A | 27712–28379 | 138 → 143 |
| G1:B | 28379–28691 | 143 → 144 |
| G1:C | 28691–29275 | 144 → 147 |
| G2:1 | 29275–31266 | 147 → 154 |
| G2:2 | 31266–32168 | 154 → 155 |
| G2:3 | 32168–39588 | 155 → 198 |
| G2:4 | 39588–41745 | 198 → 211 |
| G2:5 / آغاز G3 | 41745–43953 | 211 → 218 |
| G3:A | 43953–44189 | 218 → 221 |
| G3:B | 44189–45993 | 221 → 230 |
| G3:C | 45993–46205 | 230 → 241 |
| G3:D | 46205–46871 | 241 → 248 |
| G3:E | 46871–47237 | 248 → 251 |
| G4:A | 47237–48038 | 251 → 252 |
| G4:B | 48038–49422 | 252 → 263 |
| G4:C | 49422–51101 | 263 → 272 |
| G5:A* | 51101–51840 | 272 → 273 |
| G5:B* | 51840–52026 | 273 → 274 |
| G5:C* | 52026–52125 | 274 → 275 |
| G6:W1* | 52125–52614 | 275 → 276 |

* برچسب این چهار موج از هم‌ترازی slot و Root refinement detail بازسازی شده است؛ چون WAVE نامعتبر، label را در Full قدیمی چاپ نکرده است. Bar geometry از مرزهای پیوسته و Pivotهای Root تأیید می‌شود.

۲۰ Segment کامل زنجیره بدون gap یا overlap هستند. ۲۱ Pivot مرزی با Full Pivot Ledger و CSV HF تطبیق داده شدند: پنجرهٔ Calibration کامل، lookahead صفر، Confirmation پس از Extreme و قیمت دقیقاً برابر High/Low کندل.

## علت‌های مستقیم در Focused Resolver replay

### G3 — Running Triangle

- **A (43953–44189):** Candidate وجود دارد؛ جزء داخلی اول `SHORT`، جزء دوم `NO_CANDIDATE` و جزء سوم معتبر است.
- **C (45993–46205):** Candidate وجود دارد؛ فقط جزء داخلی اول `SHORT` است و دو جزء دیگر معتبرند.
- **E (46871–47237):** Candidate وجود دارد و هر سه جزء داخلی معتبرند؛ اما Variant=2 / A3-only با `ratio2=0.726885` به `POLICY_REVIEW` می‌رسد. این مرز Classification/Policy است، نه شکست زیرساختار. شرط Flat برابر 90% بدون تغییر حفظ می‌شود.
- B و D در Full منتخب معتبرند.

### G5 — Correction

- **A (51101–51840):** Candidateهای Motive-5 و Corrective-3 وجود دارند؛ Motive-5 با `NO_CANDIDATE` در Validation mask حل‌نشده است. در Candidate چهار نقطه‌ای Corrective-3، Leg1 و Leg3 معتبرند و Leg2 به `NO_CANDIDATE` می‌رسد.
- **B (51840–52026):** Candidate چهار نقطه‌ای وجود دارد؛ Leg1 معتبر و Leg2/Leg3 هر دو `NO_CANDIDATE` هستند. SHORTهای ثبت‌شده فقط در درخواست‌های nested فرعی‌اند و علت مستقیم Parent B نیستند.
- **C (52026–52125):** درخواست مستقیم سه‌Scale Candidate برنمی‌گرداند؛ `NO_CANDIDATE`.
- وضعیت‌های مستقیم Parent در COLD_REPLAY: A و B برابر `CANDIDATE_UNRESOLVED`؛ C برابر `NO_CANDIDATE`.

### G6 — Impulse

- **W1 (52125–52614):** Candidate Impulse شش‌نقطه‌ای دارد؛ اما زیرموج‌های داخلی 1، 2، 3 و 5 به `NO_CANDIDATE` می‌رسند و زیرموج 4 معتبر است. بنابراین W1 Candidate دارد ولی ساختار داخلی آن تأیید کامل نشده است.
- **W2 (52614–52944):** در Full منتخب in-progress با reason `CONTAINING_PATTERN_IN_PROGRESS` (1024) است. این وضعیت باید از unresolved شدن W1 جدا بماند.

## تمایز شواهد و محدودیت‌ها

۱. هندسه و هفت slot نامعتبر در Root منتخب از indexهای WAVE، تطبیق ۱۳ موج معتبر، Anchor و Pivot stream بازسازی شده‌اند.

۲. Full قدیمی فیلد مستقل Reasonهای selected Root را چاپ نکرده است. بنابراین Reasonهای تفصیلی G3/G5/G6 از COLD_REPLAY و Refinement detail هستند؛ این Reasonها را نباید به‌عنوان mask ثبت‌شدهٔ Full منتخب معرفی کرد.

۳. Focused replay cache سرد و مستقل دارد. تعداد/ترتیب CACHE_HIT و CACHE_MISS آن، Full run اصلی را بازسازی نمی‌کند.

۴. Trace تشخیصی G6 فقط در Source پژوهشی گسترش یافت. Production، ABI، Ruleها، Root ranking و Root selection تغییر نکردند.

## تصمیم پذیرش و گام بعد

- Parent/Anchor geometry: **بازسازی‌شده و از نظر pivot-boundary پیوسته**
- علت‌های مستقیم G3/G5/G6: **در Focused replay تفکیک‌شده**
- Root / Count Lineage acceptance: **OPEN**؛ هفت موج کامل هنوز از نظر ساختار فرزند تأیید نشده‌اند.
- Two-Context Count fingerprint gate: **هنوز اجرا نشود**؛ پیش‌شرط آن Root کاملاً معتبر است.
- Target / Projection: در Full قبلی `targets=0`؛ پذیرش باز است.
- Trade Geometry / TradeAdvisor: در Full قبلی `SUPPRESSED_ANALYSIS_ONLY` و NOT RUN.

گام بعدی مطابق Worklog: حفظ جزئیات per-leg در خط اصلی و بررسی Root acceptance روی همین Parent/Anchorهای مشخص؛ بدون تغییر قواعد و بدون Full 24M تکراری تا وقتی ضرورت مشخصی ایجاد نشده باشد.

## شواهد بازتولید

- `docs/EWI_G3_G5_SELECTED_ROOT_DIAGNOSTICS_20261230_FA.md`
- `research_artifacts/SELECTED_ROOT_UNRESOLVED_IDENTITY_20261230.txt`
- `research_artifacts/ROOT_ATTEMPT_PIVOT_BOUNDARY_VERIFICATION_20261230.txt`
- `research_artifacts/G3_FOCUSED_TRACE_EVIDENCE_20261230.txt`
- `research_artifacts/G5_FOCUSED_TRACE_EVIDENCE_20261230.txt`
- `research_artifacts/G6_FOCUSED_TRACE_EVIDENCE_20261230.txt`


## ضمیمه — نتیجهٔ تکمیلی Trace17 برای G5:A و وضعیت Parent-level

Focused replay روی بازهٔ کامل Root A (51101–51840) روشن کرد که Candidate شش‌نقطه‌ای Leading Diagonal از نظر هندسه وجود دارد، اما per-leg validation کامل نیست:

- جزء 1 و 4 در نقش‌های موتیو/اصلاحی موردنیاز Candidate ندارند؛ جزء 2 نیز در نقش اصلاحی Candidate ندارد.
- برای جزء 3، جست‌وجوی موتیو/Impulse مخصوص Wave3 هیچ Candidateی نمی‌دهد. جست‌وجوی جداگانهٔ اصلاحی همان Segment یک ABC معتبر پیدا می‌کند، ولی این ABC نمی‌تواند به‌جای زیرساختار Wave3 در Leading Diagonal استفاده شود.
- جزء 5 Candidate ایمپالس معتبر دارد و هر پنج زیرموجش تأیید شده‌اند.
- یک Leading Diagonal کامل‌تر از نظر per-leg تا bar=51741 و یک Correction سه‌موجی تا همان bar دیده می‌شود؛ اما Root A در bar=51840 پایان می‌یابد، پس این دو Candidate کوتاه‌تر کل Root leg را پوشش نمی‌دهند.
- Candidate اصلاحی جایگزین با endpoint=51840 نیز در جزء میانی 51527–51565، `NO_CANDIDATE` دارد.

### جمع‌بندی Root-level

| بخش | وضعیت در Full منتخب / شواهد محدود | مانع باقی‌مانده |
|---|---|---|
| G1 Zigzag | 3/3 معتبر | ندارد |
| G2 Impulse | 5/5 معتبر | ندارد |
| G3 Running Triangle | B/D معتبر؛ A/C/E unresolved | دو زیرساختار ناقص و یک Policy/Classification mismatch |
| G4 Running Flat | 3/3 معتبر | ندارد |
| G5 Correction | A/B unresolved؛ C بدون Candidate مجاز | A در endpoint کامل هیچ تفسیر کامل ندارد؛ B دو child no-match؛ C motive-only no-match |
| G6 Impulse | W1 unresolved؛ W2 in-progress | W1 زیرساختار کامل ندارد؛ W2 وضعیت in-progress مستقل است |

Root منتخب همچنان 20 completed / 13 validated / 7 unresolved است. این گزارش علت‌های Focused COLD_REPLAY را به Full تاریخی تبدیل نمی‌کند و ReasonMask اختصاصی selected Root را بازسازی‌شده فرض نمی‌کند.

**تصمیم:** Root/Count Lineage هنوز OPEN است؛ گیت دو-Context اجرا نشود، چون Root کامل و معتبر نیست. هیچ Threshold، Pattern permission، Elliott rule، Root ranking یا ABI برای رفع این وضعیت تغییر نکند. Full 24M نیز فعلاً تکرار نشود.
