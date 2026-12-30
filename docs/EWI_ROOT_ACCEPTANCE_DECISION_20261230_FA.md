# تصمیم‌نامهٔ Root Acceptance و الزامات بستن Count Lineage — ۳۰ دسامبر ۲۰۲۶

## وضعیت مرجع

- Full منتخب: 20 completed / 13 validated / 7 unresolved.
- Release مرجع: v0.2.139 / ABI 0x00020009.
- دادهٔ Full: HF XAUUSD M15، CSV SHA-256 = 2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff.
- هیچ Full 24M یا آزمون طولانی در این مرحله اجرا نشده است.

## Source policy که مبنای تفسیر Root است

قواعد نقش‌های ساختاری در Source چنین‌اند:

- Impulse Wave 1: Impulse یا Leading Diagonal.
- Impulse Wave 2: خانوادهٔ اصلاحی، به‌جز Triangle مستقل (Triangle فقط در موقعیت Combination مربوط).
- Impulse Wave 3: فقط Impulse؛ Diagonal مجاز نیست.
- Impulse Wave 4: خانوادهٔ اصلاحی شامل Triangle.
- Impulse Wave 5: Impulse یا Ending Diagonal.
- Zigzag A: motive five یا Leading Diagonal؛ B اصلاحی؛ C motive five یا Ending Diagonal.
- Flat A/B اصلاحی؛ C motive five یا Ending Diagonal.
- Unclassified Correction A با وضعیت REVIEW دو فرضیهٔ Zigzag-A پنج‌موجی و Flat-A سه‌موجی را حفظ می‌کند؛ B اصلاحی است؛ C motive five یا Ending Diagonal است.
- Triangle A تا E به‌طور معمول اصلاحی سه‌موجی‌اند؛ در صورت فعال بودن قابلیت Triangle، فقط E می‌تواند Triangle تو‌در‌تو را نیز بررسی کند.
- Leading Diagonal: اجزای کنشی فرد می‌توانند motive five یا corrective three باشند؛ اجزای واکنشی زوج corrective three هستند. Nested diagonal در این اجزا مجاز نیست.

این جدول مبنای پذیرفتن/ردکردن Candidateهای موجود است؛ نباید Mode یا Pattern نامجاز را صرفاً برای کم‌کردن unresolvedها به یک نقش تحمیل کرد.

## ماتریس Root منتخب

| Slot | Parent / Leg | بازهٔ Bar | وضعیت مشاهده‌شده | معیار لازم برای PASS |
|---:|---|---:|---|---|
| 8 | G3:A | 43953–44189 | Candidate اصلاحی هست؛ childها SHORT / NO_CANDIDATE / valid | هر سه child اصلاحی در بازه و نقش درست تأیید شوند |
| 10 | G3:C | 45993–46205 | Candidate اصلاحی هست؛ child اول SHORT؛ دو child بعدی valid | child اول باید ساختار اصلاحی معتبر و حداقل طول مجاز داشته باشد |
| 12 | G3:E | 46871–47237 | childها valid؛ Variant=2 و ratio2=0.726885؛ generic correction با patternBit=0 و POLICY_REVIEW | Classification باید با یک Elliott pattern مجاز و شواهد کافی سازگار شود؛ Flat threshold=0.90 بدون دلیل مستقل کاهش نیابد |
| 16 | G5:A | 51101–51840 | Leading Diagonal شش‌نقطه‌ای هست؛ اجزای 1–4 در Mode نقش خود Candidate معتبر ندارند؛ 5 معتبر است. Corrective-3 جایگزین نیز یک child no-match دارد | یک تفسیر کامل و مجاز برای کل بازهٔ 51101–51840 با همهٔ childها PASS شود؛ Candidate کوتاه‌تر تا 51741 پذیرفته نیست |
| 17 | G5:B | 51840–52026 | Candidate اصلاحی چهار نقطه‌ای هست؛ Leg1 معتبر، Leg2/3 NO_CANDIDATE | هر سه جزء اصلاحی در کل بازهٔ B معتبر شوند |
| 18 | G5:C | 52026–52125 | Mode motive-only؛ چهار Swing/سه leg؛ هیچ W4/W5 ساخته نمی‌شود | Impulse یا Ending Diagonal کامل و معتبر در endpoint واقعی پیدا شود؛ ABC جایگزین نقش C نیست |
| 19 | G6:W1 | 52125–52614 | Candidate Impulse هست اما child 1/2/3/5 unresolved؛ child4 valid | یک W1 مجاز (Impulse یا Leading Diagonal) با تمام زیرساختار لازم تأیید شود |
| — | G6:W2 | 52614–52944 | In-progress، reason 1024 | با W1 unresolved یکی نشود؛ تا تکمیل و validation مبنای W1، آن را Root completed-leg PASS محسوب نکن |

## نتیجهٔ هر Parent

