# دریافت دادهٔ تاریخی XAUUSD M15 — ۲۰۱۳ تا ۲۰۲۴

## تصمیم منبع

فایل عمومی Pcitycrypto/XAUUSD دادهٔ یک‌دقیقه‌ای را از ۱ نوامبر ۲۰۱۱ تا ۳ ژانویهٔ ۲۰۲۴ در قالب OHLC و tick volume اعلام می‌کند و مجوز آن CC-BY-4.0 است. اما README منبع، timezone و feed اصلی را به‌صراحت مشخص نمی‌کند؛ بنابراین بدون بررسی مستقل زمان‌ها و منشأ، آن فایل را ورودی پذیرش قرار نمی‌دهیم.

منبع انتخاب‌شده برای کیت بعدی، API عمومی قیمت Dukascopy از طریق ابزار واسطهٔ متن‌باز dukascopy-node است. صفحهٔ ابزار برای XAU/USD دسترسی M15 را از ۵ مهٔ ۲۰۰۳ اعلام می‌کند. مستندات CLI می‌گویند تاریخ شروع inclusive و تاریخ پایان exclusive است؛ timestampهای کندل Unix milliseconds و UTC هستند. ابزار واسطه وابسته یا مورد تأیید رسمی Dukascopy Bank SA نیست؛ طبق disclaimer خودش از APIهای عمومی قیمت استفاده می‌کند.

## کیت آمادهٔ اجرا

- Bash downloader: research_artifacts/Acquire_Dukascopy_XAUUSD_M15_2013_2024.sh
- Python validator/merger: research_artifacts/Validate_Dukascopy_XAUUSD_M15_2013_2024.py
- آرشیو محلی: DUKASCOPY_XAUUSD_M15_2013_2024_KIT.zip
- ZIP SHA-256: 2a4c5b9dab80cc6772ffcd3bcaaf5ba963641aff4a85e9d27b41758d5fea8763
- Bash SHA-256: 46a40230cadc283b92dfef1cb7d437f028e5fd2099035da97df1910a9302f0e5
- Python SHA-256: a48c9bd9925a9ed520a092a7fe689bbeae89152d1e66fd05085ff86db5933bea

## مشخصات دریافت

- نماد: XAUUSD
- تایم‌فریم: M15
- سمت قیمت: BID
- timezone: UTC
- شروع: 2013-01-01 شامل
- پایان: 2025-01-01 انحصاری؛ یعنی آخرین روز مورد نظر 2024-12-31 است.
- دریافت سال‌به‌سال و قابل ادامه؛ فایل سال موجود دوباره دانلود نمی‌شود.
- ابزار CLI روی نسخه 1.52.0 pin شده و به Node.js 20+ نیاز دارد.
- کندل‌های flat با حجم صفر طبق رفتار پیش‌فرض CLI حذف می‌شوند؛ validator شکاف‌ها را فقط گزارش می‌کند و کندل مصنوعی نمی‌سازد.

## اجرا در WSL یا Linux

از پوشهٔ کیت، ابتدا مجوز اجرا بدهید و سپس اسکریپت را اجرا کنید:

    chmod +x Run-Dukascopy-XAUUSD-M15-2013-2024.sh
    ./Run-Dukascopy-XAUUSD-M15-2013-2024.sh

برای مسیر خروجی دلخواه:

    ./Run-Dukascopy-XAUUSD-M15-2013-2024.sh /mnt/d/EWI_Data/XAUUSD_M15_2013_2024

پس از دریافت، فایل canonical با نام XAUUSD_M15_BID_2013-2024_UTC.csv و گزارش DATA_QUALITY_REPORT.json ساخته می‌شوند.

## Gate داده

Validator برای هر سال و فایل نهایی موارد زیر را کنترل می‌کند:
1. Header و تعداد ستون‌ها.
2. مثبت و متناهی بودن OHLC و عدم منفی بودن volume.
3. سازگاری High/Low با Open و Close.
4. انطباق سال هر رکورد با فایل سالانه.
5. هم‌ترازی timestamp با مرزهای ۱۵ دقیقهٔ UTC.
6. نبود timestamp تکراری و ترتیب صعودی.
7. شمارش و اندازهٔ بزرگ‌ترین شکاف‌ها بدون پرکردن آن‌ها.
8. ثبت SHA-256 جداگانه برای هر سال و فایل canonical.

