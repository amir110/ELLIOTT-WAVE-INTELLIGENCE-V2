# بررسی چارت‌های Indicator — اجرای 2026-12-22 19:05 — v0.2.131

## دامنه و شواهد
- پوشهٔ جدید: `elliottwaveanalyzer_charts_2612221905`.
- ۱۳ تصویر XAUUSD دریافت و بررسی شد: W1, D1, H12, H8, H6, H4, H2, H1, M30, M15, M5, M2, M1.
- کاربر تأیید کرد preset نسخهٔ v0.2.131 روی Indicator اعمال شده است. پنل‌ها `1600 bars` را نشان می‌دهند و M5 دارای `Search: COMPLETE` است؛ این با پروفایل بدون سقف `InpMaxSubTests=0` سازگار است. پوشهٔ چارت فقط تصاویر PNG دارد و فایل SET یا Experts/Journal log در آن نیست؛ بنابراین خود SET از داخل همان پوشه قابل read-back نبود.
- مقایسه با اجرای قبلی `elliottwaveanalyzer_charts_2612221731` (v0.2.129) فقط برای ده تایم‌فریم مشترک انجام شد. همهٔ اجراها Lookback=1600 دارند، اما پنجرهٔ متحرک، endpoint و داده‌های جدید دقیقاً یکسان نیستند؛ بنابراین این مقایسه تصویری/تشخیصی است، نه paired exact-data regression.

## 1) خلاصهٔ پنل‌ها
تمام ۱۳ چارت عبارت `Search: COMPLETE` نشان می‌دهند؛ در این بسته هیچ پنل BOUNDED/TRUNCATED/UNRESOLVED دیده نشد.

| TF | Structural validation | وضعیت | مشاهدهٔ پنل/MTF |
|---|---:|---|---|
| W1 | 0/24 | NONE | MN1 not enough bars / C++ analysis failed |
| D1 | 0/71 | NONE | شمارش اصلاحی B/C در حال تشکیل؛ MN1 ناکافی |
| H12 | 1/48 | PARTIAL | D1 E در Running Triangle؛ W1 و MN1 sell context، اما بدون trade-eligible wave |
| H8 | 2/45 | PARTIAL | D1 E در Running Triangle؛ W1 و MN1 history ناکافی |
| H6 | 2/37 | PARTIAL | D1 E در Running Triangle؛ W1 sell context، MN1 ناکافی |
| H4 | 1/61 | PARTIAL | D1 impulse و D2 ending diagonal در حال تشکیل؛ PERIOD_D1 analysis failed / insufficient bars |
| H2 | 0/68 | NONE | D1/D2/D3 در حال تشکیل؛ یک Trade candidate برای W1 دیده می‌شود اما Gate می‌گوید W1 توالی جدید است و باید W2 شکل بگیرد |
| H1 | 1/35 | PARTIAL | H4 SELL در برابر D1 BUY؛ بدون trade-eligible wave |
| M30 | 1/44 | PARTIAL | H4 SELL در برابر D1 BUY؛ بدون trade-eligible wave |
| M15 | 2/49 | PARTIAL | H1 و H4 هر دو SELL؛ با این حال موج trade-eligible وجود ندارد |
| M5 | 0/43 | NONE | Search کامل؛ H1 و H4 SELL؛ validation هیچ ساختار پذیرفته‌شده‌ای در این snapshot ندارد |
| M2 | 1/36 | PARTIAL | H1 و H4 SELL؛ بدون trade-eligible wave |
| M1 | 1/36 | PARTIAL | H1 و H4 SELL؛ بدون trade-eligible wave |

نتیجهٔ مهم: صفر Setup قابل‌معامله در این چارت‌ها دیده می‌شود. H2 تنها پنلی است که `Trade: 1`/W1 in progress را نشان می‌دهد، اما صریحاً آن را Block می‌کند: باید W2 تشکیل شود. بنابراین این مورد Setup اجرایی نیست. خطوط آبی `PERIOD_... entry/start` و `stop/end` برچسب‌های سطوح/محدوده‌های MTF هستند و به‌تنهایی نباید به‌عنوان Entry/SL سفارش فعال تفسیر شوند. هیچ EA Experts/Journal، Order/Deal یا Broker retcode در پوشه وجود ندارد؛ چرخهٔ سفارش EA با این بسته اثبات نمی‌شود.

## 2) مقایسهٔ عددی با اجرای قبلی
برای TFهای مشترک، شمارنده‌های Structural Validation از روی پنل‌ها:

