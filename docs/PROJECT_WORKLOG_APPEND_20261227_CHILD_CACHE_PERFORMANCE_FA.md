# ثبت بهینه‌سازی Cache فرزند LEGACY و Probeهای واقعی — ۲۷ دسامبر ۲۰۲۶

## بهینه‌سازی ایمن
- Child LEGACY برای بازه‌های یکسان قبلاً Swingها را دوباره می‌ساخت؛ در مسیر ATR/MDF cache وجود داشت اما در Child LEGACY نبود.
- Cache جدید فقط خروجی خام Swing را نگه می‌دارد. کلید شامل Start/End، جهت، Confirmation و بیت‌های Sensitivity است؛ داده/پروفایل/پارامترهای باقی‌مانده در همان Analyze ثابت‌اند. Cache در شروع Analyze پاک می‌شود و در Root replay snapshot نیز capture/restore می‌شود.
- هیچ سقف Anchor/Candidate/Sub-test یا Budget جدیدی اضافه نشد.
- Patch مستقل `CAUSAL_LEGACY_CHILD_CACHE_20261227.patch` در شاخهٔ پژوهشی Commit شده و Manifest SHA-256 آن به‌روزرسانی شد.
- Build پس از تغییر موفق و CTest برابر `6/6 PASS`.

## برابری و سرعت 6M
- اجرای 6M Cacheشده: `PROBE_COMPLETE`, `searchComplete=1`, `incomplete=0`.
- 957 Pivot، 123 Wave، 7 Validated، 116 Provisional، 1 In-progress.
- Root نگه‌داشته‌شده: 12 Leg کامل، 6 Validated، 6 Unvalidated؛ Refinement attempt انتخاب نشد. این دو شمارنده جدا هستند.
- زمان 15.77s، در برابر 34.659s قبلی؛ حدود 54.5% کاهش.
- این نتیجه با خروجی ساختاری قبلی ثبت‌شده برابر است؛ Release رسمی و ABI تغییر نکرده‌اند.

## مقیاس 12M و 24M
- اجرای 12M بدون Cache پس از 900s به `INCOMPLETE_TIMEOUT` رسید.
- اجرای 12M با Cache روی همان slice و همان SHA (29,429 rows؛ `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`) اکنون در حال اجراست؛ تا خروجی کامل نتیجه اعلام نمی‌شود.
- ورودی 24M آماده است: 52,982 rows؛ SHA-256 `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`. Probe 24M هنوز اجرا نشده است.
- پروفایل Probe: `maxAnchors=0`, `maxCandidatesPerLeg=0`, `maxSubTests=0`; `maxDegrees=3` و `maxValidationDepth=3` محدودهٔ درجهٔ صریح پروفایل چارت‌اند، نه سقف پنهان منابع.

## Library
- شمارش نهایی پس از حذف یک duplicate دیگر: 350 فایل پیش از پاک‌سازی، 77 باقی‌مانده، 273 حذف‌شده.
- ZIP رسمی v0.2.139، دادهٔ خام و شواهد HF، اسناد طراحی اصلی و گزارش‌های باز Count/Root/Target/Trade حفظ شدند.


## نتیجهٔ نهایی ۱۲ماهه — به‌روزرسانی ۲۷ دسامبر
- 12M بدون Cache: `INCOMPLETE_TIMEOUT` در 900.005s.
- 12M با Child LEGACY cache و همان 29,429 rows / همان SHA: `INCOMPLETE_TIMEOUT` در 900.006s. هیچ `PROBE_COMPLETE` یا Snapshot نهایی به دست نیامد.
- بنابراین Cache فقط 6M را به‌طور تکرارپذیر سریع‌تر کرد؛ گلوگاه مقیاس 12M حل نشده است. 24M اجرا نشده و باید تا profiling 12M متوقف بماند.