صرفاً در صورت وضعیت PASS و بازبینی Hashها، داده وارد تحلیل تاریخی شود. این مجموعه BID از feed مشخص خود است و نباید بدون مقایسه معادل دادهٔ HF قبلی فرض شود.

## وضعیت دریافت در محیط توسعه

تلاش برای دریافت فایل ۲۳۰ مگابایتی HF از محیط فعلی به‌دلیل DNS/network access به میزبان Hugging Face ناموفق بود. هنوز هیچ فایل تاریخی جدیدی دانلود، تبدیل یا وارد پروژه نشده است. Bash script با bash -n و Python validator با py_compile از نظر syntax بررسی شدند؛ دانلود و data-quality gate هنوز اجرا نشده‌اند.

## اصلاح مسیر داده پس از بررسی HF موجود — ۳۱ دسامبر ۲۰۲۶

این سند به‌روزرسانی می‌شود تا با دادهٔ از قبل نگهداری‌شده اشتباه نشود. برای بازهٔ 2021-05-24 تا 2026-05-22، منبع اصلی پژوهش همان HF CarlosSilva1/xauusd-ticks است و فایل M15 پردازش‌شدهٔ آن اکنون به Release موجود اضافه شده است. دادهٔ این Release برای کاربر Windows با اسکریپت tools/data/Get-HF-XAUUSD-M15.ps1 قابل دریافت است؛ کاربر نباید دادهٔ خام چندگیگابایتی را برای ChatGPT بارگذاری کند.

کیت Dukascopy که در نسخهٔ قبلی این سند توضیح داده شده بود، برای دادهٔ 2013–2024 فقط یک مسیر جایگزین پیشنهادی بود و هرگز quality-approved نشد. تلاش‌های قبلی GitHub Actions برای M15 از 2013-01-01 در 2013-01-05 با پیام empty dataset از endpoint متوقف شد؛ بنابراین آن فایل نباید به‌عنوان دادهٔ دریافت‌شده یا تأییدشده تلقی شود. آن مسیر تا کشف منبع/endpoint جایگزین جدید متوقف است.

مرز پوشش HF: این منبع از 2021-05-24 آغاز می‌شود و سال‌های 2013–2020 را ندارد. برای آن دوره باید منبع دیگری پیدا و با overlap 2021، OHLC geometry، timezone، tick/volume semantics و feed difference کنترل شود. تا قبل از پذیرش آن منبع، هیچ ادعای پوشش 2013–2020 ثبت نمی‌شود.

## مسیر HistData Tick — ۳۱ دسامبر ۲۰۲۶

کاربر آرشیو محلی XAUUSD Tick را از ساختار سال/ماه زیر دارد: YEAR/TickData/HISTDATA_COM_ASCII_XAUUSD_TYYYYMM (در نام پوشهٔ میانی، شکل دارای فاصلهٔ Tick Data نیز پذیرفته می‌شود). برای انتقال عین فایل‌های ماهانه به Release، اسکریپت PowerShell زیر و راهنمای آن به مخزن اضافه شدند:

- tools/data/Upload-HistData-XAUUSD-Ticks.ps1
- docs/EWI_HISTDATA_XAUUSD_TICK_UPLOAD_20261231_FA.md
- .github/workflows/validate-histdata-uploader.yml

انتقال به Release از نوع Draft طراحی شده است. این اسکریپت فایل‌های ماهانه را تغییر نمی‌دهد، Inventory و ماه‌های مفقود را گزارش می‌کند، SHA-256 و اندازهٔ هر فایل را ثبت می‌کند و در صورت قطع اتصال، assetهای از قبل آپلودشده را فقط با تطبیق digest و size از سر می‌گیرد. اسکریپت از انتشار عمومی Release جلوگیری می‌کند.

وضعیت فعلی: اسکریپت و Workflow در main ثبت شده‌اند؛ آزمون خودکار Windows PowerShell 5.1 روی Windows Server 2025 با نتیجهٔ PASS تکمیل شد: Parser و Scan fixture موفق بودند. هنوز هیچ فایل HistData از دستگاه کاربر به GitHub منتقل نشده، هیچ Release مرتبطی ایجاد نشده، و محتوای Tickها Data-QA نشده است. پذیرش بازار/زمان/Spread و مقایسهٔ Feed با HF مرحله‌ای مستقل پس از انتقال خواهد بود. مجوز بازنشر عمومی نیز هنوز اثبات نشده؛ Draft نباید Publish شود.
