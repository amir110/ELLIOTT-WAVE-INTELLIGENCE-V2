# پژوهش Calibration علّی تمام Degreeهای LEGACY و درخواست تطبیقی Context از میزبان MQL5

**تاریخ:** ۲۶ دسامبر ۲۰۲۶  
**Release رسمی:** v0.2.139 / ABI 0x00020009 — بدون تغییر  
**ABI شاخهٔ پژوهشی:** 0x0002000A — Release نشده

## خلاصه

در این مرحله Calibration علّی از Swingهای Top-level به Child/تمام Degreeهای روش LEGACY گسترش یافت. پروفایل‌های زمانی برای هر Scale یک‌بار محاسبه و Cache می‌شوند؛ Pivotهای تأییدشده Metadata همان لحظه را نگه می‌دارند. همچنین API پژوهشی برای اعلام وضعیت مرز چپ، Root fingerprint و تاریخ پیشنهادی شروع زودتر اضافه شد و Indicator/EA در کپی پژوهشی به‌جای اتکا به تعداد ثابت کندل، تاریخچه را با `CopyRates` تاریخ‌محور گسترش می‌دهند.

**نتیجهٔ پذیرش هنوز OPEN است:** دادهٔ واقعی 6M/12M با Calibration جدید Root کاملاً تأییدشده و پایدار دوگسترشی تولید نکرد. 24M و آزمون‌های بلندمدت ATR/MDF نیز در محیط فعلی کامل نشدند. هیچ Trade Permission جدیدی برای ساختارهای unresolved صادر نشد.

## داده و تنظیمات

- Dataset: `CarlosSilva1/xauusd-ticks`
- Revision: `d14fc64dc3b0452732e60662d94b500a6bb3d534`
- License: CC-BY-4.0 (بر اساس Dataset card)
- M15 full source: 118,272 کندل برگرفته از Tickهای مشاهده‌شده، با Bid/Ask مستقل.
- Source SHA-256: `6b33f21ac2ed8636eb40662c4e0eb33dbc6e15480ed1bcbdd061ba956f608c086`
- Snapshot: `2026-05-18 00:00 UTC`
- هیچ synthetic bar، resampling، interpolation یا gap filling استفاده نشد.
- `minSwingBars=2.5`، `topSens=0.1`، `subSens=0.16`، `InpMaxSubTests=0`.
- Sidecarهای جدید، UTC epoch milliseconds و منشأ Dataset را صریح ثبت می‌کنند؛ برچسب پیش‌فرض قدیمی MT5 server-time در این اجراها استفاده نشد.

## ۱. تعمیم Calibration علّی به Child/تمام Degreeهای LEGACY

در `BuildSubSwings` روش LEGACY، به‌جای محاسبهٔ دوبارهٔ دامنه از Parent segment، پروفایل rolling علّی از کل Context تا انتهای Snapshot ساخته می‌شود. هر پروفایل فقط از داده‌های موجود تا همان کندل استفاده می‌کند. درخواست‌های متعدد Child با کلید (CalibrationDays، Sensitivity، Floor، Scale، UseLog، ScaleIndex) از Cache مشترک بهره می‌برند.

برای Pivot تأییدشده، Metadata شامل زمان شروع/پایان Calibration، window range، average log range، آستانه، floor، تعداد کندل و profile ID در لحظهٔ تأیید ثبت می‌شود. برای Pivot موقت، `causalAtConfirmation=false` و `lookaheadBars=-1` است؛ هنگام تأیید واقعی، Metadata همان کندل جایگزین و سپس ثابت می‌شود.

این تعمیم فقط به LEGACY مربوط است. Range Fraction، ATR، MDF و SMC هنوز به مدل علّی جدید منتقل نشده‌اند؛ به‌خصوص ورودی `InpCausalCalibrationDays` در MQL فقط وقتی `InpSwingMethod=LEGACY` باشد مؤثر است.

## ۲. نتایج M15 واقعی

### Calibration نودروزه
- **Context 6M:** 11,545 bars؛ 65 Pivot، شامل 64 Pivot تأییدشدهٔ دارای Metadata علّی؛ 31 Wave و 1 Validated. Search/Validation کامل و Budget Stop صفر؛ Root نهایی انتخاب/تأیید نشد.
- **Context 12M:** 23,095 bars؛ 211 Pivot، شامل 210 Pivot تأییدشدهٔ دارای Metadata علّی؛ 32 Wave و 2 Validated. Search/Validation کامل و Budget Stop صفر؛ Root نهایی تأیید نشد.
- **Context 24M:** از سقف 180 ثانیه عبور کرد و Snapshot کامل تولید نکرد؛ `INCOMPLETE_TIMEOUT`.