| TF | اجرای قبلی v0.2.129 | اجرای جدید v0.2.131 | ارزیابی |
|---|---:|---:|---|
| W1 | 0/24 | 0/24 | بدون تغییر |
| D1 | 0/71 | 0/71 | بدون تغییر |
| H12 | 1/48 | 1/48 | بدون تغییر |
| H4 | 1/61 | 1/61 | بدون تغییر |
| H1 | 1/35 | 1/35 | بدون تغییر |
| M30 | 1/44 | 1/44 | بدون تغییر |
| M15 | 2/46 | 2/49 | تعداد پذیرفته‌شده ثابت؛ سه validation attempt بیشتر |
| M5 | 1/53 + Search BOUNDED/TRUNCATED/UNRESOLVED | 0/43 + Search COMPLETE | جست‌وجو از محدود/ناقص به کامل رسیده؛ اما در snapshot جدید هیچ validation پذیرفته‌شده‌ای دیده نمی‌شود |
| M2 | 2/43 | 1/36 | یک validation پذیرفته‌شده کمتر؛ نیازمند تحلیل داده/Count |
| M1 | 1/32 | 1/36 | تعداد پذیرفته‌شده ثابت؛ چهار تلاش بیشتر |

H8، H6 و H2 در بستهٔ قبلی وجود نداشتند؛ مبنای مقایسه ندارند.

### Root challenger single-pivot diagnostic
- M15: از 56 در اجرای قبلی به 1 در اجرای جدید.
- M5: از 39 به 1.
- W1/D1/H12/H4/H1/M30 همان شمارنده‌های قبلی (به‌ترتیب 5/5/1/4/11/11) را نشان می‌دهند.
- M1 از 12 به 28 افزایش نشان می‌دهد؛ این افزایش باید ردیابی شود، ولی endpoint/rolling-window عوض شده و از دو screenshot نمی‌توان نتیجهٔ قطعی regression گرفت.
- مقادیر M2/H2 در همهٔ تصاویر به‌اندازهٔ کافی قابل اتکا برای مقایسهٔ عددی استخراج نشدند؛ حدس زده نمی‌شوند.

## 3) ارزیابی بصری Registry / Competing Root
- بهبود واضح در M15: fan خطوط Root/seed که در اجرای قبلی بخش بزرگی از نمودار را اشغال کرده بود بسیار کمتر شده؛ شمارندهٔ single-pivot نیز 56 به 1 رسیده است.
- بهبود واضح در M5: وضعیت truncated دیگر دیده نمی‌شود و شمارندهٔ seed از 39 به 1 رسیده است.
- با این حال چارت‌های H4، H6، H8، H1 و M30 هنوز شلوغ‌اند. چند Root/Count، موج‌های چند درجه و برچسب‌های هم‌مکان روی یک محدودهٔ زمانی/قیمتی قرار گرفته‌اند. تفکیک دیداری جاری/تاریخی بهتر شده اما مسئلهٔ خوانایی کاملاً حل نشده است.
- هیچ شاهدی وجود ندارد که Registry node حذف شده باشد؛ این بررسی فقط rendering تصویر را ارزیابی می‌کند.

## 4) Fibonacci retracement / extension
- خطوط افقی نارنجی dashed با برچسب‌های `23.6%`, `38.2%`, `50.0%`, `61.8%`, `78.6% retrace` در بیشتر چارت‌ها دیده می‌شوند و با برچسب موج/درجه مانند WB، WC، WW1، WW2 یا WW4 مشخص شده‌اند.
- سطوح extension شامل `1.272`, `1.618` و `2.000 ext` نیز در چند چارت رسم شده‌اند؛ این‌ها با سطوح پولبک یکی نیستند.
- وجود این خطوط به معنی سفارش، ورود مجاز یا Target پذیرفته‌شده نیست. آن‌ها سطح‌های تحلیلی/Projection مربوط به موج/Count هستند و Gate ساختاری و Trade مستقل می‌ماند.
- چالش اصلی فعلی فیبوناچی، خود نسبت‌ها نیست؛ تفکیک چند ladder هم‌زمان و اتصال روشن هر ladder به Root/Count، Degree، دو Pivot مرجع، قیمت دقیق و وضعیت Actual-vs-Projection است. در H4 و تایم‌فریم‌های پایین، چند برچسب و خط نزدیک هم‌اند و خواندن آن‌ها دشوار است. M5 نیز ladder اصلاحی کامل و خوانا در محدودهٔ سمت راست تصویر نشان نمی‌دهد.
- از screenshot به‌تنهایی قیمت دقیق هر سطح را نمی‌توان با اطمینان استخراج کرد؛ برای این کار لازم است raw bars و Target/Projection export همان اجرای v0.2.131 در دسترس باشد.

