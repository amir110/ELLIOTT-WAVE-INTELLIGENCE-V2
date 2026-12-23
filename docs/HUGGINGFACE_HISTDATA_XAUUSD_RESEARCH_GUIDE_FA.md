# راهنمای منابع عمومی تاریخچهٔ XAUUSD برای آزمون موتور Elliott Wave

تاریخ بررسی منابع: 2026-12-23

## تصمیم اجرایی

برای ادامهٔ آزمون‌های تاریخچهٔ بلند، دریافت از Hugging Face انتخاب اول است و HistData منبع مقایسه/جایگزین خواهد بود. دریافت AWS/Dukascopy فعلاً متوقف می‌ماند؛ هیچ AWS credential از کاربر درخواست نمی‌شود.

هیچ فایل خام این منابع در مخزن عمومی پروژه commit نمی‌شود. داده فقط برای اجرای آزمون در محیط موقت استفاده می‌شود؛ خروجی قابل نگهداری شامل گزارش تجمیعی، وضعیت کامل/ناقص، شمارنده‌ها، زمان اجرا، نسخه/commit منبع و checksum فایل ورودی است. در صورت استفاده از دادهٔ دارای CC-BY، نسبت‌دهی مطابق مجوز در گزارش و کد/مستندات انجام می‌شود.

## منبع A — Hugging Face: XAUUSD یک‌دقیقه‌ای بلندمدت

Dataset: https://huggingface.co/datasets/Pcitycrypto/xauusd

مشخصات ثبت‌شده در کارت و Dataset Viewer:
- مجوز اعلام‌شده: CC-BY-4.0.
- فایل اصلی: `XAUUSD_1m.csv`، حدود 230 MB.
- تعداد ردیف اعلام‌شده: 4,207,608.
- محدودهٔ زمانی نمونه/کارت: 2011-11-01 تا 2024-01-03.
- ستون‌ها: `datetime, open, high, low, close, tickvol`.
- کارت می‌گوید داده cleaned/preprocessed شده و مقادیر missing حذف شده‌اند؛ ستون‌های SPREAD و VOLUME در خروجی نهایی نیستند.

منبع:
https://huggingface.co/datasets/Pcitycrypto/xauusd

محدودیت مهم:
- کارت دیتاست timezone/timestamp semantics را به‌صورت صریح UTC اعلام نمی‌کند. بنابراین زمان‌ها نباید بی‌مدرک UTC فرض شوند. پیش از هر تحلیل حساس به session، روز معاملاتی، DST یا cross-timeframe باید basis زمانی از سازنده/منبع تأیید شود.
- Spread و Ask موجود نیست؛ این دیتاست فقط برای ساختار قیمت و آزمون‌های market-structure-only مناسب است. هیچ Trade Advisor، spread، slippage یا executable order geometry از آن نتیجه‌گیری نمی‌شود.
- حذف missing rows به معنی پیوستگی زمانی نیست. شکاف‌ها باید حفظ شوند؛ هیچ کندل flat، صفرحجم یا missing bar ساخته نشود.

## منبع B — Hugging Face: تیک Bid/Ask

Dataset: https://huggingface.co/datasets/CarlosSilva1/xauusd-ticks

مشخصات ثبت‌شده در کارت Dataset:
- مجوز اعلام‌شده: CC-BY-4.0.
- دورهٔ اعلامی: 2021-05-24 تا 2026-05-24.
- حدود 286,823,542 ردیف و حجم کل حدود 2.65 GB.
- قالب: Apache Parquet/Snappy، partition بر اساس `year` و `month`.
- timestamp با دقت میلی‌ثانیه و صریحاً UTC.
- ستون‌ها: `timestamp, bid_price, ask_price, bid_volume, ask_volume`.
- توضیح سازنده: feed تجمیع‌شده و بازسازی‌شده از دادهٔ بروکر؛ قیمت‌ها ممکن است با venueهای دیگر اندکی تفاوت داشته باشند.

منبع:
https://huggingface.co/datasets/CarlosSilva1/xauusd-ticks

این مجموعه برای مسیر quote-aware مناسب‌تر است، اما هنوز تاریخچهٔ همان بروکر کاربر نیست؛ بنابراین:
- برای بررسی مستقل ساختار Bid و Ask، spread تاریخی همان feed و آزمایش حساسیت Target/Trade Geometry می‌تواند استفاده شود.
- برای ساخت کندل، فقط Tickهای مشاهده‌شده درون بازهٔ زمانی تجمیع می‌شوند. خروجی باید `derived_from_observed_ticks` برچسب بخورد.
- در بازه‌ای که Tick وجود ندارد کندل ساخته نمی‌شود؛ session gaps حفظ می‌شوند.
- Bid و Ask جداگانه تجمیع می‌شوند. spread مصنوعی یا Ask از روی Bid حدس زده نمی‌شود.
- نتیجه به نام همان منبع ثبت می‌شود و با MT5 Broker کاربر merge نمی‌شود؛ Parity بروکر یا اثبات قابلیت اجرای زنده محسوب نمی‌شود.
- محدودهٔ پوشش تا مه 2026 است؛ برای روزهای بعد از آن، این دیتاست شاهدی ارائه نمی‌کند.

