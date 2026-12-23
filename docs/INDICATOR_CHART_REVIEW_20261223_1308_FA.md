# بررسی چارت‌های v0.2.132 — اجرای 2026-12-23 13:08

## دامنه
- پوشهٔ ورودی: `elliottwaveanalyzer_charts_2612231308`.
- ۱۵ تصویر XAUUSD بررسی شد: W1, D1, H12, H8, H6, H4, H3, H2, H1, M30, M15, M5, M3, M2, M1.
- همهٔ چارت‌های پنل‌روشن مقدار Lookback=1600 را نشان می‌دهند. پنل M5 در تصویر خاموش است؛ بنابراین از تصویر M5 نمی‌توان Search/Validation/Trade summary را تأیید کرد.
- این مجموعه، شواهد Runtime بعد از v0.2.132 است؛ با مجموعه‌های قبلی مخلوط نشده است.

## 1) وضعیت Search / Structural Validation / Trade

| TF | Structural validation | وضعیت | Trade / blocker |
|---|---:|---|---|
| W1 | 0/24 | NONE | دو primary in-progress؛ پیش‌نیازهای D1/G1 A و D1/G4 B هنوز validation کامل ندارند |
| D1 | 0/71 | NONE | D1/G4 B مسدود به‌علت prior leg A validation incomplete |
| H12 | 1/48 | PARTIAL | D1/G1 E؛ prior leg A validation incomplete |
| H8 | 1/53 | PARTIAL | D1/G1 E؛ prior leg A validation incomplete |
| H6 | 2/37 | PARTIAL | D1/G1 E؛ prior leg A validation incomplete |
| H4 | 1/61 | PARTIAL | چند Primary in-progress؛ prior-leg validation blockers |
| H3 | 0/42 | NONE | Trade candidate W1 in-progress؛ صریحاً منتظر W2 است |
| H2 | 0/68 | NONE | Trade candidate W1 in-progress؛ صریحاً منتظر W2 است |
| H1 | 1/35 | PARTIAL | D1/G2 prior structure is not a numbered leg |
| M30 | 1/44 | PARTIAL | D1/G2 prior structure is not a numbered leg |
| M15 | 2/51 | PARTIAL | Trade: W1 in-progress؛ منتظر W2 |
| M5 | پنل خاموش | — | تصویر حاوی overlays است اما summary قابل‌خواندن نیست |
| M3 | 3/62 | PARTIAL | D1/G2 prior leg 1 validation incomplete |
| M2 | 1/42 | PARTIAL | D1/G2 C؛ prior leg A validation incomplete |
| M1 | 1/45 | PARTIAL | D1/G1 E؛ prior leg A validation incomplete |

در ۱۴ چارت دارای پنل روشن، Search برابر COMPLETE است. در این پنجره هیچ Setup قابل معامله یا سفارش EA به‌عنوان خروجی معتبر نشان داده نشده است. H3/H2 صرفاً candidate مربوط به اولین موج توالی را نشان می‌دهند؛ قفل انتظار برای W2 صحیح است.

## 2) ارزش تغییرات Trade Advisor
- پیام‌های جدید در W1/D1/H12/H8/H6/H4/H1/M30/M3/M2/M1 علت دقیق‌تری از «No eligible setup» نشان می‌دهند: Degree/Group/Label و نوع پیش‌نیاز نامعتبر/تأییدنشده.
- مثال‌های قابل مشاهده: `D1/G1 A: prior leg 1 validation incomplete`, `D1/G4 B: prior leg A validation incomplete`, و `D1/G2: preceding structure is not a numbered leg`.
- در H3/H2، W1 gate جداگانه توضیح می‌دهد که باید W2 شکل بگیرد.
- این پیام‌ها نشان‌دهندهٔ بهبود تشخیص مانع هستند، نه افزایش تعداد ستاپ. قواعد اعتبارسنجی/مجوز معامله همچنان نباید کاهش یابند.