### G3 — Running Triangle
دو جزء B/D معتبرند. A و C به‌علت زیرساختار ناقص‌اند و E به‌علت Classification/Policy mismatch. مشکل G3 یک نقص یکسان نیست و یک آستانهٔ کلی آن را حل نمی‌کند. برای A/C ابتدا باید ساختارهای corrective موردنیاز در سطح فرزند شناخته شوند؛ برای E باید روشن شود که آیا Candidate با ratio فعلی واقعاً در یکی از الگوهای مجاز Elliott قرار می‌گیرد یا باید unresolved باقی بماند.

### G5 — Unclassified Correction
A باید دو فرضیهٔ A پنج‌موجی و A اصلاحی را حفظ کند تا Parent طبقه‌بندی شود. در endpoint واقعی 51840، Leading Diagonal candidate کامل از نظر child validation ناقص است و corrective-3 جایگزین نیز یک child no-match دارد. B اصلاحی است ولی childهای دوم/سوم حل نشده‌اند. C به ساختار موتیو پنج‌تایی نیاز دارد و در چهار Swing فعلی کامل نمی‌شود. بنابراین G5 هنوز Parent correction معتبر تولید نکرده است.

### G6 — Impulse
W1 باید motive structure کامل و child-valid داشته باشد؛ وجود Candidate شش‌نقطه‌ای به‌تنهایی کافی نیست. W2 وضعیت in-progress مستقلی دارد و تا وقتی W1 به‌عنوان مبنای ساختاری معتبر صادر نشده، Target Builder نمی‌تواند مبنای قابل‌استفاده‌ای از این گروه بگیرد.

## Gateهای صریح Root Acceptance

Root فقط زمانی PASS می‌شود که همهٔ شرایط زیر همزمان برقرار باشند:

1. همان Anchor و همان 20 completed-leg geometry، بدون gap/overlap و با Pivotهای تأییدشده حفظ شوند.
2. هر 20 completed leg دارای یک تفسیر Elliott مجاز، کامل و `structureValidated=true` باشد؛ در نتیجه unresolved=0 و validated=20/20.
3. Parent/child identity، label، direction، endpoint و degree lineage در تمام 20 leg سازگار بماند؛ هیچ child از endpoint کوتاه‌تر یا context دیگر جایگزین Parent leg نشود.
4. هیچ `POLICY_REVIEW`، `CANDIDATE_UNRESOLVED`، `NO_CANDIDATE` یا `SHORT` حل‌نشده‌ای در completed leg باقی نماند. In-progress wave جداگانه ثبت شود و به completed-leg validation افزوده نشود.
5. Search/Validation کامل باشد و هیچ budget/resource exhaustion یا incomplete status وجود نداشته باشد. تکمیل اجرای Probe به‌تنهایی Root acceptance نیست.

تا قبل از این PASS، اجرای Two-Context Count fingerprint gate ممنوع/عقب‌افتاده است. پس از PASS شدن Root، دو Context متوالی باید Anchor/Pivot/Count lineage پایدار را با fingerprint قابل‌مقایسه نشان دهند؛ هیچ‌یک نباید با تغییر پنجره، Pivotهای تأییدشدهٔ قبلی را بازتفسیر کند.

## تصمیم فنی فعلی

- هیچ Threshold، Elliott rule، Pattern permission، mode mask، Root ranking یا انتخاب Root تغییر نکند.
- هیچ unresolvedی صرفاً به provisional/validated تبدیل نشود تا آمار کامل‌تر شود.
- Candidate کوتاه‌تر از endpoint واقعی Root leg پذیرفته نشود.
- Candidate در Mode/Pattern دیگر جای نقش ساختاری درخواست‌شده را نگیرد.
- Root/Count Lineage: **OPEN — 13/20 validated**.
- Target/Projection: در Full قبلی targets=0 و acceptance باز است.
- Trade Geometry: در Full قبلی TradeAdvisor به‌علت analysis-only اجرا نشده؛ NOT RUN.

## مرحلهٔ بعد و کنترل مدت اجرا

برای بستن Root در وضعیت کنونی، هیچ Build یا Full مجددی در این گام انجام نمی‌شود. مرحلهٔ بعد باید روی همین هفت slot unresolved، یک ماتریس محدود از candidate hypotheses و per-leg outcomes بسازد و برای هر مورد مشخص کند:
- کدام نقش/Mode مجاز است؛
- آیا Candidate خام وجود دارد؛
- آیا ساختار کامل child معتبر می‌شود؛
- آیا Candidate دقیقاً endpoint Root leg را پوشش می‌دهد؛
- آیا علت unresolved از Recognition، ساختار فرزند، Policy یا ناکافی بودن طول/داده است.

اگر این مرحله به اجرای طولانی/موازی یا Full search نیاز پیدا کند، پیش از شروع یک Kit کامل با Source snapshot، Patch chain، Runner، ورودی‌ها و Hash pin، فرمان دقیق، زمان/محدودهٔ موردنیاز، Expected output و PASS/FAIL criteria آماده و به کاربر تحویل می‌شود. تا آن زمان هیچ Full 24M یا آزمون سنگین دیگری شروع نخواهد شد.