## 5) چرایی نبود Setup معاملاتی
1. بیشتر پنل‌ها فقط 0 تا 2 validation پذیرفته‌شده از ده‌ها مورد نشان می‌دهند؛ بسیاری از ساختارهای جاری هنوز provisional/in-progress یا unvalidated هستند.
2. H2 candidate دارد، اما خود Trade gate آن را به علت شروع sequence جدید و نداشتن W2 مسدود کرده است.
3. برخی MTF contextها ناموجود/نامعتبرند: MN1 insufficient bars در W1/D1/H12/H6/H8 و D1 analysis failure در H4؛ H1/M30 نیز جهت H4 و D1 متضاد نشان می‌دهند.
4. روی M15/M5 جهت H1/H4 هر دو SELL است، اما این هم‌جهتی به‌تنهایی جای ساختار trade-eligible را نمی‌گیرد.
5. هیچ سفارش EA در این pack گزارش نشده؛ این بررسی فقط Indicator panel و chart overlays را پوشش می‌دهد.

بنابراین Trade gate به‌نظر می‌رسد محافظه‌کارانه عمل کرده و هیچ دلیل معتبری برای relax کردن شرط Provisional/Validation وجود ندارد. سؤال مهندسی بعدی این است که چرا بعد از Search کامل، تعداد کم ساختارهای معتبر تولید می‌شود و کدام Count/validation rule یا MTF data gap عامل آن است؛ نه اینکه برای تولید Setup محدودیت اعتبارسنجی را تضعیف کنیم.

## 6) جمع‌بندی پذیرش
- **Search completeness در M5: بهتر و در این snapshot COMPLETE.**
- **Root single-pivot diagnostics در M15/M5: بهبود چشمگیر.**
- **Structural validation در اغلب TFها: بدون بهبود؛ M2 ضعیف‌تر، M15 تقریباً ثابت.**
- **Trade setup در ۱۳ چارت: هیچ Setup قابل معامله؛ H2 candidate مسدود.**
- **Fibonacci levels: ratios رسم شده‌اند، اما انتساب Count/Anchor و خوانایی/تراکم نیازمند بهبود است.**
- **EA order lifecycle: NOT VERIFIED؛ هیچ log/order evidence وجود ندارد.**
- **Target/Projection تا endpoint این اجرا: NOT VERIFIED؛ CSV خام بروکر یا Probe artifact تا 22 دسامبر همراه تصاویر نبود.**
- هیچ Parity suite یا Smoke test تکراری انجام نشده است.

## اقدامات بعدی
1. ممیزی Trade Advisor و نمایش Indicator: نمایش یک جدول/پنل صریح شامل Setup status، blocking reason، validation state، entry/stop/TP و MTF agreement؛ در صورت نبود Setup، به‌وضوح «No eligible setup» به‌همراه علت.
2. Trace ساختارهای غیرمعتبر در M5/M15 و اختلاف M2، با exact broker bars؛ هدف افزایش اعتبارسنجی از طریق اصلاح Search/Rules، نه کاهش gate.
3. بهبود لایهٔ Fibonacci: attach کردن هر ladder به Root/Count/degree و نمایش قیمت دقیق، Actual/Projection، جلوگیری از هم‌پوشانی labels، تفکیک retracement از extension.
4. بررسی MN1/D1 history availability و وضعیت MTF context.
5. اجرای مستقل EA در حالت غیرفعال/diagnostic یا Strategy Tester با حساب آزمایشی، ثبت Experts/Journal، request/retcode/order/deal؛ بدون فعال کردن معاملهٔ واقعی.

## 7) User-marked manual count on M15 — unresolved trace
- The M15 screenshot includes a white hand-drawn wave path, a white circle around one section, and a Persian annotation asking why the Indicator did not identify/draw the same count.
- This is a structural question, not merely a display-style issue. The panel reports Search COMPLETE, LEGACY pivot source, and structural validation 2/49 PARTIAL. The visible engine drawing therefore represents only the engine's generated/selected/retained counts; it does not prove that the manually selected path was enumerated or validated.
- The screenshot alone does not provide machine-readable timestamps/prices for every hand-drawn turning point or the engine's per-candidate rejection reason. It is not possible to responsibly attribute the mismatch to a specific Elliott rule from this image alone.
- Required trace: map each user-marked turning point to exact broker bar time/price; check whether it exists in the Legacy pivot ledger (or alternate scale); if absent, determine whether Pivot detection/merge/coarse-fine settings filtered it; if present, determine whether the path was generated as a Root/Count/Alternate; if generated, capture the exact validation rule/reason and degree/parent context; finally verify whether the renderer hid it because it is non-selected/historical or because it never entered the public registry.
- Do not force the manual pattern into TradeAdvisor or weaken a hard Elliott rule simply to make the drawing match. Preserve it as a traceable alternate hypothesis until structural validation independently passes.

