# گزارش اعتبارسنجی کامل Tickهای XAUUSD در Hugging Face — v0.2.135

تاریخ اجرا: 2026-12-23
منبع: https://huggingface.co/datasets/CarlosSilva1/xauusd-ticks
Revision ثابت: d14fc64dc3b0452732e60662d94b500a6bb3d534
مجوز اعلام‌شده: CC-BY-4.0
GitHub Actions Run: https://github.com/amir110/ELLIOTT-WAVE-INTELLIGENCE-V2/actions/runs/51314562193

## نتیجه

PASS — تمام 174 پارتیشن Parquet دانلود و در Runner موقت بررسی شدند.

| معیار | نتیجه |
|---|---:|
| پارتیشن‌ها | 174 |
| حجم کل | 2,652,343,193 بایت |
| Tickهای بررسی‌شده | 286,823,542 |
| اولین Tick UTC | 2021-05-24T00:00:00.256Z |
| آخرین Tick UTC | 2026-05-22T20:59:59.132Z |
| Point / Digits | 0.001 / 3 |
| بیشترین خطای کسری Point | 9.313225746154785e-10 |
| آستانه | 1e-5 |

Point روی همهٔ Bid، Ask و Spreadهای مشاهده‌شده قبول شد. هیچ گردکردن یا اصلاح قیمت انجام نشد. schema، UTC timestamp، ترتیب زمانی غیرکاهشی، نبود null و مقادیر غیرمتناهی، Ask بزرگ‌تر یا مساوی Bid و حجم‌های غیرمنفی نیز PASS شدند.

جمع تعداد ردیف‌ها و حجم فایل‌های 174 پارتیشن به‌صورت مستقل محاسبه و با مجموع گزارش برابر شد.

Root SHA-256 فهرست مرتب‌شدهٔ مسیرها و Hashهای پارتیشن‌ها:

3403ffe3ca8ecefa68eea17da3f9ac5df8759c69fb701f11fafd7fd707df38f7

Artifact summary ZIP SHA-256:

f48abda834bff4cce824a5161bed32c562c79c0f900116f5ba5f2d7a8dc16661

## نگهداری و محدودهٔ ادعا

Parquet فقط روی Runner موقت دریافت و پس از پردازش حذف شد. Artifact فقط JSON آمار و SHAها را نگه می‌دارد؛ هیچ Parquet، Tick یا OHLC قیمت‌دار در مخزن یا Artifact منتشر نشد. Feed عمومی، تاریخچهٔ بروکر MT5 کاربر نیست و Parity یا اجرای زنده را اثبات نمی‌کند.

## گام‌های بعدی

این Run فقط سلامت منبع و مقیاس قیمت را تأیید می‌کند. Converter کامل برای ساخت Bid/Ask OHLC و C++ Probe هنوز روی داده اجرا نشده‌اند؛ بنابراین Target، Projection و Trade Setup برای این feed هنوز تأیید نشده‌اند.