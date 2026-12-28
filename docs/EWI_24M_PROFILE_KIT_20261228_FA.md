# بستهٔ اجرای پروفایل ۲۴ماههٔ EWI روی HF — ۲۸ دسامبر ۲۰۲۶

## هدف
بستهٔ محلی `EWI_24M_PROFILE_KIT.zip` برای گرفتن یک Sample تشخیصی از اجرای نهایی ۲۴ماهه با GCC `gprof` ساخته شد. این بستهٔ پژوهشی است و هیچ فایل Production، ABI یا Release رسمی را تغییر نمی‌دهد.

## منبع داده و مسیر بازتولید
- GitHub Release: `hf-xauusd-ticks-2021-2026-v1`
- HF source: `CarlosSilva1/xauusd-ticks`
- Revision: `d14fc64dc3b0452732e60662d94b500a6bb3d534`
- License declared by source card: CC-BY-4.0
- 10 ZIP shards، 174 Parquet partition، 286,823,542 Tick rows؛ آرشیوها در مجموع حدود 2.65GB هستند.
- Runner اندازه، SHA-256 و CRC هر 10 ZIP را کنترل می‌کند؛ سپس 174 Parquet را استخراج و با Converter رسمی v0.2.139 فقط OHLC مشاهده‌شدهٔ M15 را تولید می‌کند. هیچ synthetic bar، interpolation، resampling یا gap-fill انجام نمی‌شود.
- پنج‌سالهٔ M15 باید 118,272 ردیف و SHA-256 زیر را داشته باشد: `6b33f21ac2ed8636eb4064c0eeb33dbc6e154c80ed1bcbdd061ba956f608c086`.
- Slice دقیق 24M باید 52,982 ردیف و SHA-256 زیر را داشته باشد: `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`.
- Window warm-up از 2024-02-18، شروع Analysis برابر 2024-05-18 و Snapshot ثابت برابر 2026-05-18 UTC است.

## زنجیرهٔ کد
- Base: رسمی v0.2.139، ABI `0x00020009`، ZIP SHA-256 `bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2`.
- Runner ده Patch پژوهشی ثبت‌شده را از Commit ثابت `b804b9fd4eeff3fa8651cd24a397995f2c53c7ea` دریافت می‌کند و Git blob ID هر فایل را پیش از اعمال کنترل می‌کند.
- Sideways Memo عمداً در Patch chain نیست؛ paired replay آن بهبود سرعت نشان نداده است.
- Patchها فقط روی کپی پژوهشی محلی اعمال می‌شوند؛ ZIP رسمی v0.2.139 دست‌نخورده باقی می‌ماند.

## روش Profiling
- Build: GCC Release با `-pg` و frame pointer؛ ابزار `ew_target_coverage_probe`.
- Probe روی Snapshot نهایی 24M، M15، روش LEGACY، Calibration=90D، Child=Parent-scoped، `minSwingBars=2.5`، `maxSubTests=0` و market-structure-only اجرا می‌شود.
- پیش‌فرض 75 ثانیه Sample (قابل تنظیم 30 تا 300 ثانیه) و سپس SIGUSR1 برای خروج کنترل‌شده و نوشتن `gmon.out`.
- `gprof` گزارش کامل و Flat Profile می‌سازد. هیچ سقف مصنوعی برای Anchor/Candidate/Sub-test یا Degree اضافه نمی‌شود.
- این یک Sample از تحلیل 24M است، نه اجرای کامل و نه پذیرش ساختاری Root/Count. هیچ نتیجهٔ معاملاتی از آن استنتاج نمی‌شود.

## اجرا و خروجی
- Windows: Windows 10/11 + WSL2 Ubuntu 24.04. اجرای `Run-24M-Profile.ps1` با PowerShell؛ نصب پیش‌نیازها در `README_FA.md`.
- Runner در نسخهٔ اصلاح‌شده به‌صورت پیش‌فرض توزیع `Ubuntu-24.04` را صریحاً هدف می‌گیرد؛ تمام فراخوانی‌های `wslpath` و Bash با `wsl.exe -d Ubuntu-24.04` انجام می‌شوند. بنابراین به توزیع پیش‌فرض WSL وابسته نیست و با وجود `docker-desktop` به‌عنوان default نیز در Ubuntu اجرا خواهد شد. در صورت نام متفاوت توزیع، پارامتر `-Distribution` قابل تنظیم است.
- Linux/WSL مستقیم: `bash run_24m_profile.sh --seconds 75`.
- داده‌ها به‌صورت خودکار از GitHub Release دانلود می‌شوند؛ امکان قرار دادن دستی ده ZIP در `~/ewi_24m_profile_work/downloads` و اجرای `--skip-download` نیز وجود دارد.
- خروجی بازگشتی: `profile-results/EWI_24M_PROFILE_RETURN.zip`؛ شامل gprof، gmon، لاگ Probe، Build/CTest، Hashها و اطلاعات سخت‌افزار؛ فاقد Tick/Parquet/CSV حجیم.

## اعتبارسنجی محلی بسته در زمان ساخت
- `bash -n` برای Runner: PASS.
- `py_compile` برای helperهای Python: PASS.
- بازسازی Slice 24M از M15 پنج‌سالهٔ Evidence واقعی: 52,982 rows، SHA مورد انتظار؛ PASS.
- تست hook توقف `SIGUSR1` روی Build آزمایشی v0.2.139 با GCC 14.2: خروج کد 75، ایجاد `gmon.out` و تولید گزارش gprof؛ PASS.
- ZIP اصلاح‌شده با `unzip -t` اعتبارسنجی شد؛ SHA-256: `09180cd7ce2216f3bfcb43e2f915fddd9aa39b56c0f4df58513e5347e4906251`.
- دانلود 10 آرشیو و اجرای کامل زنجیرهٔ 10 Patch در همین محیط انجام نشد (دسترسی DNS/شبکهٔ کانتینر در دسترس نبود). Runner در دستگاه کاربر تمام Hashها و Patch dry-run/apply را کنترل می‌کند و در هر اختلاف متوقف می‌شود.
- علت خطای اجرای اولیهٔ کاربر شناسایی شد: default WSL برابر `docker-desktop` بود، درحالی‌که Ubuntu 24.04 Bash سالم داشت. نسخهٔ قبلی Runner برای `wslpath` و Bash، distro را مشخص نمی‌کرد. این نقص در نسخهٔ حاضر اصلاح شده است؛ هنوز اجرای مجدد end-to-end کاربر انجام نشده است.

**Status:** Profile kit prepared and local helper tests PASS. WSL distro-selection fix prepared and ZIP integrity PASS. HF end-to-end run and current optimized-chain build remain NOT RUN until the user runs the kit.

## اصلاح Runner پس از گزارش اجرای Full محلی — ۲۸ دسامبر ۲۰۲۶

اجرای اولیهٔ `Run-24M-Full.ps1` پس از Patchهای 03 تا 05 و هنگام کنترل Patch 06 متوقف شد. علت، استفادهٔ یکسان از `sha256sum` برای دو نوع شناسه بود: SHA-256 خام 64رقمی در Patchهای 01 تا 05 و Git Blob SHA-1 چهل‌رقمی در Patchهای 06 تا 10.

اصلاح بسته:
- افزودن `lib/hash_utils.sh` برای تشخیص دقیق قالب و محاسبهٔ Git Blob SHA-1 با Header استاندارد `blob <size>\0`.
- استفاده از همین کنترل هم پیش از اعمال Patch و هم برای اعتبارسنجی فایل‌های Patch موجود در Cache.
- افزودن `tests/test_hash_utils.sh` برای SHA-256، Git Blob SHA-1 و رد Hash نامعتبر/قالب نامعتبر.
- حفظ کنترل `patch --dry-run` پیش از اعمال هر Patch؛ هیچ محدودیت Count، Anchor، Candidate یا Sub-test اضافه نشده و هیچ کنترل Hash حذف نشده است.

هر پنج شناسهٔ Git Blob برای Patchهای 06 تا 10 در Commit ثابت `b804b9fd4eeff3fa8651cd24a397995f2c53c7ea` با مقدار برگشتی GitHub API برابرند. اندازهٔ Patch 06 برابر 9,437 بایت است و با دانلود گزارش‌شده در اجرای کاربر مطابقت دارد.

نتایج آزمون بسته‌بندی:
- Bash syntax و Hash helper tests: PASS.
- Base v0.2.139 archive hash: PASS.
- Hash و اعمال واقعی Patchهای داخلی 01 تا 05 روی نسخهٔ پاک Base: PASS.
- GitHub metadata verification برای شناسه‌های Patchهای 06 تا 10: PASS.
- اعمال کامل 10 Patch و Build/اجرای Full 24M در محیط بسته‌بندی اجرا نشد؛ DNS خروجی در دسترس نبود. وضعیت End-to-end همچنان نیازمند اجرای محلی Kit اصلاح‌شده است.

بستهٔ اصلاح‌شدهٔ Library در مسیر `/EWI_24M_PROFILE_KIT_REBUILT.zip` ذخیره شده است. SHA-256 آن:
`3f6c3c0caf0b9b4ca4d281e50c6a626cf81bce15536681762ec03118c7a785b3`.

این اصلاح صرفاً ابزار پژوهشی محلی را تغییر می‌دهد؛ Release رسمی v0.2.139 / ABI 0x00020009 و سورس تولیدی دست‌نخورده باقی مانده‌اند.


بستهٔ ZIP به‌صورت flat بسته‌بندی شده است؛ فایل‌های آن مستقیماً در پوشهٔ فعلی `EWI_24M_PROFILE_KIT` استخراج می‌شوند و زیرپوشهٔ اضافی ندارند. Cache داده در `~/ewi_24m_profile_work` مستقل از پوشهٔ Kit حفظ می‌شود.