## 3) چارت‌های دارای یادداشت دستی جدید
سه فرضیهٔ دستی کاربر در این مجموعه دیده می‌شود:
1. **H6:** دو خط سفید موازی/صعودی به‌همراه سؤال «Why These Are count as alternate?»؛ باید مشخص شود آیا موج/کانال موردنظر به‌عنوان Count/Alternate تولید شده، به‌علت Root/Parent relationship در archive قرار گرفته، یا اصلاً در Search enumerated نشده است.
2. **H1:** مسیر سفید دستی با متن «Impulse, from point of my view»؛ بررسی باید ابتدا رأس‌های این مسیر را به Pivot Ledger نگاشت کند و سپس impulse rules / validation reason را ردیابی کند.
3. **M1:** مسیر سفید دستی با عبارت «Impulse?»؛ همین trace به‌صورت مستقل برای پنجرهٔ M1 لازم است.
- تصاویر timestamp/price قطعی برای همهٔ رأس‌های سفید را به‌صورت ماشین‌خوان ارائه نمی‌کنند؛ بنابراین از تصویر به‌تنهایی نباید یک Elliott rule rejection خاص نتیجه‌گیری شود.
- هیچ‌یک از این فرضیه‌های دستی نباید بدون تأیید مستقل به TradeAdvisor منتقل شود.

## 4) Fibonacci rendering finding
- هدف‌های C++ از قبل در v0.2.132 دارای Projection/Actual با قیمت دقیق و Tooltip منبع بودند.
- اما روی چارت‌های جدید، Wave Fibonacci labels هنوز شکل کوتاه قدیمی دارند؛ نمونه‌ها `WC 23.6% retrace`, `WW1 61.8% ret`, و نردبان‌های مشابه‌اند و قیمت endpoint خود موج را در متن برچسب نشان نمی‌دهند.
- بررسی سورس تأیید کرد علت در مسیر جداگانهٔ `ShortFib(EW_AnalysisWave)` است: این تابع فقط `fib_level` درصدی را برمی‌گرداند و برچسب‌ها در `DrawWaves` از آن استفاده می‌کنند. تغییر v0.2.132 به `DrawTargets` محدود بود و این مسیر را پوشش نمی‌داد.
- این یک نقص قابل اصلاح در نمایش است، نه خطای فرمول Fibonacci: `fib_level` سطح مرجع نزدیک، `fib_ratio` نسبت واقعی اندازه‌گیری‌شده، و `end_price` قیمت pivot انتهای موج است. برچسب اصلاحی بعدی باید این سه مفهوم را از هم جدا کند و `end_price` را به‌عنوان **قیمت مشاهده‌شدهٔ انتهای موج** (نه Projection) نشان دهد. محاسبات/قواعد C++ نباید تغییر کنند.

## 5) وضعیت کلی
- Trade blockers اکنون قابل فهم‌ترند، اما تعداد ساختارهای تأییدشده همچنان کم است.
- H6/H1/M1 حاوی فرضیه‌های دستی هستند که باید با Pivot Ledger و Root/Count enumeration trace شوند.
- Fibonacci target labels و wave Fibonacci labels دو مسیر رسم مستقل‌اند؛ دومین مسیر هنوز برچسب قیمت‌دار ندارد و برای اصلاح در سورس local v0.2.133 آماده شده است.
- M5 summary در این مجموعه قابل ارزیابی نیست چون پنل خاموش است؛ از این مورد نتیجهٔ Search ناقص/کامل استخراج نشود.
- هیچ گزارش Experts/Journal یا Order/Deal EA در این پوشه وجود ندارد؛ چرخهٔ واقعی سفارش EA از این تصاویر اثبات نمی‌شود.

## اقدامات بعدی
1. اصلاح فقط presentation در MQL5 wave Fibonacci labels: Degree + RET/EXT + nearest fib level + observed endpoint price؛ برای خارج از tolerance نسبت واقعی اندازه‌گیری‌شده را نیز نمایش دهد.
2. ایجاد Pivot/Root trace مستقل برای فرضیه‌های H6، H1 و M1 با دادهٔ Dukascopy (به‌عنوان feed جداگانه)؛ exact broker equivalence ادعا نشود.
3. اجرای long-history M5/M15 روی پنجره‌های یک، دو، سه و شش‌ساله، با تفکیک LEGACY/RANGE/ATR/SMC/MDF و ثبت explicit completion/runtime.
4. بررسی اینکه M5 panel خاموش عمدی بوده یا خیر؛ نیازی به درخواست چارت مجدد نیست، مگر پس از compile/اصلاحی که فقط در MT5 قابل تأیید است.
