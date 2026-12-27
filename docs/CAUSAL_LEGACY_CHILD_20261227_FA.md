# پیاده‌سازی پژوهشی کالیبراسیون علّی LEGACY برای Top و Child — ۲۷ دسامبر ۲۰۲۶

## مبنا و دامنه
- مبنای کد: بستهٔ رسمی v0.2.139، ABI رسمی 0x00020009.
- SHA-256 بسته: bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2
- این Patch روی یک کپی پژوهشی است؛ Release رسمی و ABI عمومی تغییر نکرده‌اند.
- روش‌های ATR/MDF/SMC خارج از دامنه‌اند.

## تغییرات کد
- پروفایل rolling علّی برای LEGACY با محاسبهٔ O(N) و پنجرهٔ زمانی trailing.
- آمار هر bar فقط از داده‌های همان bar و قبل از آن ساخته می‌شود.
- فرمول آستانه:
  threshold(t) = max(sensitivity × rollingWindowRange(t), minSwingBars × rollingAverageLogRange(t))
- پروفایل آماری مشترک بین Top و Child LEGACY؛ حساسیت هر مسیر مستقل است.
- Metadata شامل profile ID، بازهٔ Calibration، range، average log range، threshold، floor، تعداد نمونه، completeness، causalAtConfirmation و lookaheadBars است.
- Metadata فقط در زمان تأیید Pivot در Ledger تثبیت می‌شود؛ رکورد تأییدشده بازنویسی نمی‌شود.
- Pivot موقت/Preview و Pivotهایی که تأییدشان پس از evalEnd است Metadata قطعی نمی‌گیرند.
- قابلیت با گزینهٔ پژوهشی C++ opt-in است؛ مقدار پیش‌فرض 0 است تا رفتار پیش‌فرض v0.2.139 بدون تغییر بماند. برای پژوهش اصلی مقدار Calibration برابر 90 روز است.
- هیچ ABI/MQL5 یا Release package تغییر نکرد.

## آزمون‌ها
Build تمام targetها تکمیل شد.
CTest: 6/6 PASS:
1. ew_legacy_real_market_tests
2. ew_registry_abi_real_market_tests
3. ew_alternate_count_model_tests
4. ew_analysis_abi_tests
5. ew_sub_resolver_chronology_tests
6. ew_legacy_causal_calibration_tests

Fixture آزمون علّی، دادهٔ مشاهده‌شدهٔ واقعی XAUUSD/D1 دارد: 82 کندل. برای آزمون قرارداد پنجرهٔ 20روزه انتخاب شد تا warm-up و عدم نگاه به آینده روی Fixture قابل آزمون باشد؛ این Fixture آزمون پذیرش بازار 90روزه یا 6M/12M/24M نیست.
خروجی مستقیم:
PASS: causal LEGACY calibration contracts | realBars=82 | windowDays=20 | readyBar=17 | pivots=5 | engineLedgerPivots=4 | targetBar=42

موارد تحت پوشش: no-lookahead، ثبات Pivot در Context هم‌پوشان، اشتراک rolling statistics بین Top/Child، حساسیت/profile ID جداگانه، Metadata فریز‌شده در تأیید، و عدم اعطای Metadata نهایی به Preview.

## محدودیت‌ها و گام بعد
- گیت پژوهشی هنوز باز است: اجرای واقعی 6M/12M/24M با پنجرهٔ 90روزه و Snapshot ثابت، بررسی Root/Parent/Child fingerprint و دوگسترشی پایداری انجام نشده.
- اتصال گزینه به ABI/MQL5 عمدیّاً انجام نشده تا پیش از پذیرش Count، میزبان/Release تغییر نکند.
- رفتار Root hysteresis در حالت rolling causal نیازمند بازبینی مستقل است؛ مسیر قدیمی از آستانهٔ سراسری استفاده می‌کرد.
- مقدار selectedThreshold تشخیصی قدیمی باید در خروجی‌های آینده از Metadata per-pivot تفکیک و تفسیر شود.
- هیچ Trade permission جدیدی از این Patch نتیجه‌گیری نمی‌شود؛ Provisional/unconfirmed همچنان غیرمجاز است.

