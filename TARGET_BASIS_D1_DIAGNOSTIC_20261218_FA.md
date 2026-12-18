# گزارش تشخیصی مبنای Projection و پوشش Target — ۱۸ دسامبر ۲۰۲۶

## نتیجه

در این بررسی هیچ تغییر تولیدی در C++ یا MQL5 اعمال نشد. بستهٔ canonical نسخهٔ v0.2.129 با SHA-256 ثبت‌شده در Library، از نو Clean Release Build شد و آزمون پذیرش واقعی CTest با نتیجهٔ ۱/۱ PASS اجرا شد.

## داده و روش

- دادهٔ واقعی XAUUSD روزانه با منشأ فید عمومی Dukascopy، بدون کندل مصنوعی یا درون‌یابی: ۶۰۱ کندل از ۲۰۲۵-۰۱-۰۱ تا ۲۰۲۶-۱۲-۰۴.
- پروفایل اصلی: LEGACY، topSens=0.18، subSens=0.12، minParentBars=12، maxDegrees=3، maxValidationDepth=3؛ سقف‌های جست‌وجو در حالت production/unlimited.
- Walk-forward با گام یک کندل: ۴۸۲ پیشوند.

## یافته‌ها

- Walk-forward: success=477/482، complete=482/482، حداکثر تعداد Waveهای structureValidated در هر snapshot برابر ۱؛ basisEligibleSnapshots=0، basisEligibleWaves=0، targetSnapshots=0 و totalTargets=0.
- Trace کامل: ۴٬۵۸۵ خط، ۲۸۲ Pivot، ۶۱ Wave و صفر Target؛ هیچ budget stop ثبت نشد.
- زنجیرهٔ ریشهٔ منتخب W-X-Y-X2-Z بود. W در بازهٔ bar 4..335 تأیید شد، اما X در 335..381، Y در 381..402، X2 در 402..465 و Z در 465..513 تأیید ساختاری نشدند.
- Sweep تشخیصی minParentBars در مقادیر ۳، ۶، ۹، ۱۲ و ۱۸ انجام شد. در تمام حالت‌ها فقط یک Wave معتبر و صفر Target وجود داشت؛ تغییر این حد فقط تعداد SHORT و NO_CANDIDATE را جابه‌جا کرد.
- ممیزی سورس، انتقال legStructureValidated از شمارش به WaveOutput را تأیید کرد. شواهد فعلی از گم‌شدن این پرچم در خروجی Wave حمایت نمی‌کند.
- نبود مبنای معتبر، Target Builder را پیش از محاسبهٔ Target متوقف می‌کند. این رفتار با قاعدهٔ ایمنی پروژه سازگار است؛ موج Provisional/Unvalidated نباید Target یا مجوز معامله بگیرد.

## تصمیم و گام بعدی

در این تاریخچهٔ D1، مسئله کمبود بودجه یا صرفاً minParentBars نیست. وضوح روزانه برای حل اجزای فرعیِ ساختار انتخاب‌شده کافی نبوده است. بنابراین شرط اعتبار ساختاری و تنظیم production تغییر داده نشد.

برای ادامه، دادهٔ واقعی BID و UTC در M5 و M15 از ۲۰۲۵-۰۱-۰۱ تا ۲۰۲۶-۱۲-۱۷ لازم است. اسکریپت PowerShell و Probe مستقل C++ آماده شده‌اند. پس از دریافت CSVها، هر پنج روش Pivot به‌صورت مستقل اجرا می‌شوند؛ فقط در صورت تشکیل مبنای ساختاری معتبر، هندسهٔ Target و Trade Permission بررسی خواهد شد.

## منابع و محدودیت

- Dukascopy-node ابزار متن‌باز مستقل برای دریافت دادهٔ فید عمومی Dukascopy است، نه محصول رسمی یا مورد تأیید Dukascopy.
- قیمت OTC ممکن است با فید بروکر MT5 کاربر متفاوت باشد.
- اجرای M5/M15 هنوز انجام نشده است؛ برای آن به CSVهای واقعی نیاز است.

منابع: https://www.dukascopy-node.app/instrument/xauusd ، https://www.dukascopy-node.app/output-formats ، https://www.dukascopy-node.app/config/cli