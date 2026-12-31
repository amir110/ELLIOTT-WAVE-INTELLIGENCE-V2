# استفادهٔ مجدد از HF XAUUSD و منشأ آستانهٔ طبقه‌بندی ۰٫۹۰ — ۳۱ دسامبر ۲۰۲۶

## ۱) HF قبلاً استفاده شده است

دادهٔ مورد استفاده در تحلیل‌های قبلی از مجموعهٔ عمومی CarlosSilva1/xauusd-ticks در Hugging Face تهیه شده است:
- Revision: d14fc64dc3b0452732e60662d94b500a6bb3d534
- License اعلام‌شده در dataset card: CC-BY-4.0
- پوشش Tick: 2021-05-24T00:00:00.256Z تا 2026-05-22T20:59:59.132Z
- 286,823,542 Tick و 174 Parquet partition
- حجم Parquet: 2,652,343,193 بایت
- Point: 0.001 / 3 digits
- اعتبارسنجی Point: PASS، حداکثر خطای fractional-point=9.313225746154785e-10

این منبع برای 2021 به بعد است؛ بنابراین به‌تنهایی تاریخچهٔ 2013–2020 را پوشش نمی‌دهد.

## ۲) وضعیت دادهٔ مشتق‌شده و Release

از 286,823,542 Tick، کندل‌ها مستقیماً از Tickهای مشاهده‌شده با bucketهای تقویمی UTC ساخته شدند؛ Bid و Ask جداگانه OHLC شدند، spread آخرین Tick هر کندل ثبت شد و هیچ synthetic candle، interpolation، gap fill یا resampling انجام نشد.

خروجی کامل M15:
- 118,272 کندل
- SHA-256: 6b33f21ac2ed8636eb4064c0eeb33dbc6e154c80ed1bcbdd061ba956f608c086

ورودی 24ماههٔ مورد استفاده در Root/Count-Lineage کار فعلی، نسخهٔ محدودشدهٔ همین داده است:
- 52,982 کندل
- SHA-256: 2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff

دادهٔ خام از قبل در Release زیر نگهداری شده است:
https://github.com/amir110/ELLIOTT-WAVE-INTELLIGENCE-V2/releases/tag/hf-xauusd-ticks-2021-2026-v1

Release شامل 10 ZIP اصلی Parquet و یک raw archive index است؛ مجموع ZIP shardها حدود 2.65GB است. هیچ نیازی نیست کاربر این داده را دوباره آپلود کند.

## ۳) بازسازی M15 از همان Release

برای قابل‌بازیابی شدن خروجی M15 در همان Release، سه ابزار در مخزن versioned شدند:
- research_artifacts/prepare_hf_xauusd_release_shards.py
- research_artifacts/convert_hf_xauusd_ticks_to_m15.py
- .github/workflows/rebuild-hf-xauusd-m15-release.yml

Workflow ده shard موجود در Release را دانلود و SHA-256 آن‌ها را کنترل می‌کند، 174 فایل Parquet را استخراج می‌کند، M15 را با روش قبلی بازسازی می‌کند و فقط در صورت تطبیق دقیق 118,272 کندل و SHA-256 شناخته‌شده، آرشیو پردازش‌شده را به همان Release اضافه می‌کند.

اولین اجرای Workflow به علت دو تنظیم زیر در setup شکست خورد: Pip cache بدون requirements/pyproject file، و ارجاع به secrets.GH_TOKEN خالی. هر دو اصلاح شدند: cache حذف شد و از built-in github.token با contents:write استفاده می‌شود. اجرای دوم در زمان ثبت این یادداشت در مرحلهٔ دریافت و استخراج shardهای موجود است؛ هنوز نتیجهٔ نهایی و انتشار M15 تأیید نشده است.

## ۴) اسکریپت Windows PowerShell

ابزار زیر به مخزن اضافه شده است:
- tools/data/Get-HF-XAUUSD-M15.ps1

حالت پیش‌فرض فقط آرشیو M15 پردازش‌شده را از Release دانلود می‌کند، SHA-256 آرشیو را با GitHub Release metadata و SHA-256 CSV را با Hash ثابت قبلی تطبیق می‌دهد. گزینهٔ -DownloadRawParquet برای دریافت تمام 10 آرشیو خام حدود 2.65GB و استخراج 174 Parquet وجود دارد. کاربر هیچ داده‌ای را به ما آپلود نمی‌کند؛ اسکریپت صرفاً دانلود محلی Windows است.

اجرای پیش‌فرض پس از انتشار asset پردازش‌شده:
powershell -ExecutionPolicy Bypass -File .\Get-HF-XAUUSD-M15.ps1 -OutputDirectory D:\EWI_Data\HF_XAUUSD_M15

حالت خام:
powershell -ExecutionPolicy Bypass -File .\Get-HF-XAUUSD-M15.ps1 -OutputDirectory D:\EWI_Data\HF_XAUUSD -DownloadRawParquet

## ۵) منشأ دقیق مقدار ۰٫۹۰

