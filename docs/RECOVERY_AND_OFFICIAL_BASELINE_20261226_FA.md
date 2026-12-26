# ادامهٔ پژوهش پس از بازیابی Worklog — ۲۶ دسامبر ۲۰۲۶

## مرور و جلوگیری از دوباره‌کاری

در ابتدای این مرحله، Worklog و آخرین گزارش all-degree LEGACY از GitHub دوباره خوانده شدند. کارهای ثبت‌شدهٔ قبلی — کالیبراسیون علّی فرزندها در تمام Degreeهای LEGACY، API پژوهشی 0x0002000A، درخواست تاریخچه از میزبان MQL5، GCC Build و CTest=6/6 — تکرار نشدند.

## ممیزی بازیابی Source

گزارش شاخهٔ پژوهشی 0x0002000A در GitHub موجود است، اما Patch یا Source tree آن در مخزن، Library یا workspace محلی این نشست پیدا نشد. تنها Source قابل بازیابی، Release رسمی v0.2.139 با ABI 0x00020009 و SHA-256 زیر بود:

bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2

بنابراین Build/MetaEditor/MT5 مجدد برای کد پژوهشی 0x0002000A ادعا نمی‌شود و آن کد را از روی شرح گزارش بازسازی نکردم تا دوباره‌کاری یا اختلاف ناخواسته ایجاد نشود.

## خط پایهٔ Probe رسمی

از Source رسمی، هدف ew_target_coverage_probe با GCC 14.2 و CMake Release Build شد. یک اصلاح صرفاً تشخیصی در کپی محلی Probe اعمال شد: مقدار minSwingBars از صفر به ۲٫۵ تغییر کرد و در خط CONFIG چاپ می‌شود. هیچ تغییر Engine یا Release انجام نشد.

CMake configure و Build هدف Probe موفق بودند. CTest در این نوبت اجرا نشد.

## دادهٔ واقعی

منبع همان Dataset تأییدشدهٔ CarlosSilva1/xauusd-ticks، revision d14fc64dc3b0452732e60662d94b500a6bb3d534 و مجوز CC-BY-4.0 است. فایل مادر M15 شامل ۱۱۸٬۲۷۲ کندل واقعی است؛ SHA-256 آن:

6b33f21ac2ed8636eb40662c4e0eb33dbc6e15480ed1bcbdd061ba956f608c086

Slice شش‌ماهه از ۱۸ نوامبر ۲۰۲۵ تا Snapshot هجده مهٔ ۲۰۲۶، ۱۱٬۵۴۵ کندل دارد؛ SHA-256:

894b7d21f24e6b8de4c4d70ab344ffa1e8c51304ff31433a97ac7145499de06e

زمان‌ها UTC هستند؛ Bid/Ask مستقل نگه داشته شد و هیچ کندل مصنوعی، resampling یا gap-fill تولید نشد. ۱۲۶ گپ بیش از سه کندل و بزرگ‌ترین گپ ۲۶۳٬۷۰۰ ثانیه بود.

## ATR و MDF

هر دو Probe با topSens=0.1، subSens=0.16، minSwingBars=2.5، maxSubTests=0، maxAnchors=0 و maxCandidatesPerLeg=0 اجرا شدند. ورودی Quote-aware بود.

| روش | نتیجه | توضیح |
|---|---|---|
| ATR | INCOMPLETE_NO_SNAPSHOT | اجرای ابزار در محیط فرمان پیش از Snapshot و PROBE_COMPLETE خاتمه یافت؛ لاگ ۰ بایت بود، بنابراین علت دقیق داخلی موتور مشخص نیست. |
| MDF | INCOMPLETE_TIMEOUT | timeout صریح ۲۴۰ثانیه، کد خروج ۱۲۴؛ فقط DATA/CONFIG ثبت شد و Snapshot/PROBE_COMPLETE وجود نداشت. |

از این دو اجرا هیچ تعداد Pivot/Wave، Root status یا Trade outcome استخراج نشده است. این موارد PASS یا FAIL ساختاری نیستند؛ هر دو INCOMPLETE باقی می‌مانند.

## Release و اقدام بعدی

Release رسمی v0.2.139 / ABI 0x00020009 بدون تغییر باقی ماند. هیچ Candidate یا ZIP جدیدی ساخته نشد و تست MT5 تأییدشدهٔ کاربر تکرار نشد.

گام بعدی ثبت Source/Patch شاخهٔ 0x0002000A به‌عنوان Artifact قابل بازیابی است؛ سپس از همان Source، ریشه‌یابی Rootهای unresolved در 6M/12M و تکمیل آزمون‌های 24M–60M ادامه پیدا می‌کند. پس از آن ATR و MDF باید هرکدام جداگانه با خروجی کامل بررسی شوند.
