# دریافت دادهٔ تاریخی XAUUSD M15 — ۲۰۱۳ تا ۲۰۲۴

## تصمیم منبع

فایل عمومی Pcitycrypto/XAUUSD دادهٔ یک‌دقیقه‌ای را از ۱ نوامبر ۲۰۱۱ تا ۳ ژانویهٔ ۲۰۲۴ در قالب OHLC و tick volume اعلام می‌کند و مجوز آن CC-BY-4.0 است. اما README منبع، timezone و feed اصلی را به‌صراحت مشخص نمی‌کند؛ بنابراین بدون بررسی مستقل زمان‌ها و منشأ، آن فایل را ورودی پذیرش قرار نمی‌دهیم.

منبع انتخاب‌شده برای کیت بعدی، API عمومی قیمت Dukascopy از طریق ابزار واسطهٔ متن‌باز dukascopy-node است. صفحهٔ ابزار برای XAU/USD دسترسی M15 را از ۵ مهٔ ۲۰۰۳ اعلام می‌کند. مستندات CLI می‌گویند تاریخ شروع inclusive و تاریخ پایان exclusive است؛ timestampهای کندل Unix milliseconds و UTC هستند. ابزار واسطه وابسته یا مورد تأیید رسمی Dukascopy Bank SA نیست؛ طبق disclaimer خودش از APIهای عمومی قیمت استفاده می‌کند.

## کیت آمادهٔ اجرا

- Bash downloader: research_artifacts/Acquire_Dukascopy_XAUUSD_M15_2013_2024.sh
- Python validator/merger: research_artifacts/Validate_Dukascopy_XAUUSD_M15_2013_2024.py
- آرشیو محلی: DUKASCOPY_XAUUSD_M15_2013_2024_KIT.zip
- ZIP SHA-256: 56cfbbadd8a1f09d6dbb5a127f04d5f2d63aef44a27f64c0c17e20fca8e7eaf6
- Bash SHA-256: f4798bc54fc653ab41ff98cce2734ee3cec31a61a213deb91727d2ae2b810639
- Python SHA-256: cc88a75c54b08f6412d213296fe149c81638fd5dbb287196fdce251acae8aba7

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