این عدد از محاسبهٔ داده یا بهینه‌سازی به‌دست نیامده است. در Source snapshot:
- src/ew_count_evaluator.cpp:390-410: تابع ClassifyCorrection برای variantهای 2/0، اگر ratio[2] < 0.90 باشد EW_PAT_CORRECTION عمومی برمی‌گرداند؛ در غیر این صورت Regular/Expanded/Running Flat طبقه‌بندی می‌کند.
- source_reference/EWEngine.mqh:1850-1872: منطق Legacy، B کمتر از 90% را در تشخیص Zigzag-like استفاده می‌کند و بازهٔ 90–100% را در صورت باقی‌ماندن سطح اعتبارسنجی بالاتر unresolved نگه می‌دارد.
- tests/ew_v17014_foundation_tests.cpp:1125-1141: regression صریح G3:E با ratio2=0.726885 را generic correction / non-Flat-policy eligible نگه می‌دارد.
- source_reference/V1.70.14_BUILD_REPORT.md:27-29: ambiguity بین دو فرضیهٔ A را با بازهٔ 90–100% توضیح می‌دهد.

پس 0.90 آستانهٔ classifier به‌ارث‌رسیده از نسخهٔ Legacy است؛ نباید بدون qualification به‌صورت «قانون جهان‌شمول Elliott Wave» نوشته شود. برخی منابع آموزشی حداقل 90% را برای Flat صریح می‌دانند، از جمله Pure Elliott Wave Rules؛ Elliott Wave International در Waveopedia بیشتر توصیف کیفی «B نزدیک ابتدای A پایان می‌یابد» را بیان می‌کند و عدد 90% را در آن صفحه rule عددی قطعی اعلام نمی‌کند. رویکرد Glenn Neely در دسته‌بندی B-waveها از بازهٔ normal 81–100% نیز استفاده می‌کند. این تفاوت نشان می‌دهد قواعد عددی بین مکتب‌ها یکسان نیستند.

تصمیم فعلی: هیچ آستانه‌ای تغییر نمی‌کند. تا زمان بررسی مستقل روی نمونه‌های بیشتر، 0.90 فقط به‌عنوان Legacy engine classifier threshold مستند می‌شود. Candidate فعلی G3:E با ratio B/A≈0.726885 در هر دو معیار log و linear زیر 0.90 است؛ اما این به‌تنهایی مجوز تغییر قاعده نیست.

## ۶) مرز Feed و دورهٔ تاریخی

HF feed عمومی جایگزین Broker history کاربر نیست و Parity بروکر محسوب نمی‌شود. منبع HF حاضر از 2021-05-24 شروع می‌شود؛ برای تحلیل قبل از آن باید منبع جداگانهٔ 2013–2020 را با کنترل کیفیت و overlap در سال مشترک تأیید کنیم. تلاش‌های قبلی Dukascopy در 2013-01-05 با خطای empty dataset متوقف شدند؛ آن مسیر قدیمی بدون منبع/endpoint جایگزین دوباره تکرار نمی‌شود.


## ۷) نتیجهٔ بازسازی و انتشار در Release — PASS

GitHub Actions Run 52925419263 با نتیجهٔ success پایان یافت:
https://github.com/amir110/ELLIOTT-WAVE-INTELLIGENCE-V2/actions/runs/52925419263

این اجرا ده ZIP موجود را از همان Release دانلود و با SHA-256 کنترل کرد، 174 partition Parquet را با مجموع 2,652,343,193 بایت استخراج کرد و تمام 286,823,542 Tick را تبدیل نمود. بازسازی خروجی دقیقاً:
- M15 bars: 118,272
- CSV SHA-256: 6b33f21ac2ed8636eb4064c0eeb33dbc6e154c80ed1bcbdd061ba956f608c086
- بدون synthetic bars، interpolation، gap fill یا resampling

آرشیو پردازش‌شده در همان Release منتشر و digest آن با GitHub API بازخوانی و تأیید شد:
- Asset: HF_XAUUSD_M15_BID_ASK_2021-2026_v1.zip
- Size: 6,303,831 bytes
- SHA-256: d9d9352a76113c86a9dd41b216d67c2d9f4558573e0297ca50fcd66d3ce52346
- SHA sidecar: HF_XAUUSD_M15_BID_ASK_2021-2026_v1.zip.SHA256SUMS.txt
- Sidecar SHA-256: b770eb564b45bc4efc7344a0397a1c4fbb91f691544bd70eb55f3a557c2038fb

Download:
https://github.com/amir110/ELLIOTT-WAVE-INTELLIGENCE-V2/releases/download/hf-xauusd-ticks-2021-2026-v1/HF_XAUUSD_M15_BID_ASK_2021-2026_v1.zip

## ۸) وضعیت تست PowerShell

ابزار Windows در tools/data/Get-HF-XAUUSD-M15.ps1 موجود است. Workflow جداگانهٔ Windows PowerShell 5.1 با Run ID=52925683252 نیز success شد. Parser ویندوز PASS، دانلود آرشیو 6MB PASS، تأیید SHA آرشیو PASS، استخراج CSV PASS، 118,272 کندل PASS و تطبیق SHA CSV با Hash ثابت PASS شد. ابزار در حالت پیش‌فرض فقط آرشیو پردازش‌شدهٔ 6.3MB را دریافت می‌کند؛ گزینهٔ -DownloadRawParquet برای ده shard خام حدود 2.65GB است.