کارت داده، نمونهٔ خواندن فقط یک partition ماهانه را نیز ارائه می‌کند تا لازم نباشد از ابتدا کل 2.65GB دریافت شود.

## منبع C — HistData.com: جایگزین و cross-check

- FAQ رسمی XAU/USD را در فهرست نمادهای قابل دریافت دارد.
- FAQ می‌گوید داده‌ها رایگان، به‌صورت CSV/ZIP، time-ordered و در ساختار pair/year/month ارائه می‌شوند.
- گرانولاریتی اعلام‌شده: Tick و M1. در بخش انتخاب پلتفرم، برای بعضی خروجی‌های NinjaTrader، Quoteهای Bid و Ask به‌صورت جداگانه و با تفکیک زمانی یک ثانیه‌ای فهرست شده‌اند.
- FAQ اعلام می‌کند دادهٔ Volume در خروجی موجود نیست.

منابع رسمی:
https://www.histdata.com/f-a-q/
https://www.histdata.com/download-free-forex-data/

نکتهٔ تازگی داده:
یک اطلاعیهٔ رسمی HistData در 28 نوامبر 2022 گفته بود داده‌های منتشرشده تا 25 نوامبر 2022 را شامل می‌شود. صفحهٔ FAQ فعلی همچنان XAU/USD را فهرست می‌کند، اما این به‌تنهایی اثبات نمی‌کند تمام فایل‌های ماهانه تا دسامبر 2026 موجودند. بنابراین HistData قبل از انتخاب به‌عنوان دیتاست اصلی باید از نظر آخرین ماه واقعی قابل دانلود بررسی شود.

## منابعی که فعلاً مبنای پذیرش نیستند

### ZombitX64/xauusd-gold-price-historical-data-2004-2025
https://huggingface.co/datasets/ZombitX64/xauusd-gold-price-historical-data-2004-2025

این مجموعه 8.89 میلیون ردیف و فایل‌های 1m، 5m، 15m، 30m، 1h، 4h، 1d، 1w و 1Month را نشان می‌دهد و README آن منبع را Kaggle dataset با نام `novandraanugrah/xauusd-gold-price-historical-data-2004-2024` معرفی می‌کند. با این حال صفحهٔ فعلی dataset مجوز روشن و مستقلی برای خود داده نمایش نمی‌دهد؛ بنابراین تا زمان تأیید مجوز و provenance، صرفاً قابل بررسی مقدماتی است و وارد آزمون پذیرش/انتشار نتایج رسمی نمی‌شود.

### fokan/xauusd-2009-2026
https://huggingface.co/datasets/fokan/xauusd-2009-2026

فایل‌های سالانهٔ M1 از 2009 تا 2026 در فهرست مخزن دیده می‌شوند؛ اما صفحهٔ بررسی‌شده provenance و مجوز روشن داده را ارائه نمی‌کند. تا تعیین مجوز، منبع ثانویهٔ بالقوه است، نه منبع acceptance.

## ماتریس استفاده در پروژه

| هدف | منبع | وضعیت |
|---|---|---|
| شمارش/ساختار بلندمدت، M1 از 2011 تا 2024 | Pcitycrypto XAUUSD | مناسب پس از تعیین timezone؛ فقط market-structure |
| ساختار چندساله و Bid/Ask واقعی در سطح Tick، مه 2021 تا مه 2026 | CarlosSilva1 ticks | منبع اول برای quote-aware research؛ feed مستقل از بروکر کاربر |
| cross-check مستقل M1/Tick | HistData XAU/USD | پس از تأیید آخرین ماه و format/quote type |
| پوشش اکتشافی از 2004 | ZombitX64 | تا تعیین مجوز/provenance، پذیرش رسمی ممنوع |
| فایل‌های M1 سالانه 2009–2026 | fokan | تا تعیین مجوز/provenance، پذیرش رسمی ممنوع |

## الزامات آزمون

