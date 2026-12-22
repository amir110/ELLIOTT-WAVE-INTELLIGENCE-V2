# پیگیری یکپارچهٔ اعتبارسنجی — v0.2.131

## چرا v0.2.131؟
بله، بستهٔ کامل لازم است. v0.2.130 هم یک بستهٔ کامل مهاجرت بود، نه فایل MQ5 جداگانه؛ اما پس از بررسی خروجی M5 یک ایراد در ورودی Indicator کشف شد: مقدار پیش‌فرض InpMaxSubTests برابر 3000 بود و مقدار صفر به C++ نمی‌رسید. نسخهٔ v0.2.131 این مشکل را اصلاح می‌کند: مقدار پیش‌فرض صفر است و بدون clamp به موتور منتقل می‌شود. مقدار مثبت فقط برای اجرای تشخیصی محدود است.

همچنین EA اکنون تلاش تحلیل اصلی را قبل از اجرا برای همان کندل ثبت می‌کند تا نتیجهٔ ناقص/شکست‌خورده باعث اجرای full analysis در هر Tick نشود. تلاش مجدد به کندل بعدی می‌رسد.

## Registry / Competing Root
تغییرهای v0.2.130 حفظ شده‌اند: فیلتر و quota مستقل برای Rootهای رقابتی فعال/تاریخی و Alternateهای فعال/تاریخی، به‌علاوهٔ Registry history جدیدترین‌محور. این‌ها فقط نمایش را محدود می‌کنند؛ هیچ Node، Membership، Parent identity، Candidate یا Count از Registry/Archive حذف نمی‌شود.

## ردیابی single-pivot seeds
ردیابی تشخیصی موقت روی ۱۶۰۰ آخرین کندل واقعی بروکر نشان داد:
- M15: ۱۴ مشاهده، ۱۴ Root/Segment context یکتا، همه روی یک High نهایی مشترک با قیمت 3719.26 و زمان epoch=1797538500.
- M5: ۵۹ مشاهده، ۵۸ context یکتا، یک تکرار؛ همه روی یک High نهایی مشترک با قیمت 3712.64 و زمان epoch=1797565500.

بنابراین شمارندهٔ بزرگ، تعداد زیادی پیوت مستقلِ ازدست‌رفته نیست؛ چندین Root hypothesis به یک پیوت انتهایی مشترک اشاره می‌کنند. instrumentation تشخیصی پس از استخراج این نتیجه از سورس تولیدی حذف شد.

## مقایسهٔ LEGACY با سقف ۳۰۰۰ و بدون سقف، همان ۱۶۰۰ کندل
| TF | سقف | نتیجه |
|---|---:|---|
| M15 | 3000 | Search و Validation کامل؛ ۲۴۰ Discovery stop با ۷/۷ retry بازیابی شد |
| M15 | 0 | Search و Validation کامل |
| M5 | 3000 | ناقص؛ 11,226 Discovery budget stop و 445 Child-Hierarchy stop؛ 69 Anchor retry و 10 Parent pending |
| M5 | 0 | Search و Validation کامل |

خروجی نامحدود LEGACY:
- M15: 746 pivots، 91 waves، 2 validated، 89 provisional، 1 in-progress؛ بدون Target و Trade.
- M5: 756 pivots، 132 waves، 4 validated، 128 provisional، 1 in-progress؛ بدون Target و Trade؛ موتور منتظر W2 است.

## MDF نامحدود، پنجرهٔ ۱۶۰۰ کندلی
این اجرا با روش MDF انجام شد و نباید با چارت قبلی LEGACY اشتباه گرفته شود.
- M15: Search/Validation کامل؛ 374 pivots، 54 waves، 24 validated، 30 provisional، 1 in-progress؛ بدون Target/Trade.
- M5: Search/Validation کامل؛ 389 pivots، 134 waves، 41 validated، 93 provisional، 1 in-progress؛ بدون Target/Trade.
- MDF روی کل تاریخچهٔ 46,504 کندلی M15 در مهلت 240 ثانیه تمام نشد؛ این مورد نه PASS است و نه FAIL و بهینه‌سازی MDF بلندمدت باز می‌ماند.

## Target / Projection
روی پنجرهٔ دقیق ۱۶۰۰ کندلی هر دو روش LEGACY و MDF در M15/M5، Target پذیرفته‌شده و Trade setup نداشتند.
روی کل تاریخچهٔ خام بروکر تا 18 دسامبر، هر دو تایم‌فریم LEGACY چهار Target record داشتند: W2 38.2% با actual price=3854.25 پذیرفته شده و 50/61.8/78.6 درصد هنوز projection بودند. هر دو full-history run یک Pending SELL LIMIT تاریخی معتبر داشتند. این setup مربوط به کل تاریخچه تا 18 دسامبر است، نه خروجی ۱۶۰۰ کندل یا سیگنال جاری ۲۲ دسامبر.

فایل‌های بروکر M15 تا 18 دسامبر 13:15 و M5 تا 18 دسامبر 13:30 به وقت سرور می‌رسند؛ چارت جدید تا ۲۲ دسامبر ادامه دارد. دادهٔ جایگزین به CSV بروکر اضافه نشده؛ برای تأیید دقیق endpoint جدید، raw export همان بروکر تا ۲۲ دسامبر لازم است.

## ممیزی EA
پیش‌فرض InpEnableTrading=false باقی مانده. منطق ایستا، دروازه‌های complete Search/Validation، eligibility، mapping به selected-primary، جهت، همهٔ MTFهای لازم، وضعیت actionable، عدم uncertainty/late/already-passed، هندسهٔ سفارش، spread، broker stop distance، حجم/ریسک و جلوگیری از سفارش تکراری را کنترل می‌کند. اما در پوشهٔ چارت‌ها هیچ EA Experts/Journal/retcode/deal log نبود؛ چرخهٔ سفارش واقعی هنوز تأیید نشده و هیچ سفارش زنده‌ای ارسال نشده است.

## Verification / delivery
- GCC 14.2 Release build PASS؛ CTest 3/3 PASS.
- Static delimiter/BOM scan: 28 فایل MQL، صفر ایراد؛ Indicator inputs: 91، نام تکراری صفر.
- ABI همچنان 0x00020008؛ C++ production source و 16 فایل source_reference نسبت به v0.2.130 بدون تغییر.
- v0.2.131 package: ZIP integrity PASS؛ اسکریپت PowerShell، تمام source tree، فایل set profile، EA و Indicator در بستهٔ کامل قرار دارند.
- MetaEditor compile و Windows x64/MSVC build همین نسخه در این محیط انجام نشده‌اند. تأیید کاربر برای v0.2.129 به v0.2.131 تعمیم داده نمی‌شود.

گزارش کامل و لاگ‌های خام در بستهٔ تحویل v0.2.131 و فایل Evidence همراه آن قرار دارند.