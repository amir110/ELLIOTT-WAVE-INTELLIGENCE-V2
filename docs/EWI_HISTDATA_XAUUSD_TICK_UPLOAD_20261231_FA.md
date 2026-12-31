# انتقال آرشیو ماهانهٔ HistData XAUUSD Tick به GitHub Release

## ساختار ورودی

هر دو نام پوشهٔ TickData و Tick Data پذیرفته می‌شوند:

    HistData/
      2009/
        TickData/
          HISTDATA_COM_ASCII_XAUUSD_T200903.zip
          HISTDATA_COM_ASCII_XAUUSD_T200904.zip
      2010/
        Tick Data/
          HISTDATA_COM_ASCII_XAUUSD_T201001.zip

نام فایل باید با الگوی HISTDATA_COM_ASCII_XAUUSD_TYYYYMM (با یا بدون پسوند فایل) منطبق باشد و سال آن با پوشهٔ سال مطابقت کند. برای هر ماه دقیقاً یک فایل پذیرفته می‌شود؛ وجود نسخهٔ تکراری یا نام ماه نامعتبر باعث توقف می‌شود.

## مقصد و محدودیت‌ها

- Repository: amir110/ELLIOTT-WAVE-INTELLIGENCE-V2
- برچسب Draft پیش‌فرض: histdata-xauusd-ticks-source-v1
- فایل‌های ماهانه عیناً منتقل می‌شوند؛ هیچ Extract، Rename، Re-compress، Merge یا تغییر محتوایی انجام نمی‌شود.
- هر Release asset باید کمتر از ۲ GiB باشد؛ مجموع حجم Release محدودیت کلی ندارد و تا ۱۰۰۰ asset مجاز است. بنابراین فایل‌های ماهانه مستقلاً آپلود می‌شوند.

## پیش‌نیاز ویندوز

GitHub CLI را نصب کن: https://cli.github.com/

در PowerShell:

    gh auth login --hostname github.com --web
    gh auth status --hostname github.com

حساب باید اجازهٔ نوشتن در مخزن را داشته باشد.

## اجرا

ابتدا فقط Inventory و Hash را بساز:

    .\tools\data\Upload-HistData-XAUUSD-Ticks.ps1 -RootPath 'D:\MarketData\HistData' -ReportDirectory 'D:\EWI_Reports\HistData'

این فرمان Release نمی‌سازد و چیزی آپلود نمی‌کند. دو فایل گزارش محلی می‌سازد:
- HISTDATA_XAUUSD_TICK_MANIFEST_v1.csv
- HISTDATA_XAUUSD_TICK_UPLOAD_SUMMARY_v1.txt

پس از بازبینی تعداد فایل‌ها، بازهٔ ماهانه و Missing months، انتقال را اجرا کن:

    .\tools\data\Upload-HistData-XAUUSD-Ticks.ps1 -RootPath 'D:\MarketData\HistData' -ReportDirectory 'D:\EWI_Reports\HistData' -Upload

اسکریپت پوشه‌های سال را پیمایش می‌کند، فقط فایل‌های الگوی HistData را انتخاب می‌کند، تطبیق سال/ماه و تکراری نبودن را کنترل می‌کند، SHA-256 هر آرشیو را می‌سازد، سپس یک Release از نوع Draft ایجاد یا ادامه می‌دهد و فایل‌ها را یکی‌یکی آپلود می‌کند. اندازه و digest SHA-256 ثبت‌شده در GitHub برای هر asset با فایل محلی تطبیق داده می‌شود.

## ادامه پس از قطع اتصال

همان فرمان دارای -Upload را دوباره اجرا کن. فایل‌های قبلی فقط وقتی Skip می‌شوند که GitHub اندازه و SHA-256 یکسانی را گزارش کند. فایل هم‌نام با محتوای متفاوت خودکار جایگزین نمی‌شود. Upload ناقص با وضعیت starter حذف و دوباره ارسال می‌شود.

## مرز این مرحله و Data QA

این اسکریپت فقط Inventory، Hash و انتقال بی‌تغییر فایل‌های اصلی را انجام می‌دهد. محتوای داخلی Tickها هنوز تأیید نشده است. پس از انتقال باید روی آرشیوهای ماهانه:
- بازشدن و استخراج کامل ZIP و کنترل CRC؛
- شناسایی فایل داخلی، Header و تعداد ستون‌ها؛
- کنترل DateTime، Bid، Ask و Volume؛
- قیمت مثبت و متناهی، Ask >= Bid و Spread؛
- توالی Timestamp، تکراری‌ها، Gapها و توزیع تعداد Tick در روز/ماه؛
- تبدیل زمانی طبق قرارداد HistData یعنی EST ثابت و بدون DST به UTC؛
- مقایسهٔ بازهٔ مشترک ۲۰۲۱ با Feed منبع HF، بدون ادغام بی‌بررسی دو Feed؛

را اجرا کنیم. فایل خام تغییر نخواهد کرد و هر خروجی پاک‌سازی‌شده باید Artifact مشتق‌شده با Manifest جدا باشد.

**انتشار عمومی متوقف می‌ماند** تا Data QA قبول شود و مجوز بازنشر HistData نیز مستقل روشن شده باشد. Draft بودن Release به معنی پذیرش داده یا داشتن مجوز بازنشر عمومی نیست.
