# بررسی مسیر استفاده از Tickهای Hugging Face در C++ Probe — 2026-12-23

## نتیجهٔ مرور سورس v0.2.135

مسیر داده از نظر قرارداد ستون‌ها و quote snapshot با C++ Probe سازگار است:

1. Converter ورودی Parquet را به‌صورت batch می‌خواند و ستون‌های timestamp، Bid، Ask و حجم هر طرف را حفظ می‌کند.
2. OHLC هر تایم‌فریم از Tickهای واقعی داخل bucket UTC ساخته می‌شود؛ هیچ ردیف خالی، gap-fill یا قیمت تخمینی ساخته نمی‌شود.
3. timestamp خروجی Unix epoch milliseconds است. Parser در C++ برای مقادیر بزرگ‌تر از 1e12 آن را بر 1000 تقسیم می‌کند؛ بنابراین داخل Engine به epoch seconds تبدیل می‌شود.
4. ستون spread عدد صحیح Point است. Converter آن را از `Ask-Bid` آخرین Tick همان کندل محاسبه می‌کند؛ سپس C++ در snapshot قیمت جاری، Ask را از Bid Close + spread*Point بازسازی می‌کند. از آنجا که Bid Close نیز آخرین Tick همان کندل است، این بازسازی برای quote همان Tick معتبر است، نه یک تخمین از spread میانگین.
5. قیمت‌های Ask OHLC و حجم Bid/Ask در CSV/metadata نگهداری می‌شوند؛ Probe فعلی، OHLC سمت Bid را ورودی ساختار قرار می‌دهد و از spread کندل snapshot برای Quote جاری TradeAdvisor استفاده می‌کند.
6. CSV runner timestampها را برای هر window strictly increasing کنترل می‌کند. M5/M15 زیر 500 کندل و تایم‌فریم‌های دیگر زیر 50 کندل وارد Probe نمی‌شوند.
7. Runner فقط نتیجه را COMPLETE اعلام می‌کند اگر return code صفر، PROBE_COMPLETE حاضر، incomplete=0، success=engineRuns و searchComplete=engineRuns باشد. Timeout به‌صراحت INCOMPLETE_TIMEOUT است.
8. Preset v0.2.134 مقدار `InpMaxSubTests=0` دارد. Probe مقدار پیش‌فرض override را صفر نگه می‌دارد و محدودیت‌های maxSubTests/maxAnchors/maxCandidatesPerLeg را به‌عنوان سقف اکتشافی تحمیل نمی‌کند؛ مقدارهای واقعی config در log چاپ می‌شوند.

## آزمون‌های قابل تکرار اجراشده در این نشست

- Python `py_compile` برای هر دو اسکریپت Hugging Face: PASS.
- CMake target `ew_target_coverage_probe` در build کم‌حجم: PASS.
- GCC Release build قبلی سورس کامل و اجرای مجدد CTest: PASS، 3/3.
- ZIP پروژه: CRC PASS، 170 entry.
- کنترل محتویات ZIP: هر دو اسکریپت HF و `build-windows.ps1` حاضر؛ صفر فایل Parquet/BI5 خام در ZIP.

## مرز آزمون انجام‌شده و انجام‌نشده

اعتبارسنجی 286,823,542 Tick از منبع HF قبلاً در GitHub Actions موفق شده است. این امر، کیفیت ورودی و Point grid را ثابت می‌کند؛ اما اجرای C++ Probe روی OHLC مشتق‌شده از آن Tickها هنوز انجام نشده است.

Parquet خام پس از Run اعتبارسنجی حذف شده و artifact فقط Manifest تجمیعی و hashها دارد. محیط محلی این نشست نیز دسترسی شبکه/DNS برای دریافت فایل Parquet ندارد. بنابراین اجرای Probe واقعی روی HF در این نشست ممکن نشد و هیچ Target/Projection/Trade result برای آن گزارش نمی‌شود.

هیچ سرویس، connector یا ابزار جدیدی به پروژه اضافه نشده است. منبع C++ v0.2.135 و اسکریپت‌های ingest در بستهٔ فعلی باقی می‌مانند؛ کد production engine، ABI، Indicator و EA در این code-review تغییر نکردند.
