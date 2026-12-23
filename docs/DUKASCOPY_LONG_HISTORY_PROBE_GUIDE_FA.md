

> **وضعیت فعلی منبع داده (2026-12-23):** این راهنما مربوط به مسیر تاریخی Dukascopy/S3 است و دیگر منبع پیش‌فرض آزمون نیست. به‌دلیل نداشتن AWS Credentials از سوی کاربر، مسیر اجرایی فعلی از منابع عمومی Hugging Face با مجوز اعلام‌شدهٔ CC-BY-4.0 استفاده می‌کند و HistData فقط منبع جایگزین/cross-check است. مرجع فعلی: `docs/HUGGINGFACE_HISTDATA_XAUUSD_RESEARCH_GUIDE_FA.md`. جزئیات این سند تاریخی را با منبع جدید مخلوط نکنید؛ هرگز دادهٔ بروکر و feedهای عمومی را برای Parity دقیق merge نکنید.
# راهنمای آزمون تاریخچهٔ بلند XAUUSD از Dukascopy

## منبع و دامنهٔ داده
Workflow `.github/workflows/download-xauusd-dukascopy-history.yml` دادهٔ XAUUSD را از feed عمومی Dukascopy با کلاینت مستقل `dukascopy-node` دریافت می‌کند:
- بازهٔ پیش‌فرض: 2021-01-01 شامل تا 2026-12-23 غیرشامل، UTC؛
- BID-only، تایم‌فریم‌های M5، M15، H1، H4، D1 و MN1؛
- timestamp میلی‌ثانیهٔ Unix و UTC در ابتدای کندل؛
- OHLC بدون بازسازی spread/Ask؛
- هیچ bar مصنوعی، interpolation، resampling یا gap filling انجام نمی‌شود.
- CSVها، manifest، SHA256SUMS و metadata مستقل هر timeframe پس از کنترل دقیق در GitHub ثبت می‌شوند.

این feed از دادهٔ بروکر MT5 کاربر جدا است. هیچ‌گاه CSV Dukascopy و Broker را با هم concatenate یا برای parity دقیق استفاده نکنید. خروجی تحلیل بازار/Target در Dukascopy فقط نتیجهٔ همان feed است.

## حالت امن Probe برای BID-only
`ew_target_coverage_probe` اکنون `--market-structure-only` دارد. این flag:
- Search، Pivot Ledger، Root/Count، Hierarchy، Validation و Target Builder را فعال نگه می‌دارد؛
- Trade Advisor را در خود C++ Engine به‌طور صریح غیرفعال می‌کند؛
- BID close را به‌عنوان Ask یا spread جا نمی‌زند؛
- Trade/Setup availability را صفر نگه می‌دارد و در لاگ `SUPPRESSED_BID_ONLY` می‌نویسد.

بدون این flag، Probe در M5/M15 بدون ستون spread همچنان ورودی را رد می‌کند؛ این محافظت عمدی است.

## Build
از ریشهٔ سورس:
```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel 4
cmake --build build --target ew_target_coverage_probe --parallel 4
ctest --test-dir build --output-on-failure
```

## اجرای یک بازهٔ کامل
نمونهٔ M5، شش‌ساله، LEGACY:
```bash
build/ew_target_coverage_probe \
  EWTargetCoverage/Dukascopy_XAUUSD_20210101_20261223/XAUUSD_M5_DUKASCOPY_BID_20210101_20261223.csv \
  --timeframe 5 --symbol XAUUSD_DUKASCOPY --point 0.01 --digits 2 \
  --meta EWTargetCoverage/Dukascopy_XAUUSD_20210101_20261223/XAUUSD_M5_DUKASCOPY_BID_20210101_20261223.meta.txt \
  --set-file MT5_XAUUSD_EXHAUSTIVE_CHART_PROFILE_v0.2.132.set \
  --method LEGACY --final-only --market-structure-only \
  > logs/dukascopy_m5_legacy_full.log
```

برای M15 مقدار `--timeframe 15` و نام فایل M15، و برای H1/H4/D1/MN1 به‌ترتیب timeframe minutes برابر 60/240/1440/43200 است. نسخهٔ Probe این تایم‌فریم‌ها را نیز می‌پذیرد. برای همهٔ feedهای BID-only، `--market-structure-only` را استفاده کنید.