1. ابتدا فایل/partition کم‌حجم نمونه دریافت و parse/metadata آن کنترل شود؛ سپس دریافت کامل یا چندساله انجام شود.
2. برای هر ورودی: نام dataset، URL، revision/commit SHA، license، timezone، schema، نخستین/آخرین timestamp، row count و SHA-256 ثبت شود.
3. timestamp نامشخص هرگز به UTC تبدیل یا با زمان سرور MT5 تفسیر نشود. ابهام در timezone باید در گزارش صریح بماند.
4. روی Pcitycrypto و هر feed فاقد Ask/spread فقط `--market-structure-only` اجرا شود.
5. روی Tickهای CarlosSilva1، Bid و Ask از خود Tick استخراج می‌شود؛ هر گونه ساخت OHLC به روش تجمیع مستقیم Tick برچسب‌گذاری می‌شود، نه دادهٔ broker-export-native.
6. هیچ feed خارجی با CSV بروکر کاربر concatenate یا برای parity دقیق به کار نمی‌رود.
7. همهٔ روش‌های LEGACY، RANGE_FRACTION، ATR، SMC و MDF جداگانه اجرا می‌شوند. سقف مصنوعی `maxSubTests`/candidate cap مجاز نیست؛ timeout و resource exhaustion باید INCOMPLETE ثبت شوند.
8. Provisional/unconfirmed ساختارها هرگز مجوز Trade نمی‌گیرند.
9. دادهٔ خام در workspace موقت باقی می‌ماند و پس از پردازش حذف می‌شود. در GitHub فقط گزارش تجمیعی و metadata غیرحساس می‌رود؛ فایل خام یا artifact حاوی قیمت منتشر نمی‌شود.

## وضعیت اجرای فعلی

این سند نتیجهٔ بررسی صفحات و metadata منابع است؛ هیچ ادعایی مبنی بر دانلود، اعتبارسنجی سطر به سطر یا اجرای C++ probe روی این مجموعه‌ها ندارد. اجرای واقعی آزمون فقط پس از دریافت داده در runtime و ثبت log/checksum اعلام PASS خواهد شد.


## v0.2.135 — آماده‌سازی مسیر C++ quote-aware
در بستهٔ مهاجرت v0.2.135 دو اسکریپت اضافه شده‌اند: `convert_hf_xauusd_ticks_to_probe_ohlc.py` برای تبدیل batch-based Parquet و `run_hf_xauusd_probe_matrix.py` برای اجرای Probe. نمونه‌های Dataset Viewer با Point=0.001/Digits=3 سازگارند، اما این grid فقط زمانی پذیرفته است که روی تمام Tickهای فایل واقعی بدون خطا validate شود. Bid/Ask و حجم‌های دو طرف مجزا هستند؛ Spread از آخرین Tick هر کندل برداشت می‌شود. در این نشست Parquet دانلود نشده و اجرای واقعی Probe روی دیتاست انجام نشده است؛ فقط build و regression tests موجود بسته PASS شده‌اند. گزارش: `docs/HUGGINGFACE_TICK_INGEST_V0.2.135_20261223_FA.md`.


## 2026-12-23 — نتیجهٔ واقعی HF Tick Source Validation
- GitHub Actions Run 51314562193 completed SUCCESS; exact workflow: .github/workflows/hf-xauusd-source-validation.yml.
- Entire pinned revision d14fc64dc3b0452732e60662d94b500a6bb3d534 downloaded and checked: 174 Parquet partitions, 286,823,542 Ticks, 2,652,343,193 bytes.
- Earliest Tick 2021-05-24T00:00:00.256Z; latest Tick 2026-05-22T20:59:59.132Z; timestamps are millisecond UTC.
- Point=0.001 / Digits=3 PASS on every Bid, Ask and observed spread. Maximum fractional Point error 9.313225746154785e-10 <= 1e-5; no rounding or repair.
- All required schema/time/order/null/finite/quote/volume checks PASS. Partition row and byte totals independently reconciled.
- Manifest root SHA-256: 3403ffe3ca8ecefa68eea17da3f9ac5df8759c69fb701f11fafd7fd707df38f7. Summary artifact id 17654153365; artifact ZIP SHA-256 f48abda834bff4cce824a5161bed32c562c79c0f900116f5ba5f2d7a8dc16661.
- Raw Parquet stayed in the ephemeral GitHub runner and was deleted. Artifact contains only aggregate JSON metadata and partition hashes; no price dataset or derived OHLC was published.
- Converter and C++ Probe are still NOT RUN on this data. No Target, Projection or Trade coverage is asserted yet. This feed is separate from the user's MT5 broker.
- This section supersedes the earlier v0.2.135 note saying the HF file had not yet been downloaded; that earlier note accurately described the pre-workflow state.