# بازاجرای مستقل Build و CTest برای Patch کالیبراسیون علّی LEGACY — ۲۷ دسامبر ۲۰۲۶

## مبنا و صحت Patch
- نسخهٔ پایه: رسمی v0.2.139؛ SHA-256: `bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2`.
- Branch پژوهشی: `research/causal-legacy-child-20261227`.
- باینری Patch از GitHub Actions artifact بازیابی شد. Git blob SHA-1 محلی و GitHub دقیقاً `93ff8f5261f0fc45ab7360c88fb3f90ae93d3f37` است.
- SHA-256 تأییدشدهٔ Patch فشرده: `0ae300804294795e8c866e92d7282bce6e898fcd79f15b458570620e9d5db2b8`.
- SHA-256 تأییدشدهٔ Patch خام پس از gunzip: `279f9c29d12eab5cbe71066d11e9402e9dbfcc32c53927a5e8c42b20ccb0ee56`.
- `gzip -t`، `patch --dry-run -p1` و اعمال واقعی Patch روی استخراج تازهٔ v0.2.139 موفق شدند؛ ۱۴ فایل تغییر کردند.
- بررسی Manifest قدیمی اختلاف دو مقدار SHA-256 را نشان داد. مقادیر Manifest با باینری واقعی Patch برابر نبودند؛ این گزارش و Manifest اصلاح‌شده مقادیر محاسبه‌شده از فایل بازیابی‌شده را ثبت می‌کنند.

## Build و آزمون
- GCC 14.2 / CMake Release configure و build کامل موفق شدند.
- Target ابزار پژوهش `ew_target_coverage_probe` نیز به‌صورت جداگانه Build شد.
- CTest: `6/6 PASS`، شامل آزمون `ew_legacy_causal_calibration_tests`.
- Fixture علّی همان تست مستقل شامل ۸۲ کندل واقعی XAUUSD/D1 و پنجرهٔ ۲۰روزه برای آزمودن قرارداد است؛ این Fixture جایگزین پذیرش بازار ۹۰روزه/چندماهه نیست.
- Logهای خام configure، build، probe-build، dry-run و CTest در پوشهٔ `evidence/` همین شاخه نگهداری می‌شوند.

## داده و اجرای بازار
- دادهٔ واقعی M15 از Hugging Face، ۱۱۸٬۲۷۲ ردیف OHLC مشاهده‌شده با SHA-256 `6b33f21ac2ed8636eb4064c0eeb33dbc6e154c80ed1bcbdd061ba956f608c086`.
- اجرای ۶M پیشین: محاسبه کامل، اما Root `ATTEMPT_RESULT_NOT_SELECTED`؛ Count پذیرفته نیست.
- اجرای ۱۲M بدون Cache در 900.005s و اجرای تکراری با Child cache در 900.006s هر دو `INCOMPLETE_TIMEOUT` شدند؛ هیچ‌کدام `PROBE_COMPLETE` تولید نکردند.
- ۲۴M نهایی اجرا نشده است؛ ابتدا باید گلوگاه ۱۲M با instrumentation و profiling دقیق مشخص شود.
- TradeAdvisor در این Probe خاموش است؛ این اجرا هیچ ادعایی درباره Target، Projection، Trade Geometry یا Reward/Risk ندارد.

## حریم نسخهٔ رسمی
- هیچ DLL/ABI/MQL5 یا Release ZIP تغییر نکرده است.
- ABI رسمی `0x00020009` و گیت MT5 تأییدشدهٔ کاربر دست‌نخورده هستند.
- این شاخه پژوهشی است و ZIP تحویل جدید ساخته نشده است.
