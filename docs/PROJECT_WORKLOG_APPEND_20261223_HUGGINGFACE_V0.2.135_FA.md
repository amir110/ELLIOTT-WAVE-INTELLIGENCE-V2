# دفتر کار تکمیلی — Hugging Face XAUUSD — v0.2.135

تاریخ: 2026-12-23

- با تأیید کاربر، منبع اصلی به Dataset عمومی `CarlosSilva1/xauusd-ticks` در Hugging Face تغییر یافت؛ دیگر به AWS credentials نیازی نیست.
- مجوز اعلام‌شده CC-BY-4.0؛ حدود 286.8M ticks / 2.65GB؛ timestamp UTC میلی‌ثانیه؛ Bid/Ask و حجم‌های مجزا؛ feed تجمیع‌شده از broker data است و parity بروکر کاربر نیست.
- نمونهٔ Dataset Viewer Bid=1883.345 و Ask=1883.722 دارد؛ Point آغازین برای کنترل کامل داده 0.001/Digits=3 انتخاب شد، اما هنوز روی کل فایل واقعی validate نشده است.
- دو اسکریپت v0.2.135 به بسته اضافه شدند: converter پارکت به OHLC quote-aware و matrix runner برای پنجره‌های واقعی. volume دو سمت جدا می‌ماند؛ spread آخرین Tick هر کندل است؛ gap-fill/interpolation/synthetic bars نداریم؛ timeout یا engine incomplete برابر PASS نیست.
- build-windows.ps1 هدف ew_target_coverage_probe را نیز می‌سازد.
- GCC 14.2 Release build و Probe target PASS؛ CTest 3/3 PASS؛ py_compile و --help دو اسکریپت PASS؛ source_reference برابر 16/16 با baseline؛ ABI 0x00020008 unchanged.
- دانلود پارکت، ردیف‌سنجی، Point validation روی همهٔ Tickها و Probe واقعی اجرا نشد: container مستقیم به Hugging Face دسترسی شبکه/DNS نداشت. هیچ نتیجهٔ Target/Trade برای دیتاست ادعا نمی‌شود.
- فایل‌های خام در repo/Library یا ZIP قرار نگرفتند. نسخهٔ v0.2.135 project ZIP، Delivery و Evidence ساخته و CRC آن‌ها بررسی شد.
- SHA-256 Project ZIP: `747ba461b0b4d985af78426dde0c836b3508e9f72a2052c3e3525580ec6d7b2a`.
- SHA-256 Delivery ZIP: `2f4b193f1d92307ed226d169537944e55c2cd7a163fdb8b0d8fd1ab5fd8f53d4`.
- SHA-256 Evidence ZIP: `b30e8d62f3745daaf356ba8ae30c007e85f7481d6549fb3e549aaebf6057039f`.
- ZIPها تست CRC شدند؛ Project شامل build-windows.ps1 و هر دو اسکریپت HF است؛ هیچ Parquet/Bi5 یا OHLC تولیدشده از HF در ZIPها وجود ندارد.
- تلاش برای آپلود فایل‌های نسخهٔ جدید به Library با محدودیت یک‌روزهٔ بارگذاری رد شد. فولدر `/ElliottWave Project/v0.2.135` ساخته شد، اما هیچ فایل جدیدی در آن upload نشده است. فایل‌های قابل دانلود فعلی در این گفتگو ارائه می‌شوند.
- Windows/MSVC و MetaEditor اجرا نشدند. هیچ کد تولیدی C++ یا MQL5 تغییر نکرده است.