## پنجره‌های زمانی
اسکریپت `scripts/slice_dukascopy_ohlc_utc.py` فقط ردیف‌های اصلی داخل بازه را verbatim برمی‌گزیند و metadata/hash جدا می‌سازد. نمونهٔ پنجرهٔ اخیر یک‌ساله:
```bash
python scripts/slice_dukascopy_ohlc_utc.py \
  --input <six-year-M5.csv> \
  --output windows/M5_20251223_20261223.csv \
  --from-date 2025-12-23 --to-exclusive 2026-12-23
```

پیشنهاد پنجره‌های پایه برای هر تایم‌فریم:
- 1 سال اخیر: 2025-12-23 تا 2026-12-23؛
- 2 سال اخیر: 2024-12-23 تا 2026-12-23؛
- 3 سال اخیر: 2023-12-23 تا 2026-12-23؛
- 5 سال اخیر: 2021-12-23 تا 2026-12-23؛
- کل بازه: 2021-01-01 تا 2026-12-23.
- علاوه بر Prefixها، پنجره‌های rolling ثابت (مثلاً هر سال تقویمی) را برای سنجش پایداری استفاده کنید.

داده‌های slice نباید sort، normalize، resample یا gap-filled شوند؛ script زمان‌ها را strictly increasing بررسی می‌کند و همان bytes ردیف‌ها را کپی می‌کند.

## روش‌های موتور و ترتیب آزمون
روش‌ها مستقل اجرا می‌شوند:
1. LEGACY — خط مبنای اصلی؛
2. RANGE_FRACTION؛
3. ATR؛
4. SMC؛
5. MDF.

ابتدا هر روش را با `--final-only` روی 1Y/2Y/3Y/5Y/full اجرا کنید تا مقایسهٔ انتهای یک بازه انجام شود. سپس روی بازه‌های منتخب `--step-days 30 --warmup-days 120` اجرا کنید تا Root/Validation/Target stability در طول زمان سنجیده شود. `--max-sub-tests` را حذف کنید یا صفر نگه دارید؛ هیچ سقف مصنوعی پذیرفته نیست. در صورت اتمام زمان/منابع، run باید به‌عنوان incomplete/runtime-limited ثبت شود و هرگز PASS یا exhaustive تلقی نشود.

MDF را جداگانه و ابتدا روی 1Y/2Y/3Y اجرا کنید؛ سپس 5Y/full. اگر پردازش بزرگ تمام نشد، window کوچک‌تر، performance profile و explicit incomplete status را گزارش کنید. از افزایش بودجهٔ مصنوعی یا کاهش Elliott rule برای گرفتن Count بیشتر استفاده نکنید.

## حدود اعتبار
- روی Dukascopy BID-only، Target price projections و ساختارها قابل تحلیل‌اند؛ اما هیچ Setup executable، Ask, spread, broker order, RR واقعی قابل‌اجرا یا EA fill نتیجه‌گیری نمی‌شود.
- برای Target acceptance حساس به Bid/Ask یا Order Geometry و parity بروکر، فقط CSV خام همان MT5 بروکر با spread و timestamp server-time قابل استناد است.
- MTF cross-timeframe correlation باید در یک مرحلهٔ جداگانه با ورودی هم‌زمان چند timeframe پیاده‌سازی/آزمون شود؛ Probe تک‌تایم‌فریمی نتایج هر timeframe را جداگانه تحلیل می‌کند.


## قید حقوقی و نحوهٔ نگهداری داده
بازبینی شرایط رسمی Dukascopy نشان می‌دهد:
- استفاده از وب‌سایت و داده‌های آن به استفادهٔ شخصی و غیرتجاری محدود است؛ انتقال/واگذاری به اشخاص یا نهادهای دیگر، و بازتوزیع/انتشار داده مجاز نیست مگر با اجازهٔ کتبی قبلی.
- جمع‌آوری خودکار با scraper/bot/code/tool نیز بدون اجازهٔ کتبی صریح قبلی ممنوع اعلام شده است.
- بنابراین Workflow دانلود خودکار از GitHub حذف شده و هیچ CSV خام Dukascopy در مخزن عمومی یا Artifact عمومی نگهداری نمی‌شود. فایل `manifest.json` در پوشهٔ هدف صرفاً اعلام می‌کند که داده منتشر نشده است؛ آن را manifest واقعی داده تلقی نکنید.
- در صورت نیاز به کار با این feed، کاربر باید ابتدا مجوز لازم را از Dukascopy بگیرد و فایل را فقط در محیط خصوصی و برای مصرف مجاز نگهداری کند. CSV خام را به GitHub عمومی یا به اشخاص ثالث بارگذاری نکنید.
- اسکریپت‌های validator/slicer/probe-matrix فقط فایل محلی موجود را می‌خوانند و هیچ داده‌ای دانلود نمی‌کنند. از آن‌ها صرفاً روی OHLCای استفاده کنید که حق پردازش آن را دارید.
- مسیر جایگزین ترجیحی برای آزمون‌های قابل اشتراک و Parity، CSV خام همان MT5 Broker کاربر است که از ترمینال خودش صادر می‌شود؛ این مجموعه از Dukascopy جدا می‌ماند.


## مسیر رسمی و خصوصی Dukascopy S3 (بدون انتشار عمومی داده)

Dukascopy در مستندات توسعهٔ Historical Price Data، دسترسی برنامه‌نویسی به مخزن S3 زیر را مستند کرده است:
- Bucket: `cfg-public-proper-wallaby`
- Region: `eu-west-1`
- Request model: `Requester Pays`
- ابزارهای مستندشده: AWS CLI و Python Boto3.
- ساختار فایل روزانه: `SYMBOL/YEAR/MONTH/DAY_ticks.bi5`؛ ماه در مسیر صفرمبناست.
- محتوای فایل پس از LZMA: رکوردهای ۲۰ بایتی شامل میلی‌ثانیه از نیمه‌شب UTC، Ask، Bid، Ask volume و Bid volume.

منبع رسمی: https://wiki.dukascopy.com/en/development/data-export/

### سیاست نگهداری در پروژه
این مسیر برای تحلیل خصوصی و غیرتجاری پروژه است؛ نه برای انتشار داده:
1. فقط Prefix مربوط به XAUUSD و بازهٔ لازم دریافت شود.
2. داده فقط در Runner موقت و خصوصی پردازش شود.
3. هیچ فایل خام BI5، Tick CSV یا OHLC CSV در مخزن عمومی یا GitHub Artifact قرار نگیرد.
4. فقط نتایج تجمیعی آزمون، تعدادها، زمان اجرا، completion status و hashها ثبت شوند.
5. فایل‌های موقت پس از اتمام اجرا حذف شوند.
6. دادهٔ Dukascopy و بروکر کاربر هرگز با هم merge نشوند.

### دسترسی و هزینه
مستندات رسمی، AWS credentials و Requester Pays را لازم می‌داند. برای اجرای این مسیر، کاربر باید AWS access key را به‌عنوان GitHub Actions Secret تنظیم کند؛ کلید نباید در گفتگو، فایل یا لاگ قرار داده شود. درخواست‌ها و انتقال داده به حساب AWS مربوطه صورتحساب می‌شود؛ پیش از دریافت کامل، ابتدا فهرست/حجم Prefix و هزینهٔ تخمینی کنترل شود.

### کنترل قیمت XAUUSD
مستندات رسمی می‌گوید point value برای کالاها/شاخص‌ها متغیر است و باید برای هر ابزار تأیید شود. بنابراین decoder نباید XAUUSD را با 100 یا 1000 حدس بزند. ابتدا چند فایل نمونه decode و قیمت‌های Bid/Ask با مقدار قابل‌اعتماد از همان منبع تطبیق داده شوند؛ تا پیش از آن، خروجی قیمت به‌عنوان معتبر پذیرفته نشود.

### ساخت OHLC از Tickها
اگر برای موتور، M5/M15/H1/H4/D1 لازم باشد، می‌توان از Tickهای واقعی Bid/Ask، OHLC هر بازه را با تجمیع مستقیم Tickهای داخل همان بازه ساخت. این کار interpolation یا ساخت قیمت مصنوعی نیست؛ اما باید صریحاً به‌عنوان `derived_from_ticks` برچسب بخورد، gapهای بدون Tick حفظ شوند و هیچ کندل flat یا missing bar اضافه نشود. Tickهای اصلی تنها منبع حقیقت باقی می‌مانند.