### Calibration صدوهشتادروزه
- **Context 6M:** تاریخچه برای warm-up کامل کافی نبود؛ `LEFT_BOUNDARY_INCOMPLETE`، صفر Pivot و صفر Root.
- **Context 12M:** 61 Pivot (60 تأییدشده و دارای Metadata علّی)، 27 Wave و صفر Validated؛ Search/Validation کامل ولی Root تأیید نشد.

در این چهار اجرای 6M/12M هیچ Trade Permission صادر نشد. این خروجی Fail-Closed درست است، اما پذیرش شمارش نیست؛ تعداد Wave بیشتر معیار کیفیت نیست و ریشهٔ unresolved بودن Root باید با قوانین ساختاری و Parent/Child trace بررسی شود.

## ۳. Root fingerprint و پایداری دوگسترشی

Fingerprint جدید فقط سلسله‌مراتب Primary انتخاب‌شده را می‌سنجد؛ Alternate Archive که ممکن است با اضافه‌شدن تاریخچه رشد کند، به‌تنهایی Root را ناپایدار نمی‌کند. EndTime/EndPrice موج In-Progress نیز حذف شده تا حرکت طبیعی انتهای موج باعث عوض‌شدن هویت ساختار نشود. Parent identity، Degree، Group، Label، Leg، Pattern و مبدأ ساختار حفظ می‌شوند.

Fingerprint فقط در صورت تأیید تمام Legهای کامل Root غیرصفر است. گسترش Context با Root تأییدنشده، boundary incomplete، resource limit یا timeout پذیرفته نمی‌شود. پذیرش به دو انتقال متوالی با fingerprint یکسان نیاز دارد.

در دادهٔ واقعی این مرحله هنوز دو انتقال متوالی با Root کامل و پایدار مشاهده نشد؛ بنابراین این گیت در بازار همچنان OPEN است.

## ۴. API و میزبان MQL5 در شاخهٔ پژوهشی

ABI پژوهشی به `0x0002000A` تغییر یافت؛ `EW_AnalysisContextRequest` با اندازهٔ 48 بایت و APIهای `EW_AnalysisGetContextRequestSize` و `EW_AnalysisGetContextRequest` اضافه شدند. این Record وضعیت مرز چپ، Search/Validation completion، Resource-limit، زمان ابتدا/انتهای Context، تاریخ پیشنهادی شروع زودتر و Root fingerprint را ارائه می‌دهد. اندازهٔ Config در این ABI برابر 376 بایت است.

Indicator و EA پژوهشی این تاریخ را با overload تاریخ‌محور `CopyRates` درخواست می‌کنند. تا زمان ثبات دوگسترشی Root، Trade flags پاک می‌شوند؛ در صورت عدم دسترسی به تاریخچهٔ قدیمی‌تر یا ناقص‌بودن اجرا، مجوز معامله صادر نمی‌شود. Context پذیرفته‌شده با همان fingerprint در Snapshot بعدی قابل استفادهٔ مجدد است.

## ۵. Build و آزمون

- GCC/C++17 Research Build: PASS.
- CTest: 6/6 PASS.
- MQL static scan: 18 files / 0 issues.
- MetaEditor، Windows/MSVC و MT5 runtime برای ABI پژوهشی اجرا نشدند؛ پس MQL host integration هنوز از نظر کامپایل/اجرای واقعی MetaTrader تأیید نشده است.

## ۶. ATR/MDF، محدودیت‌ها و تصمیم

تلاش‌های 6M ATR و MDF در این نوبت Snapshot کامل و قابل پذیرش تولید نکردند؛ وضعیت هر دو INCOMPLETE است. هیچ Win rate، Expectancy یا نتیجهٔ ساختاری بلندمدت از این اجراها ادعا نمی‌شود. نتایج کوتاه‌مدت ATR14D/30D و MDF30D در Worklog قبلی ثبت شده‌اند و جایگزین آزمون بلندمدت نیستند.

**تصمیم:** کد پژوهشی و API جدید وارد Release رسمی نمی‌شوند. Release رسمی همچنان `v0.2.139` با ABI `0x00020009` و SHA-256 `bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2` باقی می‌ماند. برای Release بعدی، تعمیم یا جایگزینی روش‌ها باید با آزمون واقعی 24M–60M، Parent/Child trace، دوگسترشی Root و سپس MetaEditor/MT5 تأیید شود.
