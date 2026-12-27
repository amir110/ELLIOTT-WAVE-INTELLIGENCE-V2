# گزارش پاک‌سازی کتابخانه و بازاجرای Patch علّی LEGACY — ۲۷ دسامبر ۲۰۲۶

## مرور مرجع کار
- فایل `PROJECT_WORKLOG.md` در GitHub کامل دریافت و مرور شد: 3,944 خط و 327 عنوان/بخش.
- نقاط حاکم بر ادامه تأیید شد: Count/Root و پایداری Parent/Child هنوز باز است؛ پس از آن Target/Projection/Trade Geometry و Reward/Risk؛ ATR/MDF و Performance در مرحلهٔ بعد.
- سه‌تایم‌فریمی Parity، Smoke و گیت قبلی MetaEditor/MT5 بسته‌اند و دوباره اجرا نشده‌اند.
- Release رسمی `ElliottWave_MQL5_v1.70.14_CPP_Migration_v0.2.139.zip` با SHA-256 `bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2` و ABI `0x00020009` بدون تغییر می‌ماند.

## پاک‌سازی Library
- تعداد فایل‌ها پیش از پاک‌سازی: 350؛ پس از پاک‌سازی نهایی و حذف نسخهٔ تکراری پارت ۱ دادهٔ Tick: 76؛ حذف: 274 فایل.
- حذف‌شده‌ها: بسته‌های قدیمی Migration/Delivery تا v0.2.138، Evidence و آرشیو Parity بسته‌شده، Snapshotهای تکراری Worklog، Patch/Logهای Candidate منقضی و نسخه‌های تکراری اسناد.
- حفظ‌شده‌ها: بستهٔ رسمی v0.2.139، ورودی خام و Evidence عمومی Hugging Face، شواهد پنج‌سالهٔ Target/Trade، اسناد طراحی/معماری اصلی، گزارش‌های باز Count/Root و Target/Trade، و Bridge/تصاویر مرجع Indicator.
- پاک‌سازی فقط در Library انجام شد؛ مخزن GitHub و ZIP رسمی تغییر نکردند.

## بازیابی و بازاجرای Causal LEGACY
- Patch نهایی از GitHub Actions Artifact بازیابی شد؛ Git blob SHA-1 محلی با GitHub برابر `93ff8f5261f0fc45ab7360c88fb3f90ae93d3f37`.
- SHA-256 واقعی Patch فشرده `0ae300804294795e8c866e92d7282bce6e898fcd79f15b458570620e9d5db2b8` و Patch خام `279f9c29d12eab5cbe71066d11e9402e9dbfcc32c53927a5e8c42b20ccb0ee56` است.
- Manifest قدیمی با دو SHA-256 واقعی Patch و نیز hashهای Source/Test محلی مغایر بود؛ در شاخهٔ پژوهشی اصلاح شد و Logهای مستقل replay به GitHub اضافه شدند.
- Patch روی استخراج تازه از رسمی v0.2.139، برای هر 14 فایل dry-run و apply موفق داشت.
- GCC 14.2/CMake Release build کامل شد؛ `ew_target_coverage_probe` نیز جداگانه Build شد؛ CTest برابر `6/6 PASS` شد.

## دادهٔ واقعی و Probe
- CSV عمومی Hugging Face: 118,272 ردیف OHLC مشاهده‌شده؛ SHA-256 `6b33f21ac2ed8636eb4064c0eeb33dbc6e154c80ed1bcbdd061ba956f608c086`; revision `d14fc64dc3b0452732e60662d94b500a6bb3d534`; CC-BY-4.0.
- Snapshot مشترک `2026-05-18T00:00:00Z`، روش LEGACY، 90 روز warm-up، minSwingBars=2.5؛ دادهٔ مصنوعی، resampling، interpolation و gap-fill صفر.
- نتیجهٔ موجود 6M: محاسبه کامل، 957 Pivot/123 Wave/7 Validated؛ Root `ATTEMPT_RESULT_NOT_SELECTED` و Count هنوز پذیرفته نیست.
- اجرای 12M با Parent-scoped child range و Parent-confirmation gate شروع شده است. Slice: 29,429 rows، از `2025-02-17T00:00:00Z` تا Snapshot مشترک؛ SHA-256 `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`. نتیجه فقط پس از `PROBE_COMPLETE` ثبت می‌شود.
- اجرای 24M هنوز شروع نشده است.
- TradeAdvisor در این Probe خاموش است؛ از این اجرا نتیجه‌ای دربارهٔ Target، Projection، Trade Geometry یا Reward/Risk استنتاج نمی‌شود.

## گزارش‌ها و شاخهٔ مرجع
- بازاجرای مستقل Build/CTest و شواهد: `docs/CAUSAL_LEGACY_BUILD_REPLAY_20261227_FA.md` در شاخهٔ پژوهشی.
- Patch/Manifest/شواهد: `research/causal-legacy-child-20261227`.
- این مرحله Release ZIP یا ABI جدید تولید نمی‌کند.


## تصحیح وضعیت بعد از اجرای مجدد ۱۲ماهه و تطبیق Release داده
- اجرای 12M با Cache در 900.006s به `INCOMPLETE_TIMEOUT` رسید؛ اجرای بدون Cache نیز در 900.005s Timeout شده بود. هیچ Snapshot نهایی تولید نشد؛ بنابراین توضیح قبلی این سند که منتظر `PROBE_COMPLETE` است، با این نتیجهٔ بعدی superseded می‌شود.
- بررسی GitHub Release با tag `hf-xauusd-ticks-2021-2026-v1` نشان داد هر ۱۰ پارت Tick و Index در دارایی‌های Release وجود دارند. فایل محلی Library برای part-01 با SHA-256=`84294baee60cd2bc58341120e4406d53daf7e1c1a0d69b4c4f54c2e1ed52a335` و اندازهٔ 266,759,522 بایت دقیقاً با دارایی Release تطبیق داشت و حذف شد. پس از این حذف: 76 فایل باقی و 274 فایل از 350 فایل اولیه حذف شده‌اند.